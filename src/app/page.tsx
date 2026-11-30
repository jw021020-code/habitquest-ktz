'use client';

import React, { useEffect, useMemo, useRef, useState } from 'react';
import { BookOpen, Compass, Disc3, Dumbbell, ScrollText, ShoppingBag, Store, Users } from 'lucide-react';
import { APP_VERSION } from '@/lib/version';
import {
  applyClassSkill,
  BossCombatModifiers,
  calculateStudyReward,
  calculateWorkoutReward,
  getCatchUpInfo,
  getGuildReferenceLevel,
  getUnallocatedStatPoints,
  getXpToNextLevel,
  grantXpAndResources,
  PlayerStats,
  ZERO_ATTRS,
} from '@/lib/game/formulas';
import {
  Attributes,
  CharacterAppearance,
  computeTotalAttributes,
  CombatHeroClass,
  DEFAULT_APPEARANCE,
  DEFAULT_EQUIPPED,
  DEFAULT_INVENTORY,
  EquipmentItem,
  EquipmentSlot,
  EquippedGear,
  getEquipmentById,
  getItemEffectiveStats,
} from '@/lib/game/items';
import {
  BOSS_CATALOG,
  CLASS_INFO,
  CLASS_UNLOCK_LEVEL,
  ClassSkill,
  getBossAtIndexAndCycle,
  getBossContributionReward,
  getProgressiveBoss,
} from '@/lib/game/skills';
import {
  DEFAULT_STABLE,
  formatPetName,
  normalizeStableState,
  pickRandomUnownedPet,
  rollTaskDrop,
  StableState,
} from '@/lib/game/pets';
import {
  DEFAULT_METRICS,
  HeroMetrics,
  rollArmoireReward,
  rollBossEquipmentDrop,
  rollCompensationEquipment,
  rollMonthlyChestEquipment,
  rollWeeklyQuestEquipmentDrop,
} from '@/lib/game/achievements';
import { formatCardioEntryBadge, getCardioEquivalentKm } from '@/lib/game/cardio';
import {
  buildQuestProgressList,
  computePeriodTotals,
  getDayKey,
  getQuestById,
  getQuestXpForLevel,
  MONTHLY_CHEST_TIERS,
  MONTHLY_QUESTS_POOL,
  MonthlyChestTier,
  QuestCycle,
  syncQuestsPeriod,
} from '@/lib/game/quests';
import {
  canClaimDailyCheckIn,
  computeCheckInReward,
  DEFAULT_CHECKIN_STATE,
  getProjectedStreak,
} from '@/lib/game/checkin';
import { createClient, isSupabaseConfigured } from '@/lib/supabase/client';
import {
  fetchLatestPartyBoss,
  fetchLatestPartyMessages,
  fetchUserBundle,
  joinOrCreateKtzParty,
  RemoteParty,
  RemoteProfile,
  sendRemotePartyMessage,
  syncProfileToSupabase,
  updateRemotePartyBoss,
} from '@/lib/supabase/data';
import { reconcilePartySkillMessages } from '@/lib/game/party-effects';
import {
  canSalvageItem,
  getForgeUpgradeCost,
  getItemSalvageFragments,
  MAX_ENHANCEMENT_LEVEL,
} from '@/lib/game/forge';
import {
  addRouletteEnergy,
  computeStudyRouletteEnergy,
  computeWorkoutRouletteEnergy,
  DEFAULT_ROULETTE_STATE,
  isRouletteUnlocked,
  RouletteSpinResult,
  spinRoulette,
} from '@/lib/game/roulette';
import { RoulettePanel } from '@/components/RoulettePanel';
import {
  accelerateUniverseProgress,
  CARD_CYCLE_MS,
  CollectedCardDrop,
  collectUniverseCards,
  computeDeckBonuses,
  computeStudyExpeditionBoostMs,
  computeWorkoutExpeditionBoostMs,
  DEFAULT_UNIVERSES_STATE,
  MAX_STORED_CARDS,
  switchActiveUniverse,
  syncUniverseProgress,
  toggleDeckCard,
} from '@/lib/game/universes';
import { UniversesPanel } from '@/components/UniversesPanel';
import { AuthModal } from '@/components/AuthModal';
import { CompensationModal, CompensationPackage } from '@/components/CompensationModal';
import { DailyCheckInModal } from '@/components/DailyCheckInModal';
import { EquipmentPanel } from '@/components/EquipmentPanel';
import {
  ActiveSection,
  HabiticaHeader,
  InventorySubTab,
  ShopSubTab,
} from '@/components/HabiticaHeader';
import { MemberProfileModal } from '@/components/MemberProfileModal';
import { PartyChatMessage, PartyPanel } from '@/components/PartyPanel';
import { QuestsPanel, QuestsSummaryStrip } from '@/components/QuestsPanel';
import { SkillsBar } from '@/components/SkillsBar';
import { StatsModal } from '@/components/StatsModal';
import { getStudyDisplayTitle, StudyEntry, StudyLogCard } from '@/components/StudyLogCard';
import { WelcomeSeasonModal } from '@/components/WelcomeSeasonModal';
import { WorkoutEntry, WorkoutLogCard } from '@/components/WorkoutLogCard';

interface PartyState {
  name: string;
  bossStage: number;
  bossId: string;
  bossName: string;
  bossSprite: string;
  bossHp: number;
  bossMaxHp: number;
  bossAttack: number;
  rewardGold: number;
  rewardXp: number;
}

type MobileTab = 'study' | 'workout' | 'quests' | 'roleta' | 'universos' | 'inventario' | 'loja' | 'ktz';

const SEASON_VERSION = '1.0.0';
const LEGACY_STORAGE_KEY = 'habitquest_ktz_launch_v1';
const STORAGE_KEY = 'habitquest_ktz_season_1_0_0';
const WELCOME_SEEN_KEY = 'habitquest_ktz_welcome_seen_1_0_0';

const DEFAULT_STATS: PlayerStats = {
  level: 1,
  hp: 50,
  max_hp: 50,
  mp: 30,
  max_mp: 32,
  xp: 0,
  xp_to_next: 350,
  gold: 0,
  heroClass: 'apprentice',
  buffs: { ...ZERO_ATTRS },
};

const COMPENSATION_ID = 'boss_exploit_comp_1_0_6_1';
const COMPENSATION_PACKAGES: Record<string, CompensationPackage> = {
  fousekonly: {
    username: 'FousekOnly',
    missedBosses: 4,
    xp: 520,
    gold: 220,
    eggs: 4,
    potions: 4,
    equipOddsLabel: '45% Raro · 40% Épico · 15% Lendário',
  },
  zxmcz: {
    username: 'zxmcz',
    missedBosses: 3,
    xp: 395,
    gold: 170,
    eggs: 3,
    potions: 3,
    equipOddsLabel: '55% Raro · 35% Épico · 10% Lendário',
  },
};

const FIRST_BOSS = getProgressiveBoss(1);
const DEFAULT_PARTY: PartyState = {
  name: 'KTZ - Know The Zero',
  bossStage: 1,
  bossId: FIRST_BOSS.id,
  bossName: FIRST_BOSS.name,
  bossSprite: FIRST_BOSS.sprite,
  bossHp: FIRST_BOSS.maxHp,
  bossMaxHp: FIRST_BOSS.maxHp,
  bossAttack: FIRST_BOSS.attack,
  rewardGold: FIRST_BOSS.rewardGold,
  rewardXp: FIRST_BOSS.rewardXp,
};

export default function HomePage() {
  const [heroName, setHeroName] = useState<string>('Herói');
  const [userId, setUserId] = useState<string | null>(null);
  const [userEmail, setUserEmail] = useState<string | null>(null);
  const [remoteParty, setRemoteParty] = useState<RemoteParty | null>(null);
  const [remoteMembers, setRemoteMembers] = useState<RemoteProfile[]>([]);
  const [stats, setStats] = useState<PlayerStats>(DEFAULT_STATS);
  const [studyEntries, setStudyEntries] = useState<StudyEntry[]>([]);
  const [workoutEntries, setWorkoutEntries] = useState<WorkoutEntry[]>([]);
  const [party, setParty] = useState<PartyState>(DEFAULT_PARTY);
  const [appearance, setAppearance] = useState<CharacterAppearance>(DEFAULT_APPEARANCE);
  const [equipped, setEquipped] = useState<EquippedGear>(DEFAULT_EQUIPPED);
  const [costume, setCostume] = useState<EquippedGear>(DEFAULT_EQUIPPED);
  const [useCostume, setUseCostume] = useState<boolean>(false);
  const [inventory, setInventory] = useState<string[]>(DEFAULT_INVENTORY);
  const [stable, setStable] = useState<StableState>(DEFAULT_STABLE);
  const [metrics, setMetrics] = useState<HeroMetrics>(DEFAULT_METRICS);

  const [activeSection, setActiveSection] = useState<ActiveSection>('registro');
  const [mobileTab, setMobileTab] = useState<MobileTab>('study');
  const [invTab, setInvTab] = useState<InventorySubTab>('equipment');
  const [shopFilter, setShopFilter] = useState<ShopSubTab>('all');

  const [statsOpen, setStatsOpen] = useState(false);
  const [authOpen, setAuthOpen] = useState(false);
  const [checkInOpen, setCheckInOpen] = useState(false);
  const [welcomeOpen, setWelcomeOpen] = useState(false);
  const [inspectedMember, setInspectedMember] = useState<RemoteProfile | null>(null);

  const [messages, setMessages] = useState<PartyChatMessage[]>([
    {
      id: 'm1',
      author: 'Sistema',
      kind: 'system',
      text: 'Clã KTZ - Know The Zero iniciado! Registre estudos e treinos para enfrentar os Bosses.',
      time: 'Agora',
    },
  ]);

  const [toast, setToast] = useState<string | null>(null);
  const [hydrated, setHydrated] = useState(false);
  const [onlineLoaded, setOnlineLoaded] = useState(false);
  const [bossMods, setBossMods] = useState<BossCombatModifiers>({});

  const statsRef = useRef(stats);
  const metricsRef = useRef(metrics);
  const inventoryRef = useRef(inventory);
  const bossModsRef = useRef(bossMods);
  const userIdRef = useRef(userId);
  useEffect(() => {
    statsRef.current = stats;
    metricsRef.current = metrics;
    inventoryRef.current = inventory;
    bossModsRef.current = bossMods;
    userIdRef.current = userId;
  }, [stats, metrics, inventory, bossMods, userId]);

  const deckBonuses = useMemo(
    () => computeDeckBonuses(metrics.universes?.equippedDeck ?? []),
    [metrics.universes?.equippedDeck]
  );

  const totalAttributes = useMemo(() => {
    const gear = computeTotalAttributes(equipped, stats.heroClass, metrics.itemEnhancements);
    const alloc = stats.allocatedStats ?? ZERO_ATTRS;
    return {
      str: gear.str + stats.buffs.str + alloc.str + deckBonuses.attrs.str,
      int: gear.int + stats.buffs.int + alloc.int + deckBonuses.attrs.int,
      con: gear.con + stats.buffs.con + alloc.con + deckBonuses.attrs.con,
      per: gear.per + stats.buffs.per + alloc.per + deckBonuses.attrs.per,
    };
  }, [equipped, stats.heroClass, stats.buffs, stats.allocatedStats, metrics.itemEnhancements, deckBonuses]);

  const unallocatedPoints = useMemo(
    () => getUnallocatedStatPoints(stats.level, stats.allocatedStats),
    [stats.level, stats.allocatedStats]
  );

  useEffect(() => {
    const timer = setTimeout(() => {
      try {
        // Limpa cache antigo de testes pré-temporada 1.0.0
        localStorage.removeItem(LEGACY_STORAGE_KEY);
        if (!localStorage.getItem(WELCOME_SEEN_KEY)) {
          setWelcomeOpen(true);
        }
        const raw = localStorage.getItem(STORAGE_KEY);
        if (raw) {
          const parsed = JSON.parse(raw);
          if (parsed.heroName) setHeroName(parsed.heroName);
          if (parsed.stats) {
            const loadedStats = { ...DEFAULT_STATS, ...parsed.stats };
            loadedStats.xp_to_next = getXpToNextLevel(loadedStats.level);
            setStats(loadedStats);
          }
          if (parsed.studyEntries) setStudyEntries(parsed.studyEntries);
          if (parsed.workoutEntries) setWorkoutEntries(parsed.workoutEntries);
          if (parsed.party) setParty({ ...DEFAULT_PARTY, ...parsed.party });
          if (parsed.appearance) setAppearance(parsed.appearance);
          if (parsed.equipped) setEquipped(parsed.equipped);
          if (parsed.costume) setCostume(parsed.costume);
          if (typeof parsed.useCostume === 'boolean') setUseCostume(parsed.useCostume);
          if (parsed.inventory) setInventory(parsed.inventory);
          if (parsed.stable) setStable(normalizeStableState(parsed.stable));
          if (parsed.metrics) setMetrics(parsed.metrics);
          if (parsed.messages) setMessages(parsed.messages);
        }
      } catch {
        // ignora estado corrompido
      } finally {
        setHydrated(true);
      }
    }, 0);
    return () => clearTimeout(timer);
  }, []);

  useEffect(() => {
    if (!hydrated) return;
    localStorage.setItem(
      STORAGE_KEY,
      JSON.stringify({
        heroName,
        stats,
        studyEntries,
        workoutEntries,
        party,
        appearance,
        equipped,
        costume,
        useCostume,
        inventory,
        stable,
        metrics,
        messages,
      })
    );
  }, [
    hydrated,
    heroName,
    stats,
    studyEntries,
    workoutEntries,
    party,
    appearance,
    equipped,
    costume,
    useCostume,
    inventory,
    stable,
    metrics,
    messages,
  ]);

  const toastTimerRef = useRef<ReturnType<typeof setTimeout> | null>(null);

  const showToast = (msg: string) => {
    if (toastTimerRef.current) {
      clearTimeout(toastTimerRef.current);
    }
    setToast(msg);
    toastTimerRef.current = setTimeout(() => {
      setToast(null);
      toastTimerRef.current = null;
    }, 4200);
  };

  const pushActionLog = (text: string) => {
    if (remoteParty) {
      sendRemotePartyMessage(remoteParty.id, userId, 'Sistema', text, 'system');
      return;
    }
    setMessages((prev) => [
      {
        id: crypto.randomUUID(),
        author: 'Sistema',
        kind: 'system',
        text,
        time: new Date().toLocaleTimeString('pt-BR', { hour: '2-digit', minute: '2-digit' }),
      },
      ...prev.slice(0, 99),
    ]);
  };

  const activeBossAttack = remoteParty ? remoteParty.boss_attack : party.bossAttack;

  const recordStageContribution = (
    m: HeroMetrics,
    stage: number,
    dmgDelta: number,
    assistDelta: number
  ): HeroMetrics => {
    const history: Record<string, { damage: number; assist: number }> = {
      ...(m.bossStageHistory ?? {}),
    };

    if (m.currentBossStage !== undefined && m.currentBossStage !== stage) {
      const oldKey = String(m.currentBossStage);
      const oldHist = history[oldKey] ?? { damage: 0, assist: 0 };
      history[oldKey] = {
        damage: Math.max(oldHist.damage, m.currentBossDamage ?? 0),
        assist: Math.max(oldHist.assist, m.currentBossAssist ?? 0),
      };
    }

    const key = String(stage);
    const curBase =
      history[key] ??
      (m.currentBossStage === stage
        ? { damage: m.currentBossDamage ?? 0, assist: m.currentBossAssist ?? 0 }
        : { damage: 0, assist: 0 });
    const nextEntry = {
      damage: curBase.damage + dmgDelta,
      assist: curBase.assist + assistDelta,
    };
    history[key] = nextEntry;

    // Mantém apenas os 5 estágios mais recentes no histórico
    const keys = Object.keys(history)
      .map(Number)
      .filter((n) => !Number.isNaN(n))
      .sort((a, b) => a - b);
    while (keys.length > 5) {
      const oldest = keys.shift();
      if (oldest !== undefined) delete history[String(oldest)];
    }

    return {
      ...m,
      currentBossStage: stage,
      currentBossDamage: nextEntry.damage,
      currentBossAssist: nextEntry.assist,
      bossStageHistory: history,
    };
  };

  const applyBossDamageAndCheckVictory = async (
    damage: number,
    sourceLabel: string,
    latestStats: PlayerStats,
    extraAssist = 0
  ): Promise<{
    defeated: boolean;
    bossName: string;
    nextBossName?: string;
    leveledUp?: boolean;
    nextLevel?: number;
    redirectedToNewBoss?: boolean;
  }> => {
    let targetStage = remoteParty ? (remoteParty.boss_stage ?? 1) : party.bossStage;
    let targetHp = remoteParty ? remoteParty.boss_hp : party.bossHp;
    let targetMaxHp = remoteParty ? remoteParty.boss_max_hp : party.bossMaxHp;
    let bName = remoteParty ? remoteParty.boss_name : party.bossName;
    let rGold = remoteParty ? remoteParty.reward_gold : party.rewardGold;
    let rXp = remoteParty ? remoteParty.reward_xp : party.rewardXp;
    let redirectedToNewBoss = false;

    if (damage <= 0) {
      return { defeated: false, bossName: bName };
    }

    if (remoteParty) {
      const fresh = await fetchLatestPartyBoss(remoteParty.id);
      if (fresh) {
        if ((fresh.boss_stage ?? 1) !== targetStage) {
          redirectedToNewBoss = true;
          setRemoteParty(fresh);
        }
        targetStage = fresh.boss_stage ?? 1;
        targetHp = fresh.boss_hp;
        targetMaxHp = fresh.boss_max_hp;
        bName = fresh.boss_name;
        rGold = fresh.reward_gold;
        rXp = fresh.reward_xp;
      }
    }

    const defeated = targetHp - damage <= 0;

    if (defeated) {
      const nextStage = targetStage + 1;
      const nextBoss = getProgressiveBoss(nextStage);

      if (remoteParty) {
        const won = await updateRemotePartyBoss(
          remoteParty.id,
          {
            boss_stage: nextStage,
            boss_id: nextBoss.id,
            boss_name: nextBoss.name,
            boss_sprite: nextBoss.sprite,
            boss_hp: nextBoss.maxHp,
            boss_max_hp: nextBoss.maxHp,
            boss_attack: nextBoss.attack,
            reward_gold: nextBoss.rewardGold,
            reward_xp: nextBoss.rewardXp,
          },
          targetStage
        );

        if (!won) {
          // Outro jogador derrotou este Boss milissegundos antes: redireciona o golpe para o novo Boss!
          const after = await fetchLatestPartyBoss(remoteParty.id);
          if (after && (after.boss_stage ?? 1) > targetStage) {
            const afterStage = after.boss_stage ?? 1;
            const safeNextHp = Math.max(1, after.boss_hp - damage);
            await updateRemotePartyBoss(
              remoteParty.id,
              { boss_hp: safeNextHp },
              afterStage
            );
            setRemoteParty({ ...after, boss_hp: safeNextHp });
            setMetrics((m) => ({
              ...recordStageContribution(m, afterStage, damage, extraAssist),
              totalBossDamage: (m.totalBossDamage ?? 0) + damage,
            }));
            pushActionLog(
              `⚔️ ${heroName} causou ${damage} de dano em ${after.boss_name} (${sourceLabel}).`
            );
            return {
              defeated: false,
              bossName: after.boss_name,
              redirectedToNewBoss: true,
            };
          }
        }

        setRemoteParty((prev) =>
          prev
            ? {
                ...prev,
                boss_stage: nextStage,
                boss_id: nextBoss.id,
                boss_name: nextBoss.name,
                boss_sprite: nextBoss.sprite,
                boss_hp: nextBoss.maxHp,
                boss_max_hp: nextBoss.maxHp,
                boss_attack: nextBoss.attack,
                reward_gold: nextBoss.rewardGold,
                reward_xp: nextBoss.rewardXp,
              }
            : prev
        );
      } else {
        setParty((p) => ({
          ...p,
          bossStage: nextStage,
          bossId: nextBoss.id,
          bossName: nextBoss.name,
          bossSprite: nextBoss.sprite,
          bossHp: nextBoss.maxHp,
          bossMaxHp: nextBoss.maxHp,
          bossAttack: nextBoss.attack,
          rewardGold: nextBoss.rewardGold,
          rewardXp: nextBoss.rewardXp,
        }));
      }

      const curMetrics = metricsRef.current;
      const curInventory = inventoryRef.current;
      const histEntry = curMetrics.bossStageHistory?.[String(targetStage)];
      const prevDamage =
        histEntry?.damage ??
        (curMetrics.currentBossStage === targetStage ? (curMetrics.currentBossDamage ?? 0) : 0);
      const prevAssist =
        histEntry?.assist ??
        (curMetrics.currentBossStage === targetStage ? (curMetrics.currentBossAssist ?? 0) : 0);
      const totalMyDamage = prevDamage + damage;
      const totalMyAssist = prevAssist + extraAssist;
      const contrib = getBossContributionReward(
        totalMyDamage,
        targetMaxHp,
        rXp,
        rGold,
        totalMyAssist
      );

      // Ao derrotar um Boss: recompensa escalonada pela % de contribuição + fôlego parcial (+25% STA / +15% MP)
      const victoryRes = grantXpAndResources(latestStats, totalAttributes, {
        xp: contrib.xp,
        goldDelta: contrib.gold,
        bossVictoryRestore: true,
        resetBuffs: true,
      });

      setStats(victoryRes.nextStats);
      setBossMods({});
      if (contrib.drops > 0) {
        setStable((prev) => ({
          ...prev,
          eggs: prev.eggs + contrib.drops,
          potions: prev.potions + contrib.drops,
        }));
      }
      const bossGearDrop = rollBossEquipmentDrop(curInventory, targetStage, contrib.equipMode);
      if (bossGearDrop && !curInventory.includes(bossGearDrop.item.id)) {
        setInventory((prev) => (prev.includes(bossGearDrop.item.id) ? prev : [...prev, bossGearDrop.item.id]));
      }
      setMetrics((m) => ({
        ...m,
        bossesDefeated: m.bossesDefeated + 1,
        totalGoldEarned: m.totalGoldEarned + contrib.gold,
        totalBossDamage: (m.totalBossDamage ?? 0) + damage,
        currentBossStage: nextStage,
        currentBossDamage: 0,
        currentBossAssist: 0,
        lastClaimedBossStage: targetStage,
      }));

      const gearDropText = bossGearDrop ? ` · 🎁 ${bossGearDrop.label}` : '';
      pushActionLog(
        `🏆 ${heroName} deu o golpe final em ${bName} (${contrib.badge} · ${contrib.damagePct}%)! +${contrib.gold} GP, +${contrib.xp} XP, +${contrib.drops} Ovo/Poção${gearDropText}, +25% STA / +15% MP! Próximo: #${nextStage} ${nextBoss.name}.`
      );
      if (bossGearDrop) {
        showToast(`🎁 Drop do Boss: ${bossGearDrop.label}!`);
      }
      if (victoryRes.leveledUp) {
        pushActionLog(`🎉 ${heroName} alcançou o Nível ${victoryRes.nextStats.level}!`);
      }

      return {
        defeated: true,
        bossName: bName,
        nextBossName: nextBoss.name,
        leveledUp: victoryRes.leveledUp,
        nextLevel: victoryRes.nextStats.level,
        redirectedToNewBoss,
      };
    }

    const nextHp = Math.max(remoteParty ? 1 : 0, targetHp - damage);
    setMetrics((m) => ({
      ...recordStageContribution(m, targetStage, damage, extraAssist),
      totalBossDamage: (m.totalBossDamage ?? 0) + damage,
    }));

    if (remoteParty) {
      await updateRemotePartyBoss(remoteParty.id, { boss_hp: nextHp }, targetStage);
      setRemoteParty((prev) =>
        prev ? { ...prev, boss_stage: targetStage, boss_hp: nextHp, boss_max_hp: targetMaxHp, boss_name: bName } : prev
      );
    } else {
      setParty((p) => ({ ...p, bossHp: nextHp }));
    }
    pushActionLog(`⚔️ ${heroName} causou ${damage} de dano em ${bName} (${sourceLabel}).`);
    return { defeated: false, bossName: bName, redirectedToNewBoss };
  };

  const processDropAndToast = async (
    res: {
      deltaXp: number;
      deltaGold: number;
      deltaMp: number;
      staminaLost: number;
      bossDamage: number;
      leveledUp: boolean;
      isCritical: boolean;
      becameExhausted: boolean;
      effortFactor?: number;
      nextStats: PlayerStats;
    },
    label: string
  ) => {
    setStats(res.nextStats);

    const bossOutcome =
      res.bossDamage > 0
        ? await applyBossDamageAndCheckVictory(res.bossDamage, label, res.nextStats)
        : { defeated: false, bossName: '' };

    let dropText = '';
    setMetrics((m) => ({
      ...m,
      tasksCompleted: m.tasksCompleted + 1,
      criticalHits: m.criticalHits + (res.isCritical ? 1 : 0),
      totalGoldEarned: m.totalGoldEarned + res.deltaGold,
    }));

    const drop = rollTaskDrop(totalAttributes.per, res.effortFactor, deckBonuses.dropChancePct);
    if (drop) {
      dropText = ` · 🎁 Drop: ${drop.label}!`;
      pushActionLog(`🎁 ${heroName} encontrou: ${drop.label}!`);
      setStable((prev) => {
        if (drop.kind === 'egg') {
          return { ...prev, eggs: prev.eggs + 1 };
        }
        return { ...prev, potions: prev.potions + 1 };
      });
    }

    if (res.leveledUp && !bossOutcome.defeated) {
      pushActionLog(`🎉 ${heroName} alcançou o Nível ${res.nextStats.level}!`);
    }

    if (bossOutcome.defeated) {
      const lvlTag =
        bossOutcome.leveledUp || res.leveledUp
          ? ` · 🎉 Nível ${bossOutcome.nextLevel ?? res.nextStats.level}!`
          : '';
      showToast(
        `🏆 ${bossOutcome.bossName} derrotado! +25% STA / +15% MP! Próximo: ${bossOutcome.nextBossName}${lvlTag}${dropText}`
      );
    } else if (res.leveledUp) {
      showToast(`🎉 Nível ${res.nextStats.level}! +40% STA e +25% MP restaurados!${dropText}`);
    } else if (res.becameExhausted) {
      pushActionLog(`⚠️ ${heroName} ficou Exausto (0 Estamina)!`);
      showToast(`⚠️ Estamina zerou (Exausto: -30% GP/Dano, XP normal)!${dropText}`);
    } else {
      const critTag = res.isCritical ? '💥 CRÍTICO! ' : '';
      showToast(
        `${critTag}+${res.deltaXp} XP  +${res.deltaGold} GP  -${res.staminaLost} STA  -${res.bossDamage} Boss${dropText}`
      );
    }
  };

  const handleAddStudy = (entry: Omit<StudyEntry, 'id' | 'createdAt'>) => {
    const now = new Date();
    const nowLabel = now.toLocaleTimeString('pt-BR', {
      hour: '2-digit',
      minute: '2-digit',
    });
    const newEntry: StudyEntry = {
      ...entry,
      id: crypto.randomUUID(),
      createdAt: nowLabel,
      loggedAt: now.toISOString(),
    };
    setStudyEntries((prev) => [newEntry, ...prev]);

    const parts: string[] = [];
    if (entry.minutes > 0) parts.push(`${entry.minutes} min`);
    if (entry.didQuestions && entry.questionsDone > 0) parts.push(`${entry.questionsDone} questões`);
    const studyLabel = getStudyDisplayTitle(entry);
    const hasCustomSubject = (entry.subject ?? '').trim().length > 0;
    const actionLabel = hasCustomSubject ? `Estudo: ${studyLabel}` : studyLabel;
    pushActionLog(`${heroName} registrou ${actionLabel} (${parts.join(', ')}).`);

    const res = calculateStudyReward(
      stats,
      entry.minutes,
      entry.didQuestions,
      entry.questionsDone,
      totalAttributes,
      activeBossAttack,
      bossMods,
      catchUpInfo.multiplier,
      deckBonuses
    );
    processDropAndToast(res, actionLabel);

    const studyEnergy = computeStudyRouletteEnergy(
      entry.minutes,
      entry.didQuestions,
      entry.questionsDone
    );
    const studyUniBoostMs = computeStudyExpeditionBoostMs(
      entry.minutes,
      entry.didQuestions,
      entry.questionsDone
    );
    if ((studyEnergy > 0 && isRouletteUnlocked(now)) || studyUniBoostMs > 0) {
      setMetrics((m) => {
        let nextRoulette = m.roulette ?? DEFAULT_ROULETTE_STATE;
        if (studyEnergy > 0 && isRouletteUnlocked(now)) {
          const r = addRouletteEnergy(nextRoulette, studyEnergy, now);
          nextRoulette = r.nextState;
          if (r.tokensEarned > 0) {
            pushActionLog(`🎡 ${heroName} ganhou +${r.tokensEarned} Ficha(s) da Roleta!`);
          }
        }
        let nextUniverses = m.universes ?? DEFAULT_UNIVERSES_STATE;
        if (studyUniBoostMs > 0 && nextUniverses.activeUniverseId) {
          const u = accelerateUniverseProgress(nextUniverses, studyUniBoostMs, now.getTime());
          nextUniverses = u.nextState;
          if (u.newlyReady > 0) {
            pushActionLog(`🌌 ${heroName} completou +${u.newlyReady} carta(s) na Expedição!`);
          }
        }
        return { ...m, roulette: nextRoulette, universes: nextUniverses };
      });
    }
  };

  const handleDeleteStudy = (id: string) => {
    setStudyEntries((prev) => prev.filter((e) => e.id !== id));
  };

  const handleAddWorkout = (entry: Omit<WorkoutEntry, 'id' | 'createdAt'>) => {
    const now = new Date();
    const nowLabel = now.toLocaleTimeString('pt-BR', {
      hour: '2-digit',
      minute: '2-digit',
    });

    const newEntry: WorkoutEntry = {
      ...entry,
      id: crypto.randomUUID(),
      createdAt: nowLabel,
      loggedAt: now.toISOString(),
    };
    setWorkoutEntries((prev) => [newEntry, ...prev]);

    const kmEq = getCardioEquivalentKm(entry);
    const cardioLabel = entry.cardio ? formatCardioEntryBadge(entry) : '';
    const muscLabel = entry.musculacao
      ? `Musculação${entry.muscleGroup ? ` (${entry.muscleGroup})` : ''}`
      : '';
    const label = [cardioLabel, muscLabel].filter(Boolean).join(' + ');
    pushActionLog(`💪 ${heroName} registrou Treino: ${label}.`);

    const res = calculateWorkoutReward(
      stats,
      entry.cardio,
      entry.musculacao,
      totalAttributes,
      activeBossAttack,
      bossMods,
      kmEq,
      catchUpInfo.multiplier,
      deckBonuses
    );
    processDropAndToast(res, `Treino: ${label}`);

    const workoutEnergy = computeWorkoutRouletteEnergy(entry.cardio, kmEq, entry.musculacao);
    const workoutUniBoostMs = computeWorkoutExpeditionBoostMs(entry.cardio, kmEq, entry.musculacao);
    if ((workoutEnergy > 0 && isRouletteUnlocked(now)) || workoutUniBoostMs > 0) {
      setMetrics((m) => {
        let nextRoulette = m.roulette ?? DEFAULT_ROULETTE_STATE;
        if (workoutEnergy > 0 && isRouletteUnlocked(now)) {
          const r = addRouletteEnergy(nextRoulette, workoutEnergy, now);
          nextRoulette = r.nextState;
          if (r.tokensEarned > 0) {
            pushActionLog(`🎡 ${heroName} ganhou +${r.tokensEarned} Ficha(s) da Roleta!`);
          }
        }
        let nextUniverses = m.universes ?? DEFAULT_UNIVERSES_STATE;
        if (workoutUniBoostMs > 0 && nextUniverses.activeUniverseId) {
          const u = accelerateUniverseProgress(nextUniverses, workoutUniBoostMs, now.getTime());
          nextUniverses = u.nextState;
          if (u.newlyReady > 0) {
            pushActionLog(`🌌 ${heroName} completou +${u.newlyReady} carta(s) na Expedição!`);
          }
        }
        return { ...m, roulette: nextRoulette, universes: nextUniverses };
      });
    }
  };

  const handleDeleteWorkout = (id: string) => {
    setWorkoutEntries((prev) => prev.filter((e) => e.id !== id));
  };

  const handleCastSkill = async (skill: ClassSkill) => {
    const todayKey = getDayKey(new Date());
    const currentCounts =
      metrics.dailySkillCasts?.dayKey === todayKey ? metrics.dailySkillCasts.counts : {};
    const usedToday = currentCounts[skill.id] ?? 0;
    if (skill.dailyLimit && usedToday >= skill.dailyLimit) {
      showToast(`⏳ ${skill.name}: limite diário atingido (${skill.dailyLimit}x/dia)!`);
      return;
    }

    const res = applyClassSkill(stats, skill, totalAttributes, activeBossAttack, bossMods, deckBonuses);
    if (!res.ok) {
      if (res.reason === 'full_stamina') {
        showToast('💚 Sua Estamina já está cheia!');
      } else if (res.reason === 'buff_maxed') {
        showToast('🛡️ Este buff já está no limite máximo contra o Boss atual!');
      } else {
        showToast('⚡ Mana insuficiente!');
      }
      return;
    }
    setStats(res.nextStats);
    if (skill.dailyLimit) {
      setMetrics((m) => {
        const prevCounts = m.dailySkillCasts?.dayKey === todayKey ? m.dailySkillCasts.counts : {};
        return {
          ...m,
          dailySkillCasts: {
            dayKey: todayKey,
            counts: {
              ...prevCounts,
              [skill.id]: (prevCounts[skill.id] ?? 0) + 1,
            },
          },
        };
      });
    }
    if (res.gainedGold > 0) {
      setMetrics((m) => ({ ...m, totalGoldEarned: m.totalGoldEarned + res.gainedGold }));
    }

    if (res.appliedBossVulnerable) {
      setBossMods((m) => ({ ...m, vulnerable: true }));
    }
    if (res.appliedBossWeakened) {
      setBossMods((m) => ({ ...m, weakened: true }));
    }

    // Efeitos coletivos para a Guilda KTZ (transmitidos via party_messages Realtime)
    if (skill.isGroup) {
      if (res.groupHealAmount && res.groupHealAmount > 0) {
        pushActionLog(
          `🤝 ${heroName} lançou ${skill.name} (+${res.groupHealAmount} STA para toda a KTZ)!`
        );
      } else if (res.groupManaAmount && res.groupManaAmount > 0) {
        pushActionLog(
          `🤝 ${heroName} lançou ${skill.name} (+${res.groupManaAmount} MP para toda a KTZ)!`
        );
      } else if (res.groupBuffDelta?.con) {
        pushActionLog(
          `🤝 ${heroName} lançou ${skill.name} (+${res.groupBuffDelta.con} CON para toda a KTZ)!`
        );
      } else if (res.groupBuffDelta?.str) {
        pushActionLog(
          `🤝 ${heroName} lançou ${skill.name} (+${res.groupBuffDelta.str} STR para toda a KTZ)!`
        );
      } else if (res.groupBuffDelta?.per) {
        pushActionLog(
          `🤝 ${heroName} lançou ${skill.name} (+${res.groupBuffDelta.per} PER para toda a KTZ)!`
        );
      } else if (res.appliedBossVulnerable) {
        pushActionLog(
          `🤝 ${heroName} usou ${skill.name} (Boss Vulnerável: +20% dano para toda a KTZ)!`
        );
      } else if (res.appliedBossWeakened) {
        pushActionLog(
          `🤝 ${heroName} lançou ${skill.name} (Boss Enfraquecido: -25% ataque para toda a KTZ)!`
        );
      }
    } else {
      pushActionLog(`✨ ${heroName} usou ${skill.name}.`);
    }

    let dropText = '';
    if (res.bonusDropRoll) {
      const drop = rollTaskDrop(totalAttributes.per + 25, 1.5, deckBonuses.dropChancePct);
      if (drop) {
        dropText = ` · 🎁 Drop: ${drop.label}!`;
        pushActionLog(`🎁 ${heroName} encontrou ${drop.label} usando ${skill.name}!`);
        setStable((prev) =>
          drop.kind === 'egg' ? { ...prev, eggs: prev.eggs + 1 } : { ...prev, potions: prev.potions + 1 }
        );
      }
    }

    const assistDelta = res.assistPoints ?? 0;
    const activeStage = remoteParty ? (remoteParty.boss_stage ?? 1) : party.bossStage;
    if (assistDelta > 0 && res.bossDamage <= 0) {
      setMetrics((m) => recordStageContribution(m, activeStage, 0, assistDelta));
    }

    const assistTag =
      assistDelta > 0
        ? ` · 🤝 +${assistDelta} Assistência${res.gainedGold > 0 ? ` + ${res.gainedGold} GP` : ''}`
        : '';

    const bossOutcome =
      res.bossDamage > 0
        ? await applyBossDamageAndCheckVictory(res.bossDamage, skill.name, res.nextStats, assistDelta)
        : { defeated: false, bossName: '' };

    if (bossOutcome.defeated) {
      const lvlTag = bossOutcome.leveledUp ? ` · 🎉 Nível ${bossOutcome.nextLevel}!` : '';
      showToast(
        `🏆 ${bossOutcome.bossName} derrotado com ${skill.name}! +25% STA / +15% MP! Próximo: ${bossOutcome.nextBossName}${lvlTag}`
      );
    } else if (res.bossDamage > 0) {
      const dodgeTag = res.dodged ? ' · 💨 Esquiva (0 STA)!' : ` · -${res.staminaLost} STA`;
      const vulnTag = res.appliedBossVulnerable ? ' · Boss Vulnerável (+20%)' : '';
      showToast(`⚔️ ${skill.name}: -${res.bossDamage} Boss HP${dodgeTag}${vulnTag}${assistTag}!`);
    } else if (res.groupHealAmount && res.groupHealAmount > 0) {
      showToast(
        `💚 ${skill.name}: +${res.groupHealAmount} STA curado para toda a Guilda KTZ${assistTag}!`
      );
    } else if (res.healedHp > 0) {
      showToast(`💚 ${skill.name}: +${res.healedHp} STA recuperada${assistTag}!`);
    } else if (res.groupManaAmount) {
      showToast(`💙 ${skill.name}: +${res.groupManaAmount} MP restaurado para toda a KTZ${assistTag}!`);
    } else if (skill.kind === 'buff') {
      showToast(`🛡️ ${skill.name} aplicado para toda a KTZ${assistTag}!`);
    } else if (res.gainedGold > 0) {
      showToast(`🪙 ${skill.name}: +${res.gainedGold} GP!${dropText}`);
    } else if (skill.kind === 'stance') {
      showToast(`⚡ ${skill.name} ativado!`);
    }
  };

  const handleChangeClass = (nextClass: CombatHeroClass) => {
    if (stats.level < CLASS_UNLOCK_LEVEL) {
      showToast(`🔒 Alcance o Nível ${CLASS_UNLOCK_LEVEL} para escolher sua Classe!`);
      return;
    }
    if (stats.heroClass !== 'apprentice') {
      showToast('🔒 Classe travada! Use o Orbe do Renascimento para escolher outro caminho.');
      return;
    }
    setStats((s) => ({ ...s, heroClass: nextClass }));
    pushActionLog(`🎭 ${heroName} escolheu a classe inicial ${CLASS_INFO[nextClass].label}!`);
    showToast(`🎭 Classe definitiva definida: ${CLASS_INFO[nextClass].label}!`);
  };

  const applyGearItem = (prev: EquippedGear, item: EquipmentItem): EquippedGear => {
    const next: EquippedGear = { ...prev, [item.slot]: item.id };
    if (item.slot === 'weapon' && item.twoHanded && next.shield) {
      delete next.shield;
    } else if (item.slot === 'shield' && getEquipmentById(next.weapon)?.twoHanded) {
      delete next.weapon;
    }
    return next;
  };

  const handleBuyItem = (
    item: EquipmentItem,
    afterBuy: 'bag' | 'equip' | 'costume' = 'bag'
  ) => {
    if (stats.gold < item.price || inventory.includes(item.id)) return;
    setStats((s) => ({ ...s, gold: s.gold - item.price }));
    setInventory((prev) => [...prev, item.id]);

    if (afterBuy === 'equip') {
      const removedOther =
        (item.slot === 'weapon' && item.twoHanded && Boolean(equipped.shield)) ||
        (item.slot === 'shield' && Boolean(getEquipmentById(equipped.weapon)?.twoHanded));
      setEquipped((prev) => applyGearItem(prev, item));
      pushActionLog(`🛡️ ${heroName} comprou e equipou ${item.name} (-${item.price} GP).`);
      showToast(
        removedOther
          ? `🛡️ ${item.name} equipado! (Item conflitante de 2 mãos removido)`
          : `🛡️ Comprou e equipou: ${item.name}!`
      );
    } else if (afterBuy === 'costume') {
      setCostume((prev) => applyGearItem(prev, item));
      pushActionLog(`🎭 ${heroName} comprou ${item.name} para Fantasia (-${item.price} GP).`);
      showToast(`🎭 Comprou e vestiu na Fantasia: ${item.name}!`);
    } else {
      pushActionLog(`🛍️ ${heroName} comprou ${item.name} (-${item.price} GP).`);
      showToast(`🛍️ Guardado na mochila: ${item.name}!`);
    }
  };

  const handleBuyBatchItems = (items: EquipmentItem[]) => {
    const buyable = items.filter((it) => !inventory.includes(it.id));
    if (buyable.length === 0) return;

    let remainingGold = stats.gold;
    const bought: EquipmentItem[] = [];
    for (const it of buyable) {
      if (remainingGold >= it.price) {
        remainingGold -= it.price;
        bought.push(it);
      }
    }
    if (bought.length === 0) {
      showToast('🪙 Ouro insuficiente para comprar estes itens.');
      return;
    }

    const totalCost = stats.gold - remainingGold;
    const boughtIds = bought.map((it) => it.id);
    setStats((s) => ({ ...s, gold: remainingGold }));
    setInventory((prev) => [...prev, ...boughtIds.filter((id) => !prev.includes(id))]);
    pushActionLog(
      `🛍️ ${heroName} comprou ${bought.length} itens em lote (-${totalCost} GP).`
    );
    showToast(`🛍️ ${bought.length} itens comprados (-${totalCost} GP)!`);
  };

  const handleToggleEquip = (item: EquipmentItem) => {
    if (equipped[item.slot] !== item.id) {
      if (item.slot === 'weapon' && item.twoHanded && equipped.shield) {
        showToast(`${item.name} (2 mãos) equipado. Escudo removido.`);
      } else if (item.slot === 'shield' && getEquipmentById(equipped.weapon)?.twoHanded) {
        showToast(`${item.name} equipado. Arma de 2 mãos removida.`);
      }
    }
    setEquipped((prev) => {
      if (prev[item.slot] === item.id) {
        const next = { ...prev };
        delete next[item.slot];
        return next;
      }
      return applyGearItem(prev, item);
    });
  };

  const handleUnequipSlot = (slot: EquipmentSlot) => {
    if (!equipped[slot]) return;
    setEquipped((prev) => {
      const next = { ...prev };
      delete next[slot];
      return next;
    });
  };

  const handleClearAllEquipped = () => {
    setEquipped({});
    showToast('🧹 Equipamento de Batalha limpo.');
  };

  const handleAutoEquipBest = () => {
    const ownedItems = inventory
      .map((id) => getEquipmentById(id))
      .filter((it): it is EquipmentItem => Boolean(it));

    if (ownedItems.length === 0) {
      showToast('Você ainda não possui equipamentos no inventário.');
      return;
    }

    const statSum = (it: EquipmentItem) => {
      const eff = getItemEffectiveStats(
        it,
        stats.heroClass,
        metrics.itemEnhancements?.[it.id] ?? 0
      );
      return eff.str + eff.int + eff.con + eff.per;
    };

    const bestForSlot = (slot: EquipmentSlot): EquipmentItem | undefined => {
      const candidates = ownedItems.filter((it) => it.slot === slot);
      if (candidates.length === 0) return undefined;
      return candidates.sort((a, b) => statSum(b) - statSum(a) || b.price - a.price)[0];
    };

    const next: EquippedGear = {};
    const armor = bestForSlot('armor');
    const head = bestForSlot('head');
    const headAcc = bestForSlot('headAccessory');
    const eyewear = bestForSlot('eyewear');
    const body = bestForSlot('body');
    const back = bestForSlot('back');

    if (armor && statSum(armor) > 0) next.armor = armor.id;
    if (head && statSum(head) > 0) next.head = head.id;
    if (headAcc && statSum(headAcc) > 0) next.headAccessory = headAcc.id;
    if (eyewear && statSum(eyewear) > 0) next.eyewear = eyewear.id;
    if (body && statSum(body) > 0) next.body = body.id;
    if (back && statSum(back) > 0) next.back = back.id;

    // Comparar melhor Arma de 2 mãos vs melhor Arma de 1 mão + melhor Escudo
    const weapons2H = ownedItems
      .filter((it) => it.slot === 'weapon' && it.twoHanded)
      .sort((a, b) => statSum(b) - statSum(a));
    const weapons1H = ownedItems
      .filter((it) => it.slot === 'weapon' && !it.twoHanded)
      .sort((a, b) => statSum(b) - statSum(a));
    const bestShield = bestForSlot('shield');

    const best2H = weapons2H[0];
    const best1H = weapons1H[0];
    const score2H = best2H ? statSum(best2H) : -1;
    const score1HPlusShield =
      (best1H ? statSum(best1H) : 0) + (bestShield ? statSum(bestShield) : 0);

    if (score2H > score1HPlusShield && best2H && score2H > 0) {
      next.weapon = best2H.id;
    } else {
      if (best1H && statSum(best1H) > 0) next.weapon = best1H.id;
      if (bestShield && statSum(bestShield) > 0) next.shield = bestShield.id;
    }

    setEquipped(next);
    const total = computeTotalAttributes(next, stats.heroClass, metrics.itemEnhancements);
    showToast(
      `⚡ Melhores itens equipados! (STR ${total.str} · INT ${total.int} · CON ${total.con} · PER ${total.per})`
    );
  };

  const handleUnequipCostumeSlot = (slot: EquipmentSlot) => {
    if (!costume[slot]) return;
    setCostume((prev) => {
      const next = { ...prev };
      delete next[slot];
      return next;
    });
  };

  const handleClearCostume = () => {
    setCostume({});
    showToast('🧹 Fantasia limpa.');
  };

  const handleCopyBattleToCostume = () => {
    setCostume({ ...equipped });
    showToast('🎭 Equipamento de Batalha copiado para Fantasia!');
  };

  const handleHatchEgg = () => {
    if (stable.eggs <= 0 || stable.potions <= 0) return;
    const petId = pickRandomUnownedPet(stable.pets);
    if (!petId) {
      showToast('Você já desbloqueou todos os mascotes!');
      return;
    }
    setStable((prev) => ({
      ...prev,
      eggs: prev.eggs - 1,
      potions: prev.potions - 1,
      pets: { ...prev.pets, [petId]: 1 },
      equippedPet: petId,
    }));
    pushActionLog(`🐣 ${heroName} chocou um mascote aleatório: ${formatPetName(petId)}!`);
    showToast(`🐣 Nasceu um novo mascote: ${formatPetName(petId)}!`);
  };

  const handleTogglePet = (petId: string) => {
    setStable((prev) => ({
      ...prev,
      equippedPet: prev.equippedPet === petId ? undefined : petId,
    }));
  };

  const handleToggleCostumeEquip = (item: EquipmentItem) => {
    setCostume((prev) => {
      if (prev[item.slot] === item.id) {
        const next = { ...prev };
        delete next[item.slot];
        return next;
      }
      return applyGearItem(prev, item);
    });
  };

  const handleAllocateStat = (statKey: keyof Attributes) => {
    if (unallocatedPoints <= 0) return;
    setStats((s) => {
      const curr = s.allocatedStats ?? ZERO_ATTRS;
      return {
        ...s,
        allocatedStats: { ...curr, [statKey]: curr[statKey] + 1 },
      };
    });
    showToast(`+1 ponto alocado em ${statKey.toUpperCase()}!`);
  };

  const handleRebirth = () => {
    if (stats.level < 10) {
      showToast('⚠️ O Renascimento exige Nível 10 ou superior.');
      return;
    }
    setStats((s) => ({
      ...s,
      level: 1,
      hp: 50,
      max_hp: 50,
      mp: 30,
      max_mp: 32,
      xp: 0,
      xp_to_next: 350,
      gold: s.gold + 50,
      heroClass: 'apprentice',
      buffs: { ...ZERO_ATTRS },
      allocatedStats: { ...ZERO_ATTRS },
      guardCharges: 0,
      critGuarantee: false,
      shadowCharges: 0,
      rebirths: (s.rebirths ?? 0) + 1,
    }));
    setMetrics((m) => ({ ...m, totalGoldEarned: m.totalGoldEarned + 50 }));
    pushActionLog(`🌟 ${heroName} renasceu no Nível 1 como Aprendiz (+50 GP)!`);
    showToast('🌟 Renascimento concluído (+50 GP)! Você voltou a ser Aprendiz.');
  };

  const handleResetLocal = () => {
    localStorage.removeItem(STORAGE_KEY);
    setStats(DEFAULT_STATS);
    setStudyEntries([]);
    setWorkoutEntries([]);
    setParty(DEFAULT_PARTY);
    setAppearance(DEFAULT_APPEARANCE);
    setEquipped(DEFAULT_EQUIPPED);
    setCostume(DEFAULT_EQUIPPED);
    setUseCostume(false);
    setInventory(DEFAULT_INVENTORY);
    setStable(DEFAULT_STABLE);
    setMetrics(DEFAULT_METRICS);
    setBossMods({});
    setMessages([
      {
        id: 'm1',
        author: 'Sistema',
        kind: 'system',
        text: 'Temporada iniciada do zero no Nível 1!',
        time: 'Agora',
      },
    ]);
    showToast('🔄 Progresso local zerado para o Nível 1!');
  };

  const handleBuyPotion = () => {
    if (stats.gold < 15 || stats.hp >= stats.max_hp) return;
    setStats((s) => ({
      ...s,
      gold: s.gold - 15,
      hp: Math.min(s.max_hp, s.hp + 30),
    }));
    pushActionLog(`🧪 ${heroName} usou um Tônico de Estamina (+30 STA, -15 GP).`);
    showToast('🧪 Tônico de Estamina usado (+30 STA)!');
  };

  const handleBuyHatchPotion = (count = 1) => {
    const cost = 25 * count;
    if (stats.gold < cost) return;
    setStats((s) => ({ ...s, gold: s.gold - cost }));
    setStable((prev) => ({
      ...prev,
      potions: prev.potions + count,
    }));
    pushActionLog(`🧪 ${heroName} comprou ${count}x Poção de Chocar (-${cost} GP).`);
    showToast(`🧪 Comprou +${count} Poção de Chocar!`);
  };

  const handleSellEgg = () => {
    if (stable.eggs <= 0) return;
    setStable((prev) => ({
      ...prev,
      eggs: prev.eggs - 1,
    }));
    setStats((s) => ({ ...s, gold: s.gold + 5 }));
    setMetrics((m) => ({ ...m, totalGoldEarned: m.totalGoldEarned + 5 }));
    showToast('🪙 Ovo vendido por +5 GP!');
  };

  const handleSellPotion = () => {
    if (stable.potions <= 0) return;
    setStable((prev) => ({
      ...prev,
      potions: prev.potions - 1,
    }));
    setStats((s) => ({ ...s, gold: s.gold + 5 }));
    setMetrics((m) => ({ ...m, totalGoldEarned: m.totalGoldEarned + 5 }));
    showToast('🪙 Poção de Chocar vendida por +5 GP!');
  };

  const loadOnlineBundle = async (uid: string, fallbackNick?: string) => {
    setOnlineLoaded(false);
    let bundle = await fetchUserBundle(uid);

    // Se o perfil ou o vínculo com a KTZ ainda não existir, cria e vincula automaticamente
    if (!bundle || !bundle.party) {
      await joinOrCreateKtzParty(uid, fallbackNick || heroName || 'Aprendiz');
      bundle = await fetchUserBundle(uid);
      if (!bundle) return;
    }

    const p = bundle.profile;
    const loadedLevel = p.level ?? 1;
    setHeroName(p.username);
    const loadedMetrics: HeroMetrics = { ...DEFAULT_METRICS, ...(p.metrics ?? {}) };
    const loadedStats: PlayerStats = {
      level: loadedLevel,
      hp: p.hp ?? 50,
      max_hp: p.max_hp ?? 50,
      mp: p.mp ?? 30,
      max_mp: p.max_mp ?? 32,
      xp: p.xp ?? 0,
      xp_to_next: getXpToNextLevel(loadedLevel),
      gold: p.gold ?? 0,
      heroClass: p.hero_class ?? 'apprentice',
      buffs: p.buffs ?? { ...ZERO_ATTRS },
      rebirths: p.rebirths ?? 0,
      allocatedStats: p.allocated_stats ?? { ...ZERO_ATTRS },
      guardCharges: loadedMetrics.postureState?.guardCharges ?? 0,
      critGuarantee: Boolean(loadedMetrics.postureState?.critGuarantee),
      shadowCharges: loadedMetrics.postureState?.shadowCharges ?? 0,
    };
    setAppearance(p.appearance ?? DEFAULT_APPEARANCE);
    setEquipped(p.equipped ?? DEFAULT_EQUIPPED);
    setCostume(p.costume ?? DEFAULT_EQUIPPED);
    setUseCostume(Boolean(p.use_costume));
    setInventory(Array.isArray(p.inventory) ? p.inventory : DEFAULT_INVENTORY);
    setStable(normalizeStableState(p.stable ?? DEFAULT_STABLE));

    // Reconcilia skills coletivas da KTZ perdidas em modo offline/segundo plano + debuffs no Boss atual
    const reconciled = reconcilePartySkillMessages({
      messages: bundle.messages,
      currentUserId: uid,
      stats: loadedStats,
      bossMods: {},
      lastAppliedAt: loadedMetrics.lastAppliedPartyEffectAt,
      appliedIds: loadedMetrics.appliedPartyEffectIds,
    });
    setStats(reconciled.nextStats);
    setBossMods(reconciled.nextBossMods);
    const finalMetrics: HeroMetrics = {
      ...loadedMetrics,
      lastAppliedPartyEffectAt: reconciled.nextLastAppliedAt,
      appliedPartyEffectIds: reconciled.nextAppliedIds,
    };
    setMetrics(finalMetrics);
    if (reconciled.toastMessage) {
      showToast(reconciled.toastMessage);
    }
    if (finalMetrics.seasonSeen !== SEASON_VERSION && !localStorage.getItem(WELCOME_SEEN_KEY)) {
      setWelcomeOpen(true);
    }
    setStudyEntries(Array.isArray(p.study_entries) ? p.study_entries : []);
    setWorkoutEntries(Array.isArray(p.workout_entries) ? p.workout_entries : []);
    setRemoteParty(bundle.party);
    setRemoteMembers(bundle.members);
    setMessages(
      bundle.messages.length > 0
        ? bundle.messages.map((m) => ({
            id: m.id,
            author: m.username,
            kind: m.kind,
            text: m.content,
            time: new Date(m.created_at).toLocaleTimeString('pt-BR', {
              hour: '2-digit',
              minute: '2-digit',
            }),
          }))
        : [
            {
              id: 'ktz-welcome',
              author: 'Sistema',
              kind: 'system',
              text: 'Bem-vindo à KTZ - Know The Zero! Registre estudos e treinos para enfrentar o Boss.',
              time: 'Agora',
            },
          ]
    );
    setOnlineLoaded(true);
  };

  const refreshSupabaseSession = async () => {
    if (!isSupabaseConfigured()) {
      setUserId(null);
      setUserEmail(null);
      setOnlineLoaded(false);
      setRemoteParty(null);
      setRemoteMembers([]);
      return;
    }
    const supabase = createClient();
    const { data } = await supabase.auth.getUser();
    const uid = data.user?.id ?? null;
    const metaNick = (data.user?.user_metadata?.username as string | undefined) ?? undefined;
    setUserId(uid);
    setUserEmail(data.user?.email ?? null);
    if (uid) {
      await loadOnlineBundle(uid, metaNick);
    } else {
      setOnlineLoaded(false);
      setRemoteParty(null);
      setRemoteMembers([]);
    }
  };

  useEffect(() => {
    if (!isSupabaseConfigured()) return;
    let cancelled = false;
    createClient()
      .auth.getUser()
      .then(({ data }) => {
        if (cancelled) return;
        const uid = data.user?.id ?? null;
        const metaNick = (data.user?.user_metadata?.username as string | undefined) ?? undefined;
        setUserId(uid);
        setUserEmail(data.user?.email ?? null);
        if (uid) {
          loadOnlineBundle(uid, metaNick);
        } else if (localStorage.getItem(WELCOME_SEEN_KEY)) {
          // Abre o modal de conta automaticamente apenas após já ter visto as boas-vindas da Temporada 1.0.0
          setAuthOpen(true);
        }
      });
    return () => {
      cancelled = true;
    };
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, []);

  useEffect(() => {
    if (!hydrated || !userId || !onlineLoaded || !isSupabaseConfigured()) return;
    const t = setTimeout(async () => {
      const metricsWithPosture: HeroMetrics = {
        ...metrics,
        postureState: {
          guardCharges: stats.guardCharges ?? 0,
          critGuarantee: Boolean(stats.critGuarantee),
          shadowCharges: stats.shadowCharges ?? 0,
        },
      };
      const res = await syncProfileToSupabase(userId, {
        username: heroName,
        hero_class: stats.heroClass,
        level: stats.level,
        hp: stats.hp,
        max_hp: stats.max_hp,
        mp: stats.mp,
        max_mp: stats.max_mp,
        xp: stats.xp,
        xp_to_next: stats.xp_to_next,
        gold: stats.gold,
        rebirths: stats.rebirths ?? 0,
        allocated_stats: stats.allocatedStats ?? ZERO_ATTRS,
        buffs: stats.buffs ?? ZERO_ATTRS,
        appearance,
        equipped,
        costume,
        use_costume: useCostume,
        inventory,
        stable,
        metrics: metricsWithPosture,
        study_entries: studyEntries,
        workout_entries: workoutEntries,
      });
      if (!res.ok) {
        showToast(
          res.outdated
            ? '⚠️ Nova versão disponível! Recarregue a página para salvar seu progresso.'
            : '⚠️ Falha temporária ao salvar no servidor. Verifique sua conexão.'
        );
      }
    }, 600);
    return () => clearTimeout(t);
  }, [
    hydrated,
    userId,
    onlineLoaded,
    heroName,
    stats,
    appearance,
    equipped,
    costume,
    useCostume,
    inventory,
    stable,
    metrics,
    studyEntries,
    workoutEntries,
  ]);

  useEffect(() => {
    if (!remoteParty?.id || !isSupabaseConfigured()) return;
    const supabase = createClient();
    const pid = remoteParty.id;

    const channel = supabase
      .channel(`ktz-${pid}`)
      .on(
        'postgres_changes',
        { event: 'UPDATE', schema: 'public', table: 'parties', filter: `id=eq.${pid}` },
        (payload) => {
          setRemoteParty(payload.new as RemoteParty);
        }
      )
      .on(
        'postgres_changes',
        { event: '*', schema: 'public', table: 'profiles', filter: `party_id=eq.${pid}` },
        () => {
          supabase
            .from('profiles')
            .select('*')
            .eq('party_id', pid)
            .then(({ data }) => {
              if (data) setRemoteMembers(data as RemoteProfile[]);
            });
        }
      )
      .on(
        'postgres_changes',
        { event: 'INSERT', schema: 'public', table: 'party_messages', filter: `party_id=eq.${pid}` },
        (payload) => {
          const m = payload.new as {
            id: string;
            user_id?: string | null;
            username: string;
            kind: 'chat' | 'system';
            content: string;
            created_at: string;
          };
          // Aplica efeitos coletivos de skills de membros aliados da KTZ em tempo real (com dedup)
          const reconciled = reconcilePartySkillMessages({
            messages: [m],
            currentUserId: userIdRef.current,
            stats: statsRef.current,
            bossMods: bossModsRef.current,
            lastAppliedAt: metricsRef.current.lastAppliedPartyEffectAt,
            appliedIds: metricsRef.current.appliedPartyEffectIds,
          });
          if (reconciled.appliedCount > 0) {
            statsRef.current = reconciled.nextStats;
            bossModsRef.current = reconciled.nextBossMods;
            setStats(reconciled.nextStats);
            setBossMods(reconciled.nextBossMods);
          }
          if (
            reconciled.appliedCount > 0 ||
            reconciled.nextAppliedIds.length !== (metricsRef.current.appliedPartyEffectIds?.length ?? 0)
          ) {
            const nextMetrics: HeroMetrics = {
              ...metricsRef.current,
              lastAppliedPartyEffectAt: reconciled.nextLastAppliedAt,
              appliedPartyEffectIds: reconciled.nextAppliedIds,
            };
            metricsRef.current = nextMetrics;
            setMetrics((prevM) => ({
              ...prevM,
              lastAppliedPartyEffectAt: reconciled.nextLastAppliedAt,
              appliedPartyEffectIds: reconciled.nextAppliedIds,
            }));
          }
          if (reconciled.toastMessage) {
            showToast(reconciled.toastMessage);
          }
          setMessages((prev) => {
            if (prev.some((x) => x.id === m.id)) return prev;
            return [
              {
                id: m.id,
                author: m.username,
                kind: m.kind,
                text: m.content,
                time: new Date(m.created_at).toLocaleTimeString('pt-BR', {
                  hour: '2-digit',
                  minute: '2-digit',
                }),
              },
              ...prev.slice(0, 99),
            ];
          });
        }
      )
      .subscribe();

    const refreshPartyFromServer = async () => {
      const fresh = await fetchLatestPartyBoss(pid);
      if (fresh) {
        setRemoteParty((prev) => {
          if (!prev) return fresh;
          if (
            prev.boss_stage !== fresh.boss_stage ||
            prev.boss_hp !== fresh.boss_hp ||
            prev.boss_max_hp !== fresh.boss_max_hp
          ) {
            return fresh;
          }
          return prev;
        });
      }
      const { data } = await supabase.from('profiles').select('*').eq('party_id', pid);
      if (data) setRemoteMembers(data as RemoteProfile[]);

      const freshMsgs = await fetchLatestPartyMessages(pid, 80);
      if (freshMsgs.length > 0) {
        const reconciled = reconcilePartySkillMessages({
          messages: freshMsgs,
          currentUserId: userIdRef.current,
          stats: statsRef.current,
          bossMods: bossModsRef.current,
          lastAppliedAt: metricsRef.current.lastAppliedPartyEffectAt,
          appliedIds: metricsRef.current.appliedPartyEffectIds,
        });
        if (
          reconciled.appliedCount > 0 ||
          reconciled.nextAppliedIds.length !== (metricsRef.current.appliedPartyEffectIds?.length ?? 0)
        ) {
          if (reconciled.appliedCount > 0) {
            statsRef.current = reconciled.nextStats;
            bossModsRef.current = reconciled.nextBossMods;
            setStats(reconciled.nextStats);
            setBossMods(reconciled.nextBossMods);
          }
          const nextMetrics: HeroMetrics = {
            ...metricsRef.current,
            lastAppliedPartyEffectAt: reconciled.nextLastAppliedAt,
            appliedPartyEffectIds: reconciled.nextAppliedIds,
          };
          metricsRef.current = nextMetrics;
          setMetrics((prevM) => ({
            ...prevM,
            lastAppliedPartyEffectAt: reconciled.nextLastAppliedAt,
            appliedPartyEffectIds: reconciled.nextAppliedIds,
          }));
          if (reconciled.toastMessage) {
            showToast(reconciled.toastMessage);
          }
        }
        setMessages(
          freshMsgs.map((fm) => ({
            id: fm.id,
            author: fm.username,
            kind: fm.kind,
            text: fm.content,
            time: new Date(fm.created_at).toLocaleTimeString('pt-BR', {
              hour: '2-digit',
              minute: '2-digit',
            }),
          }))
        );
      }
    };

    const handleVisibility = () => {
      if (document.visibilityState === 'visible') {
        void refreshPartyFromServer();
      }
    };
    const handleFocus = () => {
      void refreshPartyFromServer();
    };
    document.addEventListener('visibilitychange', handleVisibility);
    window.addEventListener('focus', handleFocus);
    const pollId = setInterval(() => {
      void refreshPartyFromServer();
    }, 60_000);

    return () => {
      document.removeEventListener('visibilitychange', handleVisibility);
      window.removeEventListener('focus', handleFocus);
      clearInterval(pollId);
      supabase.removeChannel(channel);
    };
  }, [remoteParty?.id, userId]);

  // Recompensa compartilhada automática para toda a guilda KTZ quando um Boss cai:
  // - Todos os membros recebem 100% do XP do Boss + fôlego (+25% STA / +15% MP) para ninguém ficar atrás.
  // - Quem atacou o Boss também recebe Ouro, Ovos/Poções e chance de Equipamento.
  useEffect(() => {
    if (!hydrated || !remoteParty) return;
    const partyStage = remoteParty.boss_stage ?? 1;
    if (partyStage <= 1) return;

    // Proteção para recém-chegados: não concede XP retroativo de Bosses derrotados antes de entrar
    if (metrics.lastClaimedBossStage === undefined) {
      const tId = setTimeout(() => {
        setMetrics((m) => ({
          ...m,
          currentBossStage: partyStage,
          currentBossDamage: 0,
          currentBossAssist: 0,
          lastClaimedBossStage: partyStage - 1,
        }));
      }, 0);
      return () => clearTimeout(tId);
    }

    const lastClaimed = metrics.lastClaimedBossStage;
    if (lastClaimed >= partyStage - 1) return;

    // Anti-exploit: se a mudança recente para o estágio atual foi uma troca manual no Catálogo (🧭),
    // não concede recompensas retroativas de derrota de Bosses intermediários.
    const latestSwitchMsg = messages.find(
      (msg) =>
        msg.kind === 'system' &&
        msg.text.includes('🧭') &&
        msg.text.includes(`#${partyStage} `)
    );
    const latestDefeatMsg = messages.find(
      (msg) =>
        msg.kind === 'system' &&
        msg.text.includes('🏆') &&
        msg.text.includes('golpe final') &&
        msg.text.includes(`#${partyStage} `)
    );
    if (latestSwitchMsg && !latestDefeatMsg) {
      const tId = setTimeout(() => {
        setBossMods({});
        setStats((s) => ({ ...s, buffs: { ...ZERO_ATTRS } }));
        setMetrics((m) => ({
          ...m,
          currentBossStage: partyStage,
          currentBossDamage: 0,
          currentBossAssist: 0,
          lastClaimedBossStage: partyStage - 1,
        }));
      }, 0);
      return () => clearTimeout(tId);
    }

    const startStage = Math.max(lastClaimed + 1, partyStage - 5);
    let nextStats = stats;
    let totalXpGained = 0;
    let totalGoldGained = 0;
    let totalEggs = 0;
    let totalPotions = 0;
    let bossesCounted = 0;
    const droppedLabels: string[] = [];
    let nextInv = [...inventory];
    let lastBossName = '';

    for (let s = startStage; s <= partyStage - 1; s++) {
      const prevBoss = getProgressiveBoss(s);
      lastBossName = prevBoss.name;
      const hist = metrics.bossStageHistory?.[String(s)];
      const myStageDmg =
        hist?.damage ??
        (metrics.currentBossStage === s ? (metrics.currentBossDamage ?? 0) : 0);
      const myStageAssist =
        hist?.assist ??
        (metrics.currentBossStage === s ? (metrics.currentBossAssist ?? 0) : 0);
      const contrib = getBossContributionReward(
        myStageDmg,
        prevBoss.maxHp,
        prevBoss.rewardXp,
        prevBoss.rewardGold,
        myStageAssist
      );

      const victoryRes = grantXpAndResources(nextStats, totalAttributes, {
        xp: contrib.xp,
        goldDelta: contrib.gold,
        bossVictoryRestore: true,
        resetBuffs: true,
      });
      nextStats = victoryRes.nextStats;
      totalXpGained += contrib.xp;

      if (contrib.tierId !== 'absent') {
        totalGoldGained += contrib.gold;
        totalEggs += contrib.drops;
        totalPotions += contrib.drops;
        bossesCounted += 1;
        const sharedGearDrop = rollBossEquipmentDrop(nextInv, s, contrib.equipMode);
        if (sharedGearDrop && !nextInv.includes(sharedGearDrop.item.id)) {
          nextInv = [...nextInv, sharedGearDrop.item.id];
          droppedLabels.push(sharedGearDrop.label);
        }
      }
    }

    const tId = setTimeout(() => {
      setStats(nextStats);
      setBossMods({});
      if (totalEggs > 0 || totalPotions > 0) {
        setStable((prev) => ({
          ...prev,
          eggs: prev.eggs + totalEggs,
          potions: prev.potions + totalPotions,
        }));
      }
      if (nextInv.length !== inventory.length) {
        setInventory(nextInv);
      }
      setMetrics((m) => {
        const alreadyOnNewBoss = (m.currentBossStage ?? 1) >= partyStage;
        return {
          ...m,
          bossesDefeated: m.bossesDefeated + bossesCounted,
          totalGoldEarned: m.totalGoldEarned + totalGoldGained,
          currentBossStage: alreadyOnNewBoss ? m.currentBossStage : partyStage,
          currentBossDamage: alreadyOnNewBoss ? (m.currentBossDamage ?? 0) : 0,
          currentBossAssist: alreadyOnNewBoss ? (m.currentBossAssist ?? 0) : 0,
          lastClaimedBossStage: partyStage - 1,
        };
      });

      const stagesLabel =
        partyStage - 1 > startStage ? `${partyStage - startStage} Bosses` : lastBossName;
      if (totalGoldGained > 0) {
        const dropText = droppedLabels.length > 0 ? ` · 🎁 ${droppedLabels.join(', ')}` : '';
        showToast(
          `🏆 A KTZ derrotou ${stagesLabel}! +${totalGoldGained} GP, +${totalXpGained} XP, +${totalEggs} Ovo/Poção${dropText} e +25% STA / +15% MP!`
        );
      } else {
        showToast(
          `🏆 A KTZ derrotou ${stagesLabel}! Como membro do clã você recebeu +${totalXpGained} XP e +25% STA / +15% MP (ataque o próximo para ganhar GP e drops)!`
        );
      }
    }, 0);
    return () => clearTimeout(tId);
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [remoteParty?.boss_stage, hydrated]);

  // Recalibra proporcionalmente o Boss ativo caso ainda esteja com o HP antigo (pré-update cooperativo)
  useEffect(() => {
    if (!hydrated) return;
    if (remoteParty) {
      const stage = remoteParty.boss_stage ?? 1;
      const expected = getProgressiveBoss(stage);
      if (remoteParty.boss_max_hp < expected.maxHp) {
        const ratio = Math.max(0.05, Math.min(1, remoteParty.boss_hp / Math.max(1, remoteParty.boss_max_hp)));
        const nextHp = Math.max(1, Math.round(expected.maxHp * ratio));
        updateRemotePartyBoss(remoteParty.id, {
          boss_hp: nextHp,
          boss_max_hp: expected.maxHp,
          boss_attack: expected.attack,
          reward_gold: expected.rewardGold,
          reward_xp: expected.rewardXp,
        });
      }
    } else {
      const expected = getProgressiveBoss(party.bossStage);
      if (party.bossMaxHp < expected.maxHp) {
        const ratio = Math.max(0.05, Math.min(1, party.bossHp / Math.max(1, party.bossMaxHp)));
        const nextHp = Math.max(1, Math.round(expected.maxHp * ratio));
        const tId = setTimeout(() => {
          setParty((p) => ({
            ...p,
            bossHp: nextHp,
            bossMaxHp: expected.maxHp,
            bossAttack: expected.attack,
            rewardGold: expected.rewardGold,
            rewardXp: expected.rewardXp,
          }));
        }, 0);
        return () => clearTimeout(tId);
      }
    }
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [hydrated, remoteParty?.id, remoteParty?.boss_stage, remoteParty?.boss_max_hp]);

  const handleSelectBossMission = (bossIndex: number, cycle: number) => {
    const targetStage = cycle * BOSS_CATALOG.length + bossIndex + 1;
    const chosen = getBossAtIndexAndCycle(bossIndex, cycle);

    setBossMods({});
    setStats((s) => ({ ...s, buffs: { ...ZERO_ATTRS } }));
    setMetrics((m) => ({
      ...m,
      currentBossStage: targetStage,
      currentBossDamage: 0,
      currentBossAssist: 0,
      lastClaimedBossStage: Math.max(m.lastClaimedBossStage ?? 0, targetStage - 1),
    }));

    if (remoteParty) {
      updateRemotePartyBoss(remoteParty.id, {
        boss_stage: targetStage,
        boss_id: chosen.id,
        boss_name: chosen.name,
        boss_sprite: chosen.sprite,
        boss_hp: chosen.maxHp,
        boss_max_hp: chosen.maxHp,
        boss_attack: chosen.attack,
        reward_gold: chosen.rewardGold,
        reward_xp: chosen.rewardXp,
      });
    } else {
      setParty((p) => ({
        ...p,
        bossStage: targetStage,
        bossId: chosen.id,
        bossName: chosen.name,
        bossSprite: chosen.sprite,
        bossHp: chosen.maxHp,
        bossMaxHp: chosen.maxHp,
        bossAttack: chosen.attack,
        rewardGold: chosen.rewardGold,
        rewardXp: chosen.rewardXp,
      }));
    }

    pushActionLog(
      `🧭 ${heroName} alterou o Boss da Guilda para #${targetStage} ${chosen.name} (${chosen.maxHp} HP)!`
    );
    showToast(`🧭 Boss alterado para #${targetStage} ${chosen.name} (${chosen.maxHp} HP)!`);
  };

  const handleBuyArmoire = (count = 1) => {
    const cost = 40 * count;
    if (stats.gold < cost) return;

    const simInventory = [...inventory];
    let totalEggs = 0;
    let totalPotions = 0;
    const newEquipNames: string[] = [];
    let lastSingleLabel = '';

    for (let i = 0; i < count; i++) {
      const reward = rollArmoireReward(simInventory);
      lastSingleLabel = reward.label;
      if (reward.kind === 'equipment') {
        if (!simInventory.includes(reward.item.id)) {
          simInventory.push(reward.item.id);
        }
        newEquipNames.push(reward.item.name);
      } else if (reward.kind === 'stable_pack') {
        totalEggs += reward.eggs;
        totalPotions += reward.potions;
      }
    }

    const armoireRes = grantXpAndResources(stats, totalAttributes, {
      goldDelta: -cost,
    });
    setStats(armoireRes.nextStats);
    setMetrics((m) => ({
      ...m,
      armoireOpened: m.armoireOpened + count,
    }));
    if (simInventory.length > inventory.length) {
      setInventory(simInventory);
    }
    if (totalEggs > 0 || totalPotions > 0) {
      setStable((prev) => ({
        ...prev,
        eggs: prev.eggs + totalEggs,
        potions: prev.potions + totalPotions,
      }));
    }

    if (count === 1) {
      pushActionLog(`🎁 ${heroName} abriu o Armoire Encantado e ganhou: ${lastSingleLabel}!`);
      showToast(`🎁 Armoire Encantado: ${lastSingleLabel}!`);
    } else {
      const parts: string[] = [];
      if (newEquipNames.length > 0) parts.push(`${newEquipNames.length} equips`);
      if (totalEggs > 0) parts.push(`${totalEggs} Ovos`);
      if (totalPotions > 0) parts.push(`${totalPotions} Poções`);
      const summary = parts.join(', ');
      pushActionLog(`🎁 ${heroName} abriu ${count}x o Armoire Encantado: ${summary}!`);
      showToast(`🎁 ${count}x Armoire: ${summary}!`);
    }
  };

  const handleExportSave = () => {
    const payload = JSON.stringify(
      { heroName, stats, studyEntries, workoutEntries, party, appearance, equipped, costume, useCostume, inventory, stable, metrics, messages },
      null,
      2
    );
    const blob = new Blob([payload], { type: 'application/json' });
    const url = URL.createObjectURL(blob);
    const a = document.createElement('a');
    a.href = url;
    a.download = 'habitquest-backup.json';
    a.click();
    URL.revokeObjectURL(url);
    showToast('💾 Backup exportado!');
  };

  const handleImportSave = (jsonText: string) => {
    try {
      const parsed = JSON.parse(jsonText);
      if (parsed.heroName) setHeroName(parsed.heroName);
      if (parsed.stats) {
        const importedLevel = parsed.stats.level ?? DEFAULT_STATS.level;
        setStats({
          ...DEFAULT_STATS,
          ...parsed.stats,
          xp_to_next: getXpToNextLevel(importedLevel),
        });
      }
      if (parsed.studyEntries) setStudyEntries(parsed.studyEntries);
      if (parsed.workoutEntries) setWorkoutEntries(parsed.workoutEntries);
      if (parsed.party) setParty({ ...DEFAULT_PARTY, ...parsed.party });
      if (parsed.appearance) setAppearance(parsed.appearance);
      if (parsed.equipped) setEquipped(parsed.equipped);
      if (parsed.costume) setCostume(parsed.costume);
      if (typeof parsed.useCostume === 'boolean') setUseCostume(parsed.useCostume);
      if (parsed.inventory) setInventory(parsed.inventory);
      if (parsed.stable) setStable(normalizeStableState(parsed.stable));
      if (parsed.metrics) setMetrics({ ...DEFAULT_METRICS, ...parsed.metrics });
      if (parsed.messages) setMessages(parsed.messages);
      showToast('✅ Backup restaurado com sucesso!');
    } catch {
      showToast('❌ Arquivo de backup inválido.');
    }
  };

  const handleSendChat = (text: string) => {
    if (remoteParty) {
      sendRemotePartyMessage(remoteParty.id, userId, heroName, text, 'chat');
      return;
    }
    setMessages((prev) => [
      {
        id: crypto.randomUUID(),
        author: heroName,
        kind: 'chat',
        text,
        time: new Date().toLocaleTimeString('pt-BR', { hour: '2-digit', minute: '2-digit' }),
      },
      ...prev.slice(0, 99),
    ]);
  };

  const activeBossStage = remoteParty ? (remoteParty.boss_stage ?? 1) : party.bossStage;
  const activeBossName = remoteParty ? remoteParty.boss_name : party.bossName;
  const activeBossSprite = remoteParty ? remoteParty.boss_sprite : party.bossSprite;
  const activeBossHp = remoteParty ? remoteParty.boss_hp : party.bossHp;
  const activeBossMaxHp = remoteParty ? remoteParty.boss_max_hp : party.bossMaxHp;
  const activeRewardGold = remoteParty ? remoteParty.reward_gold : party.rewardGold;
  const activeRewardXp = remoteParty ? remoteParty.reward_xp : party.rewardXp;
  const supabaseReady = isSupabaseConfigured();

  const guildReferenceLevel = useMemo(() => {
    const levels = remoteMembers.map((m) => (m.id === userId ? stats.level : m.level));
    if (levels.length === 0) levels.push(stats.level);
    return getGuildReferenceLevel(levels);
  }, [remoteMembers, userId, stats.level]);

  const catchUpInfo = getCatchUpInfo(stats.level, guildReferenceLevel);

  const [nowTs, setNowTs] = useState<number | null>(null);
  useEffect(() => {
    const initId = setTimeout(() => setNowTs(Date.now()), 0);
    const tickId = setInterval(() => setNowTs(Date.now()), 30_000);
    const onFocusOrVis = () => {
      if (!document.hidden) setNowTs(Date.now());
    };
    window.addEventListener('focus', onFocusOrVis);
    document.addEventListener('visibilitychange', onFocusOrVis);
    return () => {
      clearTimeout(initId);
      clearInterval(tickId);
      window.removeEventListener('focus', onFocusOrVis);
      document.removeEventListener('visibilitychange', onFocusOrVis);
    };
  }, []);

  const questsState = useMemo(
    () =>
      nowTs !== null
        ? syncQuestsPeriod(metrics.quests, new Date(nowTs), studyEntries, workoutEntries, heroName)
        : null,
    [metrics.quests, nowTs, studyEntries, workoutEntries, heroName]
  );

  useEffect(() => {
    if (!questsState) return;
    const m = metrics.quests;
    if (
      !m ||
      m.dailyKey !== questsState.dailyKey ||
      m.weeklyKey !== questsState.weeklyKey ||
      m.monthlyKey !== questsState.monthlyKey
    ) {
      const tId = setTimeout(() => {
        setMetrics((prev) => ({ ...prev, quests: questsState }));
      }, 0);
      return () => clearTimeout(tId);
    }
  }, [metrics.quests, questsState]);

  const periodTotals = useMemo(
    () =>
      nowTs !== null
        ? computePeriodTotals(studyEntries, workoutEntries, new Date(nowTs), heroName)
        : {
            daily: { studyMinutes: 0, questionsDone: 0, runKm: 0, workoutsCount: 0 },
            weekly: { studyMinutes: 0, questionsDone: 0, runKm: 0, workoutsCount: 0 },
            monthly: { studyMinutes: 0, questionsDone: 0, runKm: 0, workoutsCount: 0 },
          },
    [studyEntries, workoutEntries, nowTs, heroName]
  );

  const dailyQuests = useMemo(
    () =>
      questsState
        ? buildQuestProgressList(
            questsState.dailyQuestIds,
            questsState.dailyClaimedIds,
            periodTotals.daily,
            stats.level
          )
        : [],
    [questsState, periodTotals.daily, stats.level]
  );

  const weeklyQuests = useMemo(
    () =>
      questsState
        ? buildQuestProgressList(
            questsState.weeklyQuestIds,
            questsState.weeklyClaimedIds,
            periodTotals.weekly,
            stats.level
          )
        : [],
    [questsState, periodTotals.weekly, stats.level]
  );

  const monthlyQuests = useMemo(
    () =>
      questsState
        ? buildQuestProgressList(
            MONTHLY_QUESTS_POOL.map((q) => q.id),
            questsState.monthlyClaimedIds,
            periodTotals.monthly,
            stats.level
          )
        : [],
    [questsState, periodTotals.monthly, stats.level]
  );

  const canClaimMonthlyBonus =
    Boolean(questsState) &&
    monthlyQuests.length === MONTHLY_QUESTS_POOL.length &&
    monthlyQuests.every((q) => q.completed) &&
    !questsState!.monthlyBonusClaimed;

  const readyQuestsCount =
    [...dailyQuests, ...weeklyQuests, ...monthlyQuests].filter((q) => q.completed && !q.claimed)
      .length +
    (canClaimMonthlyBonus ? 1 : 0) +
    (questsState?.pendingMonthlyChest ? 1 : 0);

  const activeCompensation = useMemo(() => {
    if (!hydrated || !userId) return null;
    const key = heroName.trim().toLowerCase();
    const pkg = COMPENSATION_PACKAGES[key];
    if (!pkg) return null;
    if (metrics.claimedCompensations?.includes(COMPENSATION_ID)) return null;
    return pkg;
  }, [hydrated, userId, heroName, metrics.claimedCompensations]);

  const handleClaimCompensation = () => {
    if (!activeCompensation) return;
    const equipDrop = rollCompensationEquipment(activeCompensation.missedBosses, inventory);
    const res = grantXpAndResources(stats, totalAttributes, {
      xp: activeCompensation.xp,
      goldDelta: activeCompensation.gold,
      fullRestore: true,
    });
    setStats(res.nextStats);
    setStable((prev) => ({
      ...prev,
      eggs: prev.eggs + activeCompensation.eggs,
      potions: prev.potions + activeCompensation.potions,
    }));
    if (equipDrop && !inventory.includes(equipDrop.item.id)) {
      setInventory((prev) => [...prev, equipDrop.item.id]);
    }
    setMetrics((m) => ({
      ...m,
      bossesDefeated: m.bossesDefeated + activeCompensation.missedBosses,
      totalGoldEarned: m.totalGoldEarned + activeCompensation.gold,
      claimedCompensations: [...(m.claimedCompensations ?? []), COMPENSATION_ID],
    }));
    const dropLabel = equipDrop ? ` · 🎁 ${equipDrop.label}` : '';
    pushActionLog(
      `🛡️ ${heroName} resgatou o Baú de Compensação (${activeCompensation.missedBosses} Bosses): +${activeCompensation.xp} XP, +${activeCompensation.gold} GP, +${activeCompensation.eggs} Ovos/Poções${dropLabel}!`
    );
    showToast(
      `🎁 Compensação resgatada! +${activeCompensation.xp} XP, +${activeCompensation.gold} GP${dropLabel}`
    );
  };

  const canCheckInToday =
    nowTs !== null && canClaimDailyCheckIn(metrics.checkin, new Date(nowTs));
  const currentCheckInStreak = metrics.checkin?.streak ?? 0;

  const handleClaimCheckIn = () => {
    const now = new Date();
    const todayKey = getDayKey(now);
    if (!canClaimDailyCheckIn(metrics.checkin, now)) return;

    const nextStreak = getProjectedStreak(metrics.checkin, now);
    const reward = computeCheckInReward(stats.level, stats.max_hp, stats.max_mp, nextStreak);

    const res = grantXpAndResources(stats, totalAttributes, {
      goldDelta: reward.gold,
    });
    const nextStats: PlayerStats = {
      ...res.nextStats,
      hp: Math.min(res.nextStats.max_hp, res.nextStats.hp + reward.staRestore),
      mp: Math.min(res.nextStats.max_mp, res.nextStats.mp + reward.mpRestore),
    };
    setStats(nextStats);

    let extraEggs = 0;
    let extraPotions = 0;
    let armoireLabel = '';

    if (reward.milestoneBonus === 'egg_or_potion') {
      if (Math.random() < 0.5) extraEggs += 1;
      else extraPotions += 1;
    } else if (reward.milestoneBonus === 'egg_and_potion') {
      extraEggs += 1;
      extraPotions += 1;
    } else if (reward.milestoneBonus === 'armoire') {
      const drop = rollArmoireReward(inventory);
      armoireLabel = drop.label;
      if (drop.kind === 'equipment') {
        if (!inventory.includes(drop.item.id)) {
          setInventory((prev) => [...prev, drop.item.id]);
        }
      } else if (drop.kind === 'stable_pack') {
        extraEggs += drop.eggs;
        extraPotions += drop.potions;
      }
    }

    if (extraEggs > 0 || extraPotions > 0) {
      setStable((prev) => ({
        ...prev,
        eggs: prev.eggs + extraEggs,
        potions: prev.potions + extraPotions,
      }));
    }

    setMetrics((prev) => ({
      ...prev,
      totalGoldEarned: prev.totalGoldEarned + reward.gold,
      checkin: {
        lastClaimDayKey: todayKey,
        streak: nextStreak,
        bestStreak: Math.max(prev.checkin?.bestStreak ?? prev.checkin?.streak ?? 0, nextStreak),
        totalCheckIns: (prev.checkin?.totalCheckIns ?? DEFAULT_CHECKIN_STATE.totalCheckIns) + 1,
      },
    }));

    const bonusParts: string[] = [];
    if (extraEggs > 0) bonusParts.push(`+${extraEggs} Ovo`);
    if (extraPotions > 0) bonusParts.push(`+${extraPotions} Poção`);
    if (armoireLabel) bonusParts.push(`🎁 ${armoireLabel}`);
    const bonusText = bonusParts.length > 0 ? ` · ${bonusParts.join(', ')}` : '';

    pushActionLog(
      `📅 ${heroName} fez Check-in Diário (${nextStreak}d): +${reward.gold} GP, +${reward.staRestore} STA, +${reward.mpRestore} MP${bonusText}!`
    );
    showToast(
      `📅 Check-in ${nextStreak}d! +${reward.gold} GP, +${reward.staRestore} STA, +${reward.mpRestore} MP${bonusText}`
    );
  };

  const handleInspectLocal = () => {
    setInspectedMember({
      id: userId ?? 'local-hero',
      username: heroName,
      hero_class: stats.heroClass,
      level: stats.level,
      hp: stats.hp,
      max_hp: stats.max_hp,
      mp: stats.mp,
      max_mp: stats.max_mp,
      xp: stats.xp,
      xp_to_next: stats.xp_to_next,
      gold: stats.gold,
      is_sleeping: false,
      rebirths: stats.rebirths ?? 0,
      allocated_stats: stats.allocatedStats ?? { ...ZERO_ATTRS },
      buffs: stats.buffs ?? { ...ZERO_ATTRS },
      appearance,
      equipped,
      costume,
      use_costume: useCostume,
      inventory,
      stable,
      metrics,
      study_entries: studyEntries,
      workout_entries: workoutEntries,
      party_id: remoteParty?.id ?? null,
    });
  };

  const handleClaimQuest = (questId: string, cycle: QuestCycle) => {
    const def = getQuestById(questId);
    if (!def) return;

    const list =
      cycle === 'daily' ? dailyQuests : cycle === 'weekly' ? weeklyQuests : monthlyQuests;
    const item = list.find((q) => q.def.id === questId);
    if (!item || !item.completed || item.claimed) return;

    const { gold, eggOrPotionChance, guaranteedEggOrPotion, eggs = 0, potions = 0 } =
      def.reward;
    const xp = item.scaledXp;

    let bonusEggs = eggs;
    let bonusPotions = potions;
    if (guaranteedEggOrPotion || (eggOrPotionChance && Math.random() < eggOrPotionChance)) {
      if (Math.random() < 0.5) bonusEggs += 1;
      else bonusPotions += 1;
    }

    const res = grantXpAndResources(stats, totalAttributes, {
      xp,
      goldDelta: gold,
    });
    setStats(res.nextStats);

    if (bonusEggs > 0 || bonusPotions > 0) {
      setStable((prev) => ({
        ...prev,
        eggs: prev.eggs + bonusEggs,
        potions: prev.potions + bonusPotions,
      }));
    }

    setMetrics((prev) => {
      const synced = syncQuestsPeriod(prev.quests, new Date(), studyEntries, workoutEntries, heroName);
      return {
        ...prev,
        totalGoldEarned: prev.totalGoldEarned + gold,
        quests: {
          ...synced,
          dailyClaimedIds:
            cycle === 'daily'
              ? [...synced.dailyClaimedIds, questId]
              : synced.dailyClaimedIds,
          weeklyClaimedIds:
            cycle === 'weekly'
              ? [...synced.weeklyClaimedIds, questId]
              : synced.weeklyClaimedIds,
          monthlyClaimedIds:
            cycle === 'monthly'
              ? [...synced.monthlyClaimedIds, questId]
              : synced.monthlyClaimedIds,
          totalQuestsCompleted: (synced.totalQuestsCompleted ?? 0) + 1,
        },
      };
    });

    const extraParts: string[] = [];
    if (bonusEggs > 0) extraParts.push(`+${bonusEggs} Ovo`);
    if (bonusPotions > 0) extraParts.push(`+${bonusPotions} Poção`);
    if (cycle === 'weekly') {
      const weeklyEquip = rollWeeklyQuestEquipmentDrop(inventory);
      if (weeklyEquip && !inventory.includes(weeklyEquip.item.id)) {
        setInventory((prev) => [...prev, weeklyEquip.item.id]);
        extraParts.push(`🎁 ${weeklyEquip.label}`);
      }
    }
    const extraText = extraParts.length > 0 ? ` · ${extraParts.join(', ')}` : '';

    pushActionLog(
      `🎯 ${heroName} concluiu a missão "${def.title}": +${xp} XP, +${gold} GP${extraText}!`
    );
    showToast(`🎯 Missão Concluída! +${xp} XP, +${gold} GP${extraText}`);
  };

  const openMonthlyChest = (tier: MonthlyChestTier, isPending: boolean) => {
    const spec = MONTHLY_CHEST_TIERS[tier];
    const equipDrop = rollMonthlyChestEquipment(tier, inventory);
    const scaledBonusXp = getQuestXpForLevel(spec.xp, stats.level);
    const res = grantXpAndResources(stats, totalAttributes, {
      xp: scaledBonusXp,
      goldDelta: spec.gold,
    });
    setStats(res.nextStats);

    const extraEggs = spec.eggs;
    const extraPotions = spec.potions;
    if (extraEggs > 0 || extraPotions > 0) {
      setStable((prev) => ({
        ...prev,
        eggs: prev.eggs + extraEggs,
        potions: prev.potions + extraPotions,
      }));
    }

    if (equipDrop && !inventory.includes(equipDrop.item.id)) {
      setInventory((prev) => [...prev, equipDrop.item.id]);
    }

    setMetrics((prev) => {
      const synced = syncQuestsPeriod(prev.quests, new Date(), studyEntries, workoutEntries, heroName);
      return {
        ...prev,
        totalGoldEarned: prev.totalGoldEarned + spec.gold,
        quests: {
          ...synced,
          monthlyBonusClaimed: isPending ? synced.monthlyBonusClaimed : true,
          pendingMonthlyChest: isPending ? null : synced.pendingMonthlyChest,
        },
      };
    });

    const parts = [`+${scaledBonusXp} XP`, `+${spec.gold} GP`];
    if (extraEggs > 0) parts.push(`+${extraEggs} Ovo`);
    if (extraPotions > 0) parts.push(`+${extraPotions} Poção`);
    if (equipDrop) parts.push(`🎁 ${equipDrop.label}`);
    const summary = parts.join(', ');

    pushActionLog(`👑 ${heroName} abriu o ${spec.name} (${tier}/4 Metas Mensais): ${summary}!`);
    showToast(`👑 ${spec.name}! ${summary}`);
  };

  const handleClaimMonthlyBonus = () => {
    if (!canClaimMonthlyBonus) return;
    openMonthlyChest(4, false);
  };

  const handleClaimPendingChest = () => {
    if (!questsState?.pendingMonthlyChest) return;
    openMonthlyChest(questsState.pendingMonthlyChest.tier, true);
  };

  const handleSpinRoulette = (): RouletteSpinResult => {
    const curState = metrics.roulette ?? DEFAULT_ROULETTE_STATE;
    const res = spinRoulette(curState, inventory, new Date());
    if (!res.ok) {
      showToast(
        res.reason === 'locked'
          ? '🔒 A Roleta abre em 27/11 às 00h00 (Brasília)!'
          : '🎟️ Você não tem Fichas da Roleta. Estude ou treine para carregar!'
      );
      return res;
    }

    if (res.reward.gold > 0) {
      setStats((s) => ({ ...s, gold: s.gold + res.reward.gold }));
    }
    if (res.reward.eggs > 0 || res.reward.potions > 0) {
      setStable((prev) => ({
        ...prev,
        eggs: prev.eggs + res.reward.eggs,
        potions: prev.potions + res.reward.potions,
      }));
    }
    if (res.reward.item && !inventory.includes(res.reward.item.id)) {
      setInventory((prev) => [...prev, res.reward.item!.id]);
    }

    setMetrics((m) => ({
      ...m,
      totalGoldEarned: m.totalGoldEarned + res.reward.gold,
      fragments: (m.fragments ?? 0) + res.reward.fragments,
      roulette: res.nextState,
    }));

    setTimeout(() => {
      pushActionLog(`🎡 ${heroName} girou a Roleta e ganhou: ${res.nextState.lastPrizeLabel}!`);
      showToast(`🎡 Roleta: ${res.nextState.lastPrizeLabel}!`);
    }, 4600);

    return res;
  };

  const handleUpgradeItem = (item: EquipmentItem) => {
    const curEnhancements = metrics.itemEnhancements ?? {};
    const curLv = curEnhancements[item.id] ?? 0;
    if (curLv >= MAX_ENHANCEMENT_LEVEL) {
      showToast('✨ Este item já atingiu o nível máximo (+5)!');
      return;
    }
    const cost = getForgeUpgradeCost(item, curLv);
    if (!cost) return;

    const curFrags = metrics.fragments ?? 0;
    if (curFrags < cost.fragments || stats.gold < cost.gold) {
      showToast(`💎 Recursos insuficientes (${cost.fragments} Frag. + ${cost.gold} GP)!`);
      return;
    }

    const nextLv = curLv + 1;
    setStats((s) => ({ ...s, gold: s.gold - cost.gold }));
    setMetrics((m) => ({
      ...m,
      fragments: (m.fragments ?? 0) - cost.fragments,
      itemEnhancements: {
        ...(m.itemEnhancements ?? {}),
        [item.id]: nextLv,
      },
    }));
    pushActionLog(`⚒️ ${heroName} aprimorou ${item.name} para +${nextLv}!`);
    showToast(`⚒️ ${item.name} aprimorado para +${nextLv}!`);
  };

  const handleSalvageItems = (itemIds: string[]) => {
    if (itemIds.length === 0) return;
    const idSet = new Set(itemIds);
    const curEnhancements = metrics.itemEnhancements ?? {};
    let totalFrags = 0;
    const salvagedIds: string[] = [];

    for (const id of inventory) {
      if (!idSet.has(id) || salvagedIds.includes(id)) continue;
      const item = getEquipmentById(id);
      if (!item || !canSalvageItem(item, equipped, costume)) continue;
      totalFrags += getItemSalvageFragments(item, curEnhancements[id] ?? 0);
      salvagedIds.push(id);
    }

    if (salvagedIds.length === 0 || totalFrags <= 0) {
      showToast('⚠️ Nenhum item elegível para desfragmentar.');
      return;
    }
    if (deckBonuses.fragmentsPct > 0) {
      totalFrags = Math.round(totalFrags * (1 + deckBonuses.fragmentsPct / 100));
    }

    const removedSet = new Set(salvagedIds);
    setInventory((prev) => prev.filter((id) => !removedSet.has(id)));
    setMetrics((m) => {
      const nextEnh = { ...(m.itemEnhancements ?? {}) };
      for (const id of salvagedIds) delete nextEnh[id];
      return {
        ...m,
        fragments: (m.fragments ?? 0) + totalFrags,
        itemEnhancements: nextEnh,
      };
    });
    pushActionLog(
      `💎 ${heroName} desfragmentou ${salvagedIds.length} item(ns) e obteve +${totalFrags} Fragmentos!`
    );
    showToast(`💎 +${totalFrags} Fragmentos obtidos (${salvagedIds.length} item(ns))!`);
  };

  const handleSelectUniverse = (universeId: string) => {
    const nowMs = Date.now();
    setMetrics((m) => ({
      ...m,
      universes: switchActiveUniverse(m.universes ?? DEFAULT_UNIVERSES_STATE, universeId, nowMs),
    }));
    showToast('🌌 Expedição iniciada no novo universo!');
  };

  const handleCollectUniverseCards = (universeId: string): CollectedCardDrop[] => {
    const nowMs = Date.now();
    const cur = metrics.universes ?? DEFAULT_UNIVERSES_STATE;
    const { nextState, collected } = collectUniverseCards(cur, nowMs, universeId);
    if (collected.length === 0) return [];

    setMetrics((m) => ({ ...m, universes: nextState }));
    const labels = collected.map((d) => `${d.card.name}${d.isNew ? ' (NOVA!)' : ` (x${d.newCount})`}`);
    pushActionLog(`🃏 ${heroName} coletou ${collected.length} carta(s) na Expedição: ${labels.join(', ')}!`);
    showToast(`🃏 +${collected.length} carta(s) coletada(s)!`);
    return collected;
  };

  const handleToggleDeckCard = (cardId: string) => {
    const cur = metrics.universes ?? DEFAULT_UNIVERSES_STATE;
    const { nextState, action } = toggleDeckCard(cur, cardId);
    if (action === 'deck_full') {
      showToast('🃏 Deck cheio (máx. 3 cartas)! Remova uma antes de equipar outra.');
      return;
    }
    if (action === 'not_owned') return;
    setMetrics((m) => ({ ...m, universes: nextState }));
    showToast(action === 'equipped' ? '🃏 Carta equipada no Deck Ativo!' : '🃏 Carta removida do Deck.');
  };

  const syncedUniversesNow =
    nowTs !== null
      ? syncUniverseProgress(metrics.universes ?? DEFAULT_UNIVERSES_STATE, nowTs)
      : (metrics.universes ?? DEFAULT_UNIVERSES_STATE);
  const readyUniverseCards = Object.values(syncedUniversesNow.progressByUniverse ?? {}).reduce(
    (acc, ms) => acc + Math.min(MAX_STORED_CARDS, Math.floor(Math.max(0, ms) / CARD_CYCLE_MS)),
    0
  );

  const showRegistroSection = activeSection === 'registro';
  const showQuestsSection = activeSection === 'quests';
  const showRouletteSection = activeSection === 'roleta';
  const showUniversesSection = activeSection === 'universos';
  const showKtzSection = activeSection === 'ktz';
  const rouletteUnlockedNow = nowTs !== null ? isRouletteUnlocked(new Date(nowTs)) : false;
  const gearMode: 'inventory' | 'shop' | null =
    activeSection === 'inventario'
      ? 'inventory'
      : activeSection === 'loja'
        ? 'shop'
        : null;

  return (
    <div className="min-h-screen flex flex-col pb-20 md:pb-8 bg-[#1a181d] text-[#f3f1f7]">
      <HabiticaHeader
        heroName={heroName}
        userEmail={userEmail}
        stats={stats}
        unallocatedPoints={unallocatedPoints}
        appearance={appearance}
        equipped={equipped}
        costume={costume}
        useCostume={useCostume}
        petId={stable.equippedPet}
        ownedEquipmentCount={inventory.length}
        ownedPetsCount={Object.keys(stable.pets).length}
        totalAttributes={totalAttributes}
        bossStage={activeBossStage}
        bossName={activeBossName}
        bossSprite={activeBossSprite}
        bossHp={activeBossHp}
        bossMaxHp={activeBossMaxHp}
        bossAttack={activeBossAttack}
        bossMods={bossMods}
        remoteMembers={remoteMembers}
        activeSection={activeSection}
        invTab={invTab}
        shopFilter={shopFilter}
        readyQuestsCount={readyQuestsCount}
        rouletteTokens={metrics.roulette?.tokens ?? 0}
        rouletteUnlocked={rouletteUnlockedNow}
        readyUniverseCards={readyUniverseCards}
        canClaimCheckIn={canCheckInToday}
        checkInStreak={currentCheckInStreak}
        catchUpPercent={catchUpInfo.bonusPercent}
        guildReferenceLevel={guildReferenceLevel}
        supabaseReady={supabaseReady}
        onSelectSection={(sec) => {
          setActiveSection(sec);
          if (sec === 'ktz') setMobileTab('ktz');
          else if (sec === 'quests') setMobileTab('quests');
          else if (sec === 'roleta') setMobileTab('roleta');
          else if (sec === 'universos') setMobileTab('universos');
          else if (sec === 'inventario') setMobileTab('inventario');
          else if (sec === 'loja') setMobileTab('loja');
          else if (mobileTab !== 'study' && mobileTab !== 'workout') setMobileTab('study');
        }}
        onSelectInvTab={setInvTab}
        onSelectShopFilter={setShopFilter}
        onOpenStats={() => setStatsOpen(true)}
        onOpenCheckIn={() => setCheckInOpen(true)}
        onInspectMember={(m) => setInspectedMember(m)}
        onOpenAuth={() => setAuthOpen(true)}
      />

      {/* Gaveta de Classes e Habilidades (Estilo Habitica Skills Drawer) */}
      {showRegistroSection && (
        <SkillsBar
          heroClass={stats.heroClass}
          level={stats.level}
          mp={stats.mp}
          guardCharges={stats.guardCharges}
          critGuarantee={stats.critGuarantee}
          shadowCharges={stats.shadowCharges}
          buffs={stats.buffs}
          bossMods={bossMods}
          dailySkillCounts={
            nowTs !== null && metrics.dailySkillCasts?.dayKey === getDayKey(new Date(nowTs))
              ? metrics.dailySkillCasts.counts
              : {}
          }
          onChangeClass={handleChangeClass}
          onCastSkill={handleCastSkill}
        />
      )}

      {/* Notificação Flutuante Estilo Habitica */}
      {toast && (
        <div className="fixed top-16 right-4 z-50 bg-[#271b3d] border-2 border-[#925cf3] text-white text-xs sm:text-sm font-condensed font-bold px-4 py-2.5 rounded-md shadow-2xl">
          {toast}
        </div>
      )}

      {/* Aba 1: REGISTRO (Resumo Missão Diária + Colunas de Estudo Teórico + Treinamento Físico Diário) */}
      {showRegistroSection && (
        <>
          <QuestsSummaryStrip
            dailyQuest={dailyQuests[0]}
            readyCount={readyQuestsCount}
            onOpenQuests={() => {
              setActiveSection('quests');
              setMobileTab('quests');
            }}
            onClaimDaily={(qId) => handleClaimQuest(qId, 'daily')}
          />
          <main className="max-w-7xl w-full mx-auto px-4 pt-3 grid grid-cols-1 lg:grid-cols-2 gap-4">
            <div className={mobileTab === 'workout' ? 'hidden md:block' : 'block'}>
              <StudyLogCard
                entries={studyEntries}
                stats={stats}
                totalAttributes={totalAttributes}
                bossAttack={activeBossAttack}
                bossMods={bossMods}
                catchUpMult={catchUpInfo.multiplier}
                deckBonuses={deckBonuses}
                onAddStudy={handleAddStudy}
                onDeleteStudy={handleDeleteStudy}
              />
            </div>

            <div className={mobileTab === 'study' ? 'hidden md:block' : 'block'}>
              <WorkoutLogCard
                entries={workoutEntries}
                stats={stats}
                totalAttributes={totalAttributes}
                bossAttack={activeBossAttack}
                bossMods={bossMods}
                catchUpMult={catchUpInfo.multiplier}
                deckBonuses={deckBonuses}
                onAddWorkout={handleAddWorkout}
                onDeleteWorkout={handleDeleteWorkout}
              />
            </div>
          </main>
        </>
      )}

      {/* Aba Missões (Diária, Semanais e Metas Mensais) */}
      {showQuestsSection && questsState && (
        <QuestsPanel
          level={stats.level}
          dailyQuests={dailyQuests}
          weeklyQuests={weeklyQuests}
          monthlyQuests={monthlyQuests}
          monthlyBonusClaimed={questsState.monthlyBonusClaimed}
          pendingMonthlyChest={questsState.pendingMonthlyChest}
          totalQuestsCompleted={questsState.totalQuestsCompleted}
          dailyKey={questsState.dailyKey}
          weeklyKey={questsState.weeklyKey}
          monthlyKey={questsState.monthlyKey}
          onClaimQuest={handleClaimQuest}
          onClaimMonthlyBonus={handleClaimMonthlyBonus}
          onClaimPendingChest={handleClaimPendingChest}
          onPeriodTick={() => setNowTs(Date.now())}
        />
      )}

      {/* Aba Roleta de Produção */}
      {showRouletteSection && (
        <main className="max-w-7xl w-full mx-auto px-4 pt-4">
          <RoulettePanel
            roulette={metrics.roulette ?? DEFAULT_ROULETTE_STATE}
            onSpin={handleSpinRoulette}
          />
        </main>
      )}

      {/* Aba Exploração de Universos & Coleção de Cartas */}
      {showUniversesSection && (
        <main className="max-w-7xl w-full mx-auto px-4 pt-4">
          <UniversesPanel
            universes={metrics.universes ?? DEFAULT_UNIVERSES_STATE}
            appearance={appearance}
            equipped={equipped}
            costume={costume}
            useCostume={useCostume}
            petId={stable.equippedPet}
            onSelectUniverse={handleSelectUniverse}
            onCollectCards={handleCollectUniverseCards}
            onToggleDeckCard={handleToggleDeckCard}
          />
        </main>
      )}

      {/* Abas 2 & 3: INVENTÁRIO e LOJA (Views de Página Inteira Estilo Habitica) */}
      <EquipmentPanel
        mode={gearMode}
        invTab={invTab}
        shopFilter={shopFilter}
        onChangeInvTab={setInvTab}
        gold={stats.gold}
        hp={stats.hp}
        maxHp={stats.max_hp}
        heroClass={stats.heroClass}
        appearance={appearance}
        equipped={equipped}
        costume={costume}
        useCostume={useCostume}
        inventory={inventory}
        stable={stable}
        totalAttributes={totalAttributes}
        fragments={metrics.fragments ?? 0}
        fragmentsPct={deckBonuses.fragmentsPct}
        enhancements={metrics.itemEnhancements ?? {}}
        onUpgradeItem={handleUpgradeItem}
        onSalvageItems={handleSalvageItems}
        onChangeAppearance={setAppearance}
        onBuyItem={handleBuyItem}
        onBuyBatchItems={handleBuyBatchItems}
        onBuyPotion={handleBuyPotion}
        onBuyArmoire={handleBuyArmoire}
        onBuyHatchPotion={handleBuyHatchPotion}
        onSellEgg={handleSellEgg}
        onSellPotion={handleSellPotion}
        onToggleEquip={handleToggleEquip}
        onUnequipSlot={handleUnequipSlot}
        onClearAllEquipped={handleClearAllEquipped}
        onAutoEquipBest={handleAutoEquipBest}
        onToggleCostumeEquip={handleToggleCostumeEquip}
        onUnequipCostumeSlot={handleUnequipCostumeSlot}
        onClearCostume={handleClearCostume}
        onCopyBattleToCostume={handleCopyBattleToCostume}
        onToggleUseCostume={() => setUseCostume((v) => !v)}
        onHatchEgg={handleHatchEgg}
        onTogglePet={handleTogglePet}
      />

      {/* Aba 4: KTZ - KNOW THE ZERO (2 Colunas Estilo Guild/Party do Habitica) */}
      <PartyPanel
        visible={showKtzSection}
        isOnline={Boolean(userId)}
        heroName={heroName}
        heroStats={stats}
        heroMetrics={metrics}
        heroAppearance={appearance}
        heroEquipped={equipped}
        heroCostume={costume}
        heroUseCostume={useCostume}
        heroPetId={stable.equippedPet}
        remoteParty={remoteParty}
        remoteMembers={remoteMembers}
        bossId={remoteParty ? remoteParty.boss_id : party.bossId}
        bossStage={activeBossStage}
        bossName={activeBossName}
        bossSprite={activeBossSprite}
        bossHp={activeBossHp}
        bossMaxHp={activeBossMaxHp}
        bossAttack={activeBossAttack}
        bossMods={bossMods}
        rewardGold={activeRewardGold}
        rewardXp={activeRewardXp}
        messages={messages}
        onSendChat={handleSendChat}
        onSelectBossMission={handleSelectBossMission}
        onInspectMember={(m) => setInspectedMember(m)}
        onInspectLocal={handleInspectLocal}
        onOpenAuth={() => setAuthOpen(true)}
      />

      {/* Modais: Boas-Vindas Temporada 1.0.0, Perfil/Atributos/Conquistas, Check-in Diário, Inspeção de Membro e Conta */}
      <WelcomeSeasonModal
        open={welcomeOpen}
        onClose={() => {
          localStorage.setItem(WELCOME_SEEN_KEY, '1');
          setWelcomeOpen(false);
          setMetrics((m) => ({ ...m, seasonSeen: SEASON_VERSION }));
          if (!userId && isSupabaseConfigured()) {
            setAuthOpen(true);
          }
        }}
      />

      <CompensationModal
        open={!welcomeOpen && Boolean(activeCompensation)}
        pkg={activeCompensation}
        onClaim={handleClaimCompensation}
      />

      <DailyCheckInModal
        open={checkInOpen}
        onClose={() => setCheckInOpen(false)}
        level={stats.level}
        maxHp={stats.max_hp}
        maxMp={stats.max_mp}
        checkinState={metrics.checkin}
        canClaimToday={canCheckInToday}
        onClaimCheckIn={handleClaimCheckIn}
      />

      <MemberProfileModal
        member={inspectedMember}
        bossStage={activeBossStage}
        onClose={() => setInspectedMember(null)}
      />
      <StatsModal
        open={statsOpen}
        onClose={() => setStatsOpen(false)}
        level={stats.level}
        rebirths={stats.rebirths ?? 0}
        unallocatedPoints={unallocatedPoints}
        petsCount={Object.keys(stable.pets).length}
        attributes={totalAttributes}
        metrics={metrics}
        studyEntries={studyEntries}
        workoutEntries={workoutEntries}
        onAllocateStat={handleAllocateStat}
        onRebirth={handleRebirth}
        onResetLocal={handleResetLocal}
        onExportSave={handleExportSave}
        onImportSave={handleImportSave}
      />

      <AuthModal
        open={authOpen}
        onClose={() => setAuthOpen(false)}
        heroName={heroName}
        onChangeHeroName={setHeroName}
        userEmail={userEmail}
        onAuthSuccess={refreshSupabaseSession}
      />

      <footer className="max-w-7xl w-full mx-auto px-4 py-3 text-center text-[11px] font-condensed text-[#7e7791]">
        HabitQuest KTZ · v{APP_VERSION}
      </footer>

      {/* Barra de Navegação Inferior no Mobile (8 Abas Estilo Habitica Mobile) */}
      <nav className="md:hidden fixed bottom-0 inset-x-0 z-30 bg-[#36205d] border-t border-[#4f2a93] grid grid-cols-8">
        {[
          { id: 'study', label: 'Estudo', icon: <BookOpen className="w-4 h-4" /> },
          { id: 'workout', label: 'Treino', icon: <Dumbbell className="w-4 h-4" /> },
          { id: 'quests', label: 'Missões', icon: <ScrollText className="w-4 h-4" />, badge: readyQuestsCount },
          {
            id: 'roleta',
            label: 'Roleta',
            icon: <Disc3 className="w-4 h-4" />,
            badge: rouletteUnlockedNow ? (metrics.roulette?.tokens ?? 0) : 0,
          },
          {
            id: 'universos',
            label: 'Cartas',
            icon: <Compass className="w-4 h-4" />,
            badge: readyUniverseCards,
          },
          { id: 'inventario', label: 'Mochila', icon: <ShoppingBag className="w-4 h-4" /> },
          { id: 'loja', label: 'Lojas', icon: <Store className="w-4 h-4" /> },
          { id: 'ktz', label: 'KTZ', icon: <Users className="w-4 h-4" /> },
        ].map((tab) => (
          <button
            key={tab.id}
            onClick={() => {
              const id = tab.id as MobileTab;
              setMobileTab(id);
              if (id === 'ktz') setActiveSection('ktz');
              else if (id === 'quests') setActiveSection('quests');
              else if (id === 'roleta') setActiveSection('roleta');
              else if (id === 'universos') setActiveSection('universos');
              else if (id === 'inventario') setActiveSection('inventario');
              else if (id === 'loja') setActiveSection('loja');
              else setActiveSection('registro');
            }}
            className={`relative flex flex-col items-center justify-center py-2 text-[10px] font-condensed gap-0.5 ${
              mobileTab === tab.id ? 'text-[#ffbe5d] font-bold bg-[#271b3d]/50' : 'text-[#d6c7ff]/80'
            }`}
          >
            {tab.icon}
            <span>{tab.label}</span>
            {tab.badge && tab.badge > 0 ? (
              <span className="absolute top-1 right-2 px-1 rounded-full bg-[#ffbe5d] text-[#1a181d] text-[9px] font-extrabold leading-tight">
                {tab.badge}
              </span>
            ) : null}
          </button>
        ))}
      </nav>
    </div>
  );
}
