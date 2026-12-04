'use client';

import React, { useEffect, useMemo, useRef, useState } from 'react';
import { BookOpen, Compass, Disc3, Dumbbell, ScrollText, ShoppingBag, Store, Users } from 'lucide-react';
import { APP_VERSION } from '@/lib/version';
import { formatShortDateTime } from '@/lib/game/datetime';
import { getClassFamily, REBIRTH_MIN_LEVEL } from '@/lib/game/classes';
import {
  applyClassSkill,
  BossCombatModifiers,
  calculateStudyReward,
  calculateWorkoutReward,
  computeExpectedMaxHp,
  computeExpectedMaxMp,
  getCatchUpInfo,
  getGuildReferenceLevel,
  getUnallocatedStatPoints,
  getXpToNextLevel,
  grantXpAndResources,
  MAX_DAILY_QUESTIONS,
  MAX_DAILY_STUDY_MINUTES,
  MAX_STUDY_MINUTES_PER_ENTRY,
  MAX_STUDY_QUESTIONS_PER_ENTRY,
  PlayerStats,
  ZERO_ATTRS,
} from '@/lib/game/formulas';
import {
  Attributes,
  CharacterAppearance,
  computeTotalAttributes,
  CombatHeroClass,
  COSMETIC_CHEST_PRICE,
  DEFAULT_APPEARANCE,
  DEFAULT_EQUIPPED,
  DEFAULT_INVENTORY,
  EQUIPMENT_CATALOG,
  EquipmentItem,
  PlayableHeroClass,
  EquipmentSlot,
  EquippedGear,
  getEquipmentById,
  getItemEffectiveStats,
  getItemRarity,
  isDropOnlyRarity,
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
  computeStableBonuses,
  DEFAULT_STABLE,
  formatPetName,
  getDisplayedPetId,
  grantLocalBondXp,
  hatchPetsLocal,
  normalizeStableState,
  PetCatalogEntry,
  rollTaskDrop,
  StableState,
} from '@/lib/game/pets';
import {
  DEFAULT_METRICS,
  HeroMetrics,
  rollArmoireReward,
  rollBossEquipmentDrop,
  rollMonthlyChestEquipment,
  rollWeeklyQuestEquipmentDrop,
} from '@/lib/game/achievements';
import {
  formatCardioEntryBadge,
  getCardioEquivalentKm,
  MAX_DAILY_CARDIO_KM_EQ,
  MAX_DAILY_MUSC_WORKOUTS,
  validateCardioInput,
} from '@/lib/game/cardio';
import {
  buildQuestProgressList,
  computePeriodTotals,
  getDayKey,
  getQuestById,
  getQuestXpForLevel,
  MONTHLY_CHEST_TIERS,
  MONTHLY_QUESTS_POOL,
  MonthlyChestTier,
  normalizePendingMonthlyChests,
  PendingMonthlyChest,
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
  callGameRpc,
  claimBossDefeatRewardsRpc,
  ensureKtzMembershipRpc,
  fetchLatestPartyBoss,
  fetchLatestPartyMessages,
  fetchServerNowMs,
  fetchUserBundle,
  RemoteParty,
  RemotePlayerGrant,
  RemoteProfile,
  sendRemoteChatMessage,
  syncCosmeticsToSupabase,
} from '@/lib/supabase/data';
import { parsePartySkillMessage } from '@/lib/game/party-effects';
import {
  canSalvageItem,
  getForgeUpgradeCost,
  getItemSalvageFragments,
  getTotalSalvageFragmentsBonusPct,
  MAX_ENHANCEMENT_LEVEL,
} from '@/lib/game/forge';
import {
  addRouletteEnergy,
  computeStudyRouletteEnergy,
  computeWorkoutRouletteEnergy,
  DEFAULT_ROULETTE_STATE,
  getRoulettePrizeMeta,
  isRouletteUnlocked,
  RoulettePrizeId,
  RouletteSpinResult,
  spinRoulette,
} from '@/lib/game/roulette';
import { RoulettePanel } from '@/components/RoulettePanel';
import { ArmoireRewardsModal, ArmoireRewardsResult } from '@/components/ArmoireRewardsModal';
import {
  accelerateUniverseProgress,
  CARD_CYCLE_MS,
  CollectedCardDrop,
  collectUniverseCards,
  computeDeckBonuses,
  computeStudyExpeditionBoostMs,
  computeWorkoutExpeditionBoostMs,
  DEFAULT_UNIVERSES_STATE,
  getCardById,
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
import { ClassEvolutionModal } from '@/components/ClassEvolutionModal';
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
  max_mp: 51,
  xp: 0,
  xp_to_next: 350,
  gold: 0,
  heroClass: 'apprentice',
  buffs: { ...ZERO_ATTRS },
};

const DEFAULT_MESSAGES: PartyChatMessage[] = [
  {
    id: 'm1',
    author: 'Sistema',
    kind: 'system',
    text: 'Clã KTZ - Know The Zero iniciado! Registre estudos e treinos para enfrentar os Bosses.',
    time: 'Agora',
  },
];

function formatRpcErrorMessage(code?: string): string {
  if (!code) return '⚠️ Não foi possível concluir a ação no servidor.';
  const clean = code.replace(/^[A-Z0-9_]+:\s*/, '');
  if (code.startsWith('APP_VERSION_OUTDATED')) {
    if (typeof window !== 'undefined') {
      setTimeout(() => window.location.reload(), 1800);
    }
    return '⚠️ Nova versão disponível! Recarregando para v3.3.1...';
  }
  if (code.includes('DAILY_STUDY_CAP') || code.includes('DAILY_QUESTIONS_CAP') || code.includes('STUDY_MAX_')) {
    return `⚠️ ${clean}`;
  }
  if (
    code.includes('CARDIO_COHERENCE') ||
    code.includes('DAILY_CARDIO_CAP') ||
    code.includes('DAILY_MUSC_CAP')
  ) {
    return `⚠️ ${clean}`;
  }
  if (code.includes('SKILL_DAILY_LIMIT') || code.includes('DAILY_SKILL_LIMIT')) {
    return '⏳ Limite diário desta habilidade atingido!';
  }
  if (
    code.includes('SKILL_USELESS_HEAL') ||
    code.includes('FULL_STAMINA') ||
    code.includes('PARTY_FULL_STAMINA')
  ) {
    return '💚 Toda a equipe (ou seu herói) já está com Estamina cheia!';
  }
  if (code.includes('SKILL_USELESS_MANA') || code.includes('ALLIES_FULL_MANA')) {
    return '💙 Os aliados já estão com Mana cheia!';
  }
  if (code.includes('SKILL_BUFF_MAXED') || code.includes('BUFF_MAXED')) {
    return '🛡️ Buff já está no limite máximo (+25)!';
  }
  if (code.includes('SKILL_ALREADY_WEAKENED') || code.includes('BOSS_ALREADY_WEAKENED')) {
    return '🛡️ O Boss já está Enfraquecido!';
  }
  if (code.includes('SKILL_WRONG_CLASS')) {
    return '🎭 Esta habilidade pertence a outra classe!';
  }
  if (code.includes('CLASS_LOCKED') || code.includes('CLASS_ALREADY_CHOSEN')) {
    return '🔒 Classe já definida! Use o Orbe do Renascimento ou Pergaminho de Redestino.';
  }
  if (code.includes('INSUFFICIENT_MP') || code.includes('NO_MP')) {
    return '⚡ Mana insuficiente!';
  }
  if (code.includes('SKILL_INSUFFICIENT_GOLD')) {
    return '🪙 Ouro insuficiente para conjurar esta habilidade!';
  }
  if (code.includes('COSMETIC_POOL_COMPLETE')) {
    return '✨ Você já coletou todos os visuais cosméticos disponíveis!';
  }
  if (code.includes('PARALYZE_IMMUNITY')) {
    return '⚡ O Boss ainda está imune à Paralisia!';
  }
  if (code.includes('TRIAL_') || code.includes('NO_REDESTINY_SCROLL')) {
    return `⚠️ ${clean}`;
  }
  if (code.includes('REBIRTH_REQUIRES_LEVEL_50')) {
    return `🌟 O Renascimento exige Nível ${REBIRTH_MIN_LEVEL} ou superior.`;
  }
  if (code.includes('INVALID_COUNT')) {
    return '⚠️ Quantidade inválida para compra em lote.';
  }
  if (code.includes('INSUFFICIENT_GOLD')) return '🪙 Ouro insuficiente!';
  if (code.includes('NOT_PARTY_LEADER')) return '🔒 Apenas o líder da guilda pode trocar ou reiniciar o Boss!';
  if (code.includes('DROP_ONLY_ITEM')) return '🔒 Item exclusivo de Drop/Roleta não pode ser comprado na loja.';
  if (code.includes('ALREADY_PURCHASED')) return '🛍️ Item já adquirido anteriormente nesta conta.';
  if (code.includes('ROULETTE_LOCKED')) return '🔒 A Roleta abre apenas na data programada (horário do servidor)!';
  if (code.includes('NO_ROULETTE_TOKENS')) return '🎟️ Você não tem Fichas da Roleta!';
  return `⚠️ ${clean}`;
}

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
  const [sessionRecentItemIds, setSessionRecentItemIds] = useState<string[]>([]);
  const [armoireModalData, setArmoireModalData] = useState<ArmoireRewardsResult | null>(null);
  const [stable, setStable] = useState<StableState>(DEFAULT_STABLE);
  const [metrics, setMetrics] = useState<HeroMetrics>(DEFAULT_METRICS);

  const [activeSection, setActiveSection] = useState<ActiveSection>('registro');
  const [mobileTab, setMobileTab] = useState<MobileTab>('study');
  const [invTab, setInvTab] = useState<InventorySubTab>('equipment');
  const [shopFilter, setShopFilter] = useState<ShopSubTab>('all');

  const [statsOpen, setStatsOpen] = useState(false);
  const [evolutionOpen, setEvolutionOpen] = useState(false);
  const [authOpen, setAuthOpen] = useState(false);
  const [checkInOpen, setCheckInOpen] = useState(false);
  const [welcomeOpen, setWelcomeOpen] = useState(false);
  const [inspectedMember, setInspectedMember] = useState<RemoteProfile | null>(null);
  const [nowTs, setNowTs] = useState<number | null>(null);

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
  const [isActionPending, setIsActionPending] = useState(false);
  const [bossMods, setBossMods] = useState<BossCombatModifiers>({});
  const [playerGrant, setPlayerGrant] = useState<RemotePlayerGrant | null>(null);

  const statsRef = useRef(stats);
  const metricsRef = useRef(metrics);
  const inventoryRef = useRef(inventory);
  const bossModsRef = useRef(bossMods);
  const userIdRef = useRef(userId);
  const actionLockRef = useRef(false);
  const claimingDefeatsRef = useRef(false);
  const lastSyncedCosmeticsRef = useRef('');
  const serverAnchorRef = useRef<{ serverMs: number; perfMs: number } | null>(null);

  const getServerNowMs = (): number => {
    if (serverAnchorRef.current) {
      return Math.round(
        serverAnchorRef.current.serverMs + (performance.now() - serverAnchorRef.current.perfMs)
      );
    }
    return Date.now();
  };

  useEffect(() => {
    statsRef.current = stats;
    metricsRef.current = metrics;
    inventoryRef.current = inventory;
    bossModsRef.current = bossMods;
    userIdRef.current = userId;
  }, [stats, metrics, inventory, bossMods, userId]);

  const stableBonuses = useMemo(() => computeStableBonuses(stable), [stable]);

  const deckBonuses = useMemo(() => {
    const base = computeDeckBonuses(metrics.universes?.equippedDeck ?? []);
    const pb = stableBonuses.deckBonuses;
    return {
      ...base,
      bossDamagePct: base.bossDamagePct + (pb.bossDamagePct ?? 0),
      goldPct: base.goldPct + (pb.goldPct ?? 0),
      skillDamagePct: base.skillDamagePct + (pb.skillDamagePct ?? 0),
      critChancePct: base.critChancePct + (pb.critChancePct ?? 0),
      dropChancePct: base.dropChancePct + (pb.dropChancePct ?? 0),
      assistPct: base.assistPct + (pb.assistPct ?? 0),
      fragmentsPct: base.fragmentsPct + (pb.fragmentsPct ?? 0),
      staminaMitigationPct: Math.min(30, base.staminaMitigationPct + (pb.staminaMitigationPct ?? 0)),
    };
  }, [metrics.universes?.equippedDeck, stableBonuses]);

  const totalAttributes = useMemo(() => {
    const gear = computeTotalAttributes(equipped, stats.heroClass, metrics.itemEnhancements);
    const alloc = stats.allocatedStats ?? ZERO_ATTRS;
    return {
      str: gear.str + stats.buffs.str + alloc.str + deckBonuses.attrs.str + stableBonuses.attrs.str,
      int: gear.int + stats.buffs.int + alloc.int + deckBonuses.attrs.int + stableBonuses.attrs.int,
      con: gear.con + stats.buffs.con + alloc.con + deckBonuses.attrs.con + stableBonuses.attrs.con,
      per: gear.per + stats.buffs.per + alloc.per + deckBonuses.attrs.per + stableBonuses.attrs.per,
    };
  }, [equipped, stats.heroClass, stats.buffs, stats.allocatedStats, metrics.itemEnhancements, deckBonuses, stableBonuses]);

  const unallocatedPoints = useMemo(
    () => getUnallocatedStatPoints(stats.level, stats.allocatedStats),
    [stats.level, stats.allocatedStats]
  );

  // Atualiza max_hp e max_mp imediatamente no modo local ao equipar/desequipar ou equipar cartas
  useEffect(() => {
    if (!hydrated || userId) return;
    const expectedMaxHp = computeExpectedMaxHp(stats.level, totalAttributes.con);
    const expectedMaxMp = computeExpectedMaxMp(stats.level, totalAttributes.int);
    if (
      stats.max_hp !== expectedMaxHp ||
      stats.hp > expectedMaxHp ||
      stats.max_mp !== expectedMaxMp ||
      stats.mp > expectedMaxMp
    ) {
      const id = setTimeout(() => {
        setStats((s) => {
          if (
            s.max_hp === expectedMaxHp &&
            s.hp <= expectedMaxHp &&
            s.max_mp === expectedMaxMp &&
            s.mp <= expectedMaxMp
          ) {
            return s;
          }
          return {
            ...s,
            max_hp: expectedMaxHp,
            hp: Math.min(expectedMaxHp, s.hp),
            max_mp: expectedMaxMp,
            mp: Math.min(expectedMaxMp, s.mp),
          };
        });
      }, 0);
      return () => clearTimeout(id);
    }
  }, [
    hydrated,
    userId,
    stats.level,
    stats.max_hp,
    stats.hp,
    stats.max_mp,
    stats.mp,
    totalAttributes.con,
    totalAttributes.int,
  ]);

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
          if (parsed.metrics) setMetrics({ ...DEFAULT_METRICS, ...parsed.metrics });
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
    // Quando autenticado, a fonte da verdade e o Supabase (evita mistura de contas em localStorage)
    if (!hydrated || userId) return;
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
    userId,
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
    if (userId) return;
    setMessages((prev) => [
      {
        id: crypto.randomUUID(),
        author: 'Sistema',
        kind: 'system',
        text,
        time: formatShortDateTime(getServerNowMs()),
      },
      ...prev.slice(0, 99),
    ]);
  };

  const applyServerProfile = (p: RemoteProfile, keepLocalCosmetics = false) => {
    const loadedLevel = p.level ?? 1;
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
      statusEffects: Array.isArray(loadedMetrics.statusEffects) ? loadedMetrics.statusEffects : [],
    };
    setHeroName(p.username);
    setStats(loadedStats);
    setMetrics(loadedMetrics);
    setInventory(Array.isArray(p.inventory) ? p.inventory : DEFAULT_INVENTORY);
    setStable(normalizeStableState(p.stable ?? DEFAULT_STABLE));
    setEquipped(p.equipped ?? DEFAULT_EQUIPPED);
    setStudyEntries(Array.isArray(p.study_entries) ? p.study_entries : []);
    setWorkoutEntries(Array.isArray(p.workout_entries) ? p.workout_entries : []);
    if (!keepLocalCosmetics) {
      const nextApp = p.appearance ?? DEFAULT_APPEARANCE;
      const nextCos = p.costume ?? DEFAULT_EQUIPPED;
      const nextUse = Boolean(p.use_costume);
      lastSyncedCosmeticsRef.current = JSON.stringify({
        appearance: nextApp,
        costume: nextCos,
        useCostume: nextUse,
      });
      setAppearance(nextApp);
      setCostume(nextCos);
      setUseCostume(nextUse);
    }
  };

  const applyServerParty = (rp: RemoteParty) => {
    setRemoteParty(rp);
    setBossMods({
      vulnerable: Boolean(rp.boss_vulnerable),
      weakened: Boolean(rp.boss_weakened),
      physicalArmor: rp.physical_armor ?? 0,
      magicResist: rp.magic_resist ?? 0,
      bossStage: rp.boss_stage ?? 1,
      statusEffects: Array.isArray(rp.status_effects) ? rp.status_effects : [],
    });
  };

  const withActionLock = async <T,>(fn: () => Promise<T>): Promise<T | null> => {
    if (actionLockRef.current) {
      showToast('⏳ Aguarde a ação anterior concluir...');
      return null;
    }
    actionLockRef.current = true;
    setIsActionPending(true);
    try {
      return await fn();
    } finally {
      actionLockRef.current = false;
      setIsActionPending(false);
    }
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
    const targetStage = party.bossStage;
    const targetHp = party.bossHp;
    const targetMaxHp = party.bossMaxHp;
    const bName = party.bossName;
    const rGold = party.rewardGold;
    const rXp = party.rewardXp;

    if (damage <= 0) {
      return { defeated: false, bossName: bName };
    }

    const defeated = targetHp - damage <= 0;

    if (defeated) {
      const nextStage = targetStage + 1;
      const nextBoss = getProgressiveBoss(nextStage);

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
      setMetrics((m) => {
        const nextHist = { ...(m.bossStageHistory ?? {}) };
        delete nextHist[String(targetStage)];
        return {
          ...m,
          bossesDefeated: m.bossesDefeated + 1,
          totalGoldEarned: m.totalGoldEarned + contrib.gold,
          totalBossDamage: (m.totalBossDamage ?? 0) + damage,
          currentBossStage: nextStage,
          currentBossDamage: 0,
          currentBossAssist: 0,
          bossStageHistory: nextHist,
          lastClaimedBossStage: Math.max(m.lastClaimedBossStage ?? 0, targetStage),
        };
      });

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
      };
    }

    const nextHp = Math.max(0, targetHp - damage);
    setMetrics((m) => ({
      ...recordStageContribution(m, targetStage, damage, extraAssist),
      totalBossDamage: (m.totalBossDamage ?? 0) + damage,
    }));

    setParty((p) => ({ ...p, bossHp: nextHp }));
    pushActionLog(`⚔️ ${heroName} causou ${damage} de dano em ${bName} (${sourceLabel}).`);
    return { defeated: false, bossName: bName };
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
      const lvlMp = getClassFamily(res.nextStats.heroClass) === 'wizard' ? 18 : 14;
      showToast(`🎉 Nível ${res.nextStats.level}! +40% STA e +${lvlMp} MP restaurados!${dropText}`);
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

  const handleAddStudy = async (entry: Omit<StudyEntry, 'id' | 'createdAt'>): Promise<boolean> => {
    const mins = Math.max(0, Math.floor(entry.minutes || 0));
    const qs = entry.didQuestions ? Math.max(0, Math.floor(entry.questionsDone || 0)) : 0;
    if (mins <= 0 && (!entry.didQuestions || qs <= 0)) {
      showToast('⚠️ Informe tempo de teoria ou quantidade de questões.');
      return false;
    }
    if (mins > MAX_STUDY_MINUTES_PER_ENTRY || qs > MAX_STUDY_QUESTIONS_PER_ENTRY) {
      showToast(
        `⚠️ Limite por lançamento: ${MAX_STUDY_MINUTES_PER_ENTRY} min e ${MAX_STUDY_QUESTIONS_PER_ENTRY} questões.`
      );
      return false;
    }

    const nowMs = getServerNowMs();
    const now = new Date(nowMs);
    const todayKey = getDayKey(now);
    let todayMins = 0;
    let todayQs = 0;
    for (const s of studyEntries) {
      const ts = s.loggedAt ? new Date(s.loggedAt) : null;
      if (ts && !Number.isNaN(ts.getTime()) && getDayKey(ts) === todayKey) {
        todayMins += Math.max(0, s.minutes || 0);
        if (s.didQuestions) todayQs += Math.max(0, s.questionsDone || 0);
      }
    }
    if (mins > 0 && todayMins + mins > MAX_DAILY_STUDY_MINUTES) {
      showToast(`⚠️ Limite diário de ${MAX_DAILY_STUDY_MINUTES} min (16h) de estudo atingido hoje!`);
      return false;
    }
    if (qs > 0 && todayQs + qs > MAX_DAILY_QUESTIONS) {
      showToast(`⚠️ Limite diário de ${MAX_DAILY_QUESTIONS} questões atingido hoje!`);
      return false;
    }

    if (userId) {
      const ok = await withActionLock(async () => {
        const res = await callGameRpc<{
          deltaXp: number;
          deltaGold: number;
          staminaLost: number;
          bossDamage: number;
          isCritical: boolean;
          leveledUp: boolean;
          nextLevel: number;
          becameExhausted: boolean;
          dropLabel?: string | null;
          bondXpGained?: number;
          petLeveledUp?: boolean;
          petNewLevel?: number;
          petPassiveLabel?: string | null;
          bossDefeated: boolean;
          bossName?: string;
          nextBossName?: string;
        }>('log_study_entry', {
          p_subject: entry.subject,
          p_minutes: mins,
          p_did_questions: entry.didQuestions && qs > 0,
          p_questions_done: qs,
        });
        if (!res.ok || !res.profile) {
          showToast(formatRpcErrorMessage(res.error));
          return false;
        }
        applyServerProfile(res.profile);
        if (res.party) applyServerParty(res.party);
        const r = res.result;
        if (r) {
          const dropText = r.dropLabel ? ` · 🎁 Drop: ${r.dropLabel}!` : '';
          const bondText = r.bondXpGained
            ? r.petLeveledUp
              ? ` · 🐾 Vínculo Nv.${r.petNewLevel}! (+${r.bondXpGained} XP)`
              : ` · 🐾 +${r.bondXpGained} Vínculo`
            : '';
          const passiveText = r.petPassiveLabel ? ` · ✨ ${r.petPassiveLabel}` : '';
          if (r.bossDefeated) {
            const lvlTag = r.leveledUp ? ` · 🎉 Nível ${r.nextLevel}!` : '';
            showToast(
              `🏆 ${r.bossName} derrotado! Espólio + Fragmentos + Vínculo + STA/MP aplicados! Próximo: ${r.nextBossName}${lvlTag}${dropText}${bondText}${passiveText}`
            );
          } else if (r.leveledUp) {
            const lvlMp = getClassFamily(res.profile.hero_class as CombatHeroClass) === 'wizard' ? 18 : 14;
            showToast(`🎉 Nível ${r.nextLevel}! +40% STA e +${lvlMp} MP restaurados!${dropText}${bondText}${passiveText}`);
          } else if (r.becameExhausted) {
            showToast(`⚠️ Estamina zerou (Exausto: -30% GP/Dano, XP normal)!${dropText}${bondText}${passiveText}`);
          } else {
            const critTag = r.isCritical ? '💥 CRÍTICO! ' : '';
            showToast(
              `${critTag}+${r.deltaXp} XP  +${r.deltaGold} GP  -${r.staminaLost} STA  -${r.bossDamage} Boss${dropText}${bondText}${passiveText}`
            );
          }
        }
        return true;
      });
      return Boolean(ok);
    }

    const nowLabel = formatShortDateTime(now);
    const newEntry: StudyEntry = {
      ...entry,
      minutes: mins,
      questionsDone: qs,
      id: crypto.randomUUID(),
      createdAt: nowLabel,
      loggedAt: now.toISOString(),
    };
    setStudyEntries((prev) => [newEntry, ...prev]);

    const parts: string[] = [];
    if (mins > 0) parts.push(`${mins} min`);
    if (entry.didQuestions && qs > 0) parts.push(`${qs} questões`);
    const studyLabel = getStudyDisplayTitle(newEntry);
    const hasCustomSubject = (entry.subject ?? '').trim().length > 0;
    const actionLabel = hasCustomSubject ? `Estudo: ${studyLabel}` : studyLabel;
    pushActionLog(`${heroName} registrou ${actionLabel} (${parts.join(', ')}).`);

    const res = calculateStudyReward(
      stats,
      mins,
      entry.didQuestions && qs > 0,
      qs,
      totalAttributes,
      activeBossAttack,
      bossMods,
      catchUpInfo.multiplier,
      deckBonuses
    );
    processDropAndToast(res, actionLabel);
    setStable((prev) => grantLocalBondXp(prev, Math.max(1, Math.round(mins / 5 + qs * 0.4)), todayKey).nextStable);

    const studyEnergy = computeStudyRouletteEnergy(mins, entry.didQuestions && qs > 0, qs);
    const studyUniBoostMs = computeStudyExpeditionBoostMs(
      mins,
      entry.didQuestions && qs > 0,
      qs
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
    return true;
  };

  const handleAddWorkout = async (entry: Omit<WorkoutEntry, 'id' | 'createdAt'>): Promise<boolean> => {
    if (!entry.cardio && !entry.musculacao) {
      showToast('⚠️ Selecione Cardio e/ou Musculação.');
      return false;
    }
    if (entry.cardio) {
      const cType = entry.cardioType ?? 'running';
      const val = cType === 'hiit' ? (entry.durationMinutes ?? 0) : (entry.km ?? 0);
      const check = validateCardioInput(cType, val, entry.durationMinutes ?? 0);
      if (!check.valid) {
        showToast(`⚠️ ${check.error}`);
        return false;
      }
    }

    const nowMs = getServerNowMs();
    const now = new Date(nowMs);
    const todayKey = getDayKey(now);
    const entryKmEq = entry.cardio ? getCardioEquivalentKm(entry) : 0;
    let todayKmEq = 0;
    let todayMusc = 0;
    for (const w of workoutEntries) {
      const ts = w.loggedAt ? new Date(w.loggedAt) : null;
      if (ts && !Number.isNaN(ts.getTime()) && getDayKey(ts) === todayKey) {
        if (w.cardio) todayKmEq += getCardioEquivalentKm(w);
        if (w.musculacao) todayMusc += 1;
      }
    }
    if (entry.cardio && todayKmEq + entryKmEq > MAX_DAILY_CARDIO_KM_EQ) {
      showToast(`⚠️ Limite diário de ${MAX_DAILY_CARDIO_KM_EQ} km equivalentes de cardio excedido!`);
      return false;
    }
    if (entry.musculacao && todayMusc + 1 > MAX_DAILY_MUSC_WORKOUTS) {
      showToast(`⚠️ Limite diário de ${MAX_DAILY_MUSC_WORKOUTS} treino de Musculação por dia atingido!`);
      return false;
    }

    if (userId) {
      const ok = await withActionLock(async () => {
        const res = await callGameRpc<{
          deltaXp: number;
          deltaGold: number;
          staminaLost: number;
          bossDamage: number;
          isCritical: boolean;
          leveledUp: boolean;
          nextLevel: number;
          becameExhausted: boolean;
          dropLabel?: string | null;
          bondXpGained?: number;
          petLeveledUp?: boolean;
          petNewLevel?: number;
          petPassiveLabel?: string | null;
          bossDefeated: boolean;
          bossName?: string;
          nextBossName?: string;
        }>('log_workout_entry', {
          p_cardio: entry.cardio,
          p_musculacao: entry.musculacao,
          p_cardio_type: entry.cardioType ?? 'running',
          p_km: entry.km ?? null,
          p_duration_minutes: entry.durationMinutes ?? null,
          p_muscle_group: entry.muscleGroup ?? null,
          p_notes: entry.notes ?? null,
        });
        if (!res.ok || !res.profile) {
          showToast(formatRpcErrorMessage(res.error));
          return false;
        }
        applyServerProfile(res.profile);
        if (res.party) applyServerParty(res.party);
        const r = res.result;
        if (r) {
          const dropText = r.dropLabel ? ` · 🎁 Drop: ${r.dropLabel}!` : '';
          const bondText = r.bondXpGained
            ? r.petLeveledUp
              ? ` · 🐾 Vínculo Nv.${r.petNewLevel}! (+${r.bondXpGained} XP)`
              : ` · 🐾 +${r.bondXpGained} Vínculo`
            : '';
          const passiveText = r.petPassiveLabel ? ` · ✨ ${r.petPassiveLabel}` : '';
          if (r.bossDefeated) {
            const lvlTag = r.leveledUp ? ` · 🎉 Nível ${r.nextLevel}!` : '';
            showToast(
              `🏆 ${r.bossName} derrotado! Espólio + Fragmentos + Vínculo + STA/MP aplicados! Próximo: ${r.nextBossName}${lvlTag}${dropText}${bondText}${passiveText}`
            );
          } else if (r.leveledUp) {
            const lvlMp = getClassFamily(res.profile.hero_class as CombatHeroClass) === 'wizard' ? 18 : 14;
            showToast(`🎉 Nível ${r.nextLevel}! +40% STA e +${lvlMp} MP restaurados!${dropText}${bondText}${passiveText}`);
          } else if (r.becameExhausted) {
            showToast(`⚠️ Estamina zerou (Exausto: -30% GP/Dano, XP normal)!${dropText}${bondText}${passiveText}`);
          } else {
            const critTag = r.isCritical ? '💥 CRÍTICO! ' : '';
            showToast(
              `${critTag}+${r.deltaXp} XP  +${r.deltaGold} GP  -${r.staminaLost} STA  -${r.bossDamage} Boss${dropText}${bondText}${passiveText}`
            );
          }
        }
        return true;
      });
      return Boolean(ok);
    }

    const nowLabel = formatShortDateTime(now);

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
      deckBonuses,
      todayKmEq
    );
    processDropAndToast(res, `Treino: ${label}`);
    setStable((prev) => grantLocalBondXp(prev, Math.max(2, Math.round((entry.musculacao ? 8 : 0) + kmEq * 2)), todayKey).nextStable);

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
    return true;
  };

  const handleCastSkill = async (skill: ClassSkill) => {
    if (userId) {
      await withActionLock(async () => {
        const res = await callGameRpc<{
          skillName: string;
          bossDamage: number;
          assistPoints: number;
          healedHp: number;
          gainedGold: number;
          staminaLost: number;
          dodged: boolean;
          groupHealAmount: number;
          groupManaAmount: number;
          groupBuffStat?: string | null;
          groupBuffAmount?: number;
          appliedBossVulnerable?: boolean;
          appliedBossWeakened?: boolean;
          dropLabel?: string | null;
          bossDefeated: boolean;
          bossName?: string;
          nextBossName?: string;
          leveledUp?: boolean;
          nextLevel?: number;
        }>('cast_class_skill', { p_skill_id: skill.id });
        if (!res.ok || !res.profile) {
          showToast(formatRpcErrorMessage(res.error));
          return;
        }
        applyServerProfile(res.profile);
        if (res.party) applyServerParty(res.party);
        const r = res.result;
        if (!r) return;
        const dropText = r.dropLabel ? ` · 🎁 Drop: ${r.dropLabel}!` : '';
        const assistTag =
          r.assistPoints > 0
            ? ` · 🤝 +${r.assistPoints} Assistência${r.gainedGold > 0 ? ` + ${r.gainedGold} GP` : ''}`
            : '';

        if (r.bossDefeated) {
          const lvlTag = r.leveledUp ? ` · 🎉 Nível ${r.nextLevel}!` : '';
          showToast(
            `🏆 ${r.bossName} derrotado com ${r.skillName}! Espólio + Fragmentos + Vínculo + STA/MP aplicados! Próximo: ${r.nextBossName}${lvlTag}`
          );
        } else if (r.bossDamage > 0) {
          const dodgeTag = r.dodged ? ' · 💨 Esquiva (0 STA)!' : ` · -${r.staminaLost} STA`;
          const vulnTag = r.appliedBossVulnerable ? ' · Boss Vulnerável (+20%)' : '';
          showToast(`⚔️ ${r.skillName}: -${r.bossDamage} Boss HP${dodgeTag}${vulnTag}${assistTag}!`);
        } else if (r.groupHealAmount > 0) {
          showToast(
            `💚 ${r.skillName}: +${r.groupHealAmount} STA curado para toda a Guilda KTZ${assistTag}!`
          );
        } else if (r.healedHp > 0) {
          showToast(`💚 ${r.skillName}: +${r.healedHp} STA recuperada${assistTag}!`);
        } else if (r.groupManaAmount > 0) {
          showToast(`💙 ${r.skillName}: +${r.groupManaAmount} MP restaurado para toda a KTZ${assistTag}!`);
        } else if (skill.kind === 'buff') {
          showToast(`🛡️ ${r.skillName} aplicado para toda a KTZ${assistTag}!`);
        } else if (r.gainedGold > 0) {
          showToast(`🪙 ${r.skillName}: +${r.gainedGold} GP!${dropText}`);
        } else if (skill.kind === 'stance') {
          showToast(`⚡ ${r.skillName} ativado!`);
        }
      });
      return;
    }

    const todayKey = getDayKey(new Date(getServerNowMs()));
    const currentCounts =
      metrics.dailySkillCasts?.dayKey === todayKey ? metrics.dailySkillCasts.counts : {};
    const usedToday = currentCounts[skill.id] ?? 0;
    if (skill.dailyLimit && usedToday >= skill.dailyLimit) {
      showToast(`⏳ ${skill.name}: limite diário atingido (${skill.dailyLimit}x/dia)!`);
      return;
    }

    const res = applyClassSkill(
      stats,
      skill,
      totalAttributes,
      activeBossAttack,
      bossMods,
      deckBonuses,
      {
        partyNeedsHeal: stats.hp < stats.max_hp,
        alliesNeedMana: stats.mp < stats.max_mp,
      }
    );
    if (!res.ok) {
      if (res.reason === 'full_stamina' || res.reason === 'party_full_stamina') {
        showToast('💚 Sua Estamina (ou da equipe) já está cheia!');
      } else if (res.reason === 'allies_full_mana') {
        showToast('💙 Sua Mana já está no máximo!');
      } else if (res.reason === 'boss_already_weakened') {
        showToast('🛡️ O Boss já está Enfraquecido neste combate!');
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
    const activeStage = party.bossStage;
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

  const handleChangeClass = async (nextClass: CombatHeroClass) => {
    if (stats.level < CLASS_UNLOCK_LEVEL) {
      showToast(`🔒 Alcance o Nível ${CLASS_UNLOCK_LEVEL} para escolher sua Classe!`);
      return;
    }
    if (stats.heroClass !== 'apprentice') {
      showToast('🔒 Classe travada! Use o Orbe do Renascimento para escolher outro caminho.');
      return;
    }
    if (userId) {
      await withActionLock(async () => {
        const res = await callGameRpc<{ classLabel: string }>('choose_hero_class', {
          p_class: nextClass,
        });
        if (!res.ok || !res.profile) {
          showToast(formatRpcErrorMessage(res.error));
          return;
        }
        applyServerProfile(res.profile);
        showToast(`🎭 Classe definitiva definida: ${res.result?.classLabel ?? CLASS_INFO[nextClass].label}!`);
      });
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

  const handleBuyItem = async (
    item: EquipmentItem,
    afterBuy: 'bag' | 'equip' | 'costume' = 'bag'
  ) => {
    if (isDropOnlyRarity(getItemRarity(item))) {
      showToast('🔒 Item exclusivo de Drop/Roleta não pode ser comprado na loja.');
      return;
    }
    if (stats.gold < item.price || inventory.includes(item.id)) return;
    if ((metrics.purchasedShopIds ?? []).includes(item.id)) {
      showToast('🛍️ Este item já foi adquirido na loja nesta conta.');
      return;
    }

    if (userId) {
      await withActionLock(async () => {
        const res = await callGameRpc<{
          itemName: string;
          price: number;
          afterBuy: string;
          removedOther?: boolean;
        }>('buy_shop_item', {
          p_item_id: item.id,
          p_after_buy: afterBuy,
        });
        if (!res.ok || !res.profile) {
          showToast(formatRpcErrorMessage(res.error));
          return;
        }
        applyServerProfile(res.profile);
        setSessionRecentItemIds((prev) => [item.id, ...prev.filter((id) => id !== item.id)]);
        const r = res.result;
        if (afterBuy === 'equip') {
          showToast(
            r?.removedOther
              ? `🛡️ ${item.name} equipado! (Item conflitante de 2 mãos removido)`
              : `🛡️ Comprou e equipou: ${item.name}!`
          );
        } else if (afterBuy === 'costume') {
          showToast(`🎭 Comprou e vestiu na Fantasia: ${item.name}!`);
        } else {
          showToast(`🛍️ Guardado na mochila: ${item.name}!`);
        }
      });
      return;
    }

    setStats((s) => ({ ...s, gold: s.gold - item.price }));
    setInventory((prev) => [...prev, item.id]);
    setSessionRecentItemIds((prev) => [item.id, ...prev.filter((id) => id !== item.id)]);
    setMetrics((m) => ({
      ...m,
      purchasedShopIds: Array.from(new Set([...(m.purchasedShopIds ?? []), item.id])),
    }));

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

  const handleBuyBatchItems = async (
    items: EquipmentItem[],
    afterBuy: 'bag' | 'equip' | 'costume' = 'bag'
  ) => {
    const purchasedSet = new Set(metrics.purchasedShopIds ?? []);
    const buyable = items.filter(
      (it) =>
        !isDropOnlyRarity(getItemRarity(it)) &&
        !inventory.includes(it.id) &&
        !purchasedSet.has(it.id)
    );
    if (buyable.length === 0) return;

    if (userId) {
      await withActionLock(async () => {
        const res = await callGameRpc<{ count: number; totalCost: number; afterBuy: string }>(
          'buy_shop_batch',
          {
            p_item_ids: buyable.map((it) => it.id),
            p_after_buy: afterBuy,
          }
        );
        if (!res.ok || !res.profile) {
          showToast(formatRpcErrorMessage(res.error));
          return;
        }
        const prevInvSet = new Set(inventory);
        applyServerProfile(res.profile);
        const nextInv = Array.isArray(res.profile.inventory)
          ? res.profile.inventory.map(String)
          : [];
        const addedIds = nextInv.filter((id) => !prevInvSet.has(id));
        if (addedIds.length > 0) {
          setSessionRecentItemIds((prev) => [
            ...addedIds.slice().reverse(),
            ...prev.filter((id) => !addedIds.includes(id)),
          ]);
        }
        const r = res.result;
        if (r) {
          showToast(`🛍️ ${r.count} itens comprados (-${r.totalCost} GP)!`);
        }
      });
      return;
    }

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
    setSessionRecentItemIds((prev) => [
      ...boughtIds.slice().reverse(),
      ...prev.filter((id) => !boughtIds.includes(id)),
    ]);
    setMetrics((m) => ({
      ...m,
      purchasedShopIds: Array.from(new Set([...(m.purchasedShopIds ?? []), ...boughtIds])),
    }));
    if (afterBuy === 'equip') {
      setEquipped((prev) => {
        let next = { ...prev };
        for (const it of bought) next = applyGearItem(next, it);
        return next;
      });
    } else if (afterBuy === 'costume') {
      setCostume((prev) => {
        let next = { ...prev };
        for (const it of bought) next = applyGearItem(next, it);
        return next;
      });
    }
    pushActionLog(
      `🛍️ ${heroName} comprou ${bought.length} itens em lote (-${totalCost} GP).`
    );
    showToast(`🛍️ ${bought.length} itens comprados (-${totalCost} GP)!`);
  };

  const handleToggleEquip = async (item: EquipmentItem) => {
    const equipping = equipped[item.slot] !== item.id;
    const removed2hWarning =
      equipping && item.slot === 'weapon' && item.twoHanded && equipped.shield
        ? `${item.name} (2 mãos) equipado. Escudo removido.`
        : equipping && item.slot === 'shield' && getEquipmentById(equipped.weapon)?.twoHanded
          ? `${item.name} equipado. Arma de 2 mãos removida.`
          : null;

    if (userId) {
      await withActionLock(async () => {
        const res = await callGameRpc('manage_equipment', {
          p_action: 'toggle',
          p_item_id: item.id,
        });
        if (!res.ok || !res.profile) {
          showToast(formatRpcErrorMessage(res.error));
          return;
        }
        applyServerProfile(res.profile);
        if (removed2hWarning) showToast(removed2hWarning);
      });
      return;
    }
    if (removed2hWarning) showToast(removed2hWarning);
    setEquipped((prev) => {
      if (prev[item.slot] === item.id) {
        const next = { ...prev };
        delete next[item.slot];
        return next;
      }
      return applyGearItem(prev, item);
    });
  };

  const handleUnequipSlot = async (slot: EquipmentSlot) => {
    if (!equipped[slot]) return;
    if (userId) {
      await withActionLock(async () => {
        const res = await callGameRpc('manage_equipment', {
          p_action: 'unequip',
          p_slot: slot,
        });
        if (res.ok && res.profile) applyServerProfile(res.profile);
      });
      return;
    }
    setEquipped((prev) => {
      const next = { ...prev };
      delete next[slot];
      return next;
    });
  };

  const handleClearAllEquipped = async () => {
    if (userId) {
      await withActionLock(async () => {
        const res = await callGameRpc('manage_equipment', { p_action: 'clear' });
        if (res.ok && res.profile) {
          applyServerProfile(res.profile);
          showToast('🧹 Equipamento de Batalha limpo.');
        }
      });
      return;
    }
    setEquipped({});
    showToast('🧹 Equipamento de Batalha limpo.');
  };

  const handleAutoEquipBest = async () => {
    if (userId) {
      await withActionLock(async () => {
        const res = await callGameRpc<{ attrs: Attributes }>('manage_equipment', {
          p_action: 'auto_best',
        });
        if (!res.ok || !res.profile) {
          showToast(formatRpcErrorMessage(res.error));
          return;
        }
        applyServerProfile(res.profile);
        const t = res.result?.attrs;
        if (t) {
          showToast(
            `⚡ Melhores itens equipados! (STR ${t.str} · INT ${t.int} · CON ${t.con} · PER ${t.per})`
          );
        }
      });
      return;
    }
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

  const handleHatchEgg = async (count = 1): Promise<Array<{ petId: string; petName: string; rarity: string }> | null> => {
    if (stable.eggs <= 0 || stable.potions <= 0) return null;
    if (userId) {
      let hatchedOut: Array<{ petId: string; petName: string; rarity: string }> | null = null;
      await withActionLock(async () => {
        const res = await callGameRpc<{
          allOwned?: boolean;
          petId?: string;
          petName?: string;
          hatched?: Array<{ petId: string; petName: string; rarity: string }>;
        }>('hatch_egg_v2', { p_count: count });
        if (!res.ok || !res.profile) {
          showToast(formatRpcErrorMessage(res.error));
          return;
        }
        applyServerProfile(res.profile);
        if (res.result?.allOwned && (!res.result.hatched || res.result.hatched.length === 0)) {
          showToast('Você já desbloqueou todos os 1.248 mascotes!');
        } else if (res.result?.hatched && res.result.hatched.length > 0) {
          hatchedOut = res.result.hatched;
          if (res.result.hatched.length === 1) {
            showToast(`🐣 Nasceu um novo mascote: ${res.result.hatched[0].petName}!`);
          } else {
            showToast(`🐣 Nasceram ${res.result.hatched.length} novos mascotes na Incubadora!`);
          }
        }
      });
      return hatchedOut;
    }
    const { nextStable, hatched, allOwned } = hatchPetsLocal(stable, count);
    if (allOwned && hatched.length === 0) {
      showToast('Você já desbloqueou todos os 1.248 mascotes!');
      return null;
    }
    setStable(nextStable);
    if (hatched.length === 1) {
      pushActionLog(`🐣 ${heroName} chocou um novo mascote: ${hatched[0].name}!`);
      showToast(`🐣 Nasceu um novo mascote: ${hatched[0].name}!`);
    } else if (hatched.length > 1) {
      pushActionLog(`🐣 ${heroName} chocou ${hatched.length} mascotes na Incubadora!`);
      showToast(`🐣 Nasceram ${hatched.length} novos mascotes na Incubadora!`);
    }
    return hatched.map((p: PetCatalogEntry) => ({ petId: p.id, petName: p.name, rarity: p.rarity }));
  };

  const handleTogglePet = async (petId: string) => {
    if (userId) {
      await withActionLock(async () => {
        const res = await callGameRpc('toggle_pet', { p_pet_id: petId });
        if (!res.ok) {
          showToast(formatRpcErrorMessage(res.error));
          return;
        }
        if (res.profile) applyServerProfile(res.profile);
      });
      return;
    }
    setStable((prev) => ({
      ...prev,
      equippedPet: prev.equippedPet === petId ? undefined : petId,
    }));
  };

  const handleToggleCosmeticPet = async (petId?: string, use?: boolean) => {
    if (userId) {
      await withActionLock(async () => {
        const res = await callGameRpc('toggle_cosmetic_pet', {
          p_pet_id: petId ?? null,
          p_use: use ?? null,
        });
        if (!res.ok) {
          showToast(formatRpcErrorMessage(res.error));
          return;
        }
        if (res.profile) applyServerProfile(res.profile);
      });
      return;
    }
    setStable((prev) => {
      if (petId) {
        return { ...prev, cosmeticPet: petId, useCosmeticPet: use ?? true };
      }
      if (typeof use === 'boolean') {
        return { ...prev, useCosmeticPet: use };
      }
      return { ...prev, useCosmeticPet: !prev.useCosmeticPet };
    });
  };

  const handleToggleFavoritePet = async (petId: string) => {
    if (userId) {
      await withActionLock(async () => {
        const res = await callGameRpc('toggle_favorite_pet', { p_pet_id: petId });
        if (res.ok && res.profile) applyServerProfile(res.profile);
      });
      return;
    }
    setStable((prev) => {
      const nextFavs = { ...(prev.favorites ?? {}) };
      if (nextFavs[petId]) delete nextFavs[petId];
      else nextFavs[petId] = true;
      return { ...prev, favorites: nextFavs };
    });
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

  const handleAllocateStat = async (statKey: keyof Attributes, amount = 1) => {
    const safeAmt = Math.min(unallocatedPoints, Math.max(1, Math.floor(amount)));
    if (safeAmt <= 0) return;
    if (userId) {
      await withActionLock(async () => {
        const res = await callGameRpc('allocate_stat', { p_stat: statKey, p_amount: safeAmt });
        if (!res.ok || !res.profile) {
          showToast(formatRpcErrorMessage(res.error));
          return;
        }
        applyServerProfile(res.profile);
        showToast(`+${safeAmt} ponto(s) alocado(s) em ${statKey.toUpperCase()}!`);
      });
      return;
    }
    setStats((s) => {
      const curr = s.allocatedStats ?? ZERO_ATTRS;
      return {
        ...s,
        allocatedStats: { ...curr, [statKey]: curr[statKey] + safeAmt },
      };
    });
    showToast(`+${safeAmt} ponto(s) alocado(s) em ${statKey.toUpperCase()}!`);
  };

  const handleRebirth = async () => {
    if (stats.level < REBIRTH_MIN_LEVEL) {
      showToast(`⚠️ O Renascimento exige Nível ${REBIRTH_MIN_LEVEL} ou superior.`);
      return;
    }
    if (userId) {
      await withActionLock(async () => {
        const res = await callGameRpc<{ goldBonus: number }>('rebirth_hero');
        if (!res.ok || !res.profile) {
          showToast(formatRpcErrorMessage(res.error));
          return;
        }
        applyServerProfile(res.profile);
        const gb = res.result?.goldBonus ?? 0;
        showToast(
          gb > 0
            ? `🌟 Renascimento concluído (+${gb} GP bônus inédito)! Você voltou a ser Aprendiz.`
            : '🌟 Renascimento concluído! Você voltou ao Nível 1 como Aprendiz.'
        );
      });
      return;
    }
    const isFirstRebirth = (stats.rebirths ?? 0) === 0;
    const goldBonus = isFirstRebirth ? 50 : 0;
    setStats((s) => ({
      ...s,
      level: 1,
      hp: 50,
      max_hp: 50,
      mp: 30,
      max_mp: 51,
      xp: 0,
      xp_to_next: 350,
      gold: s.gold + goldBonus,
      heroClass: 'apprentice',
      buffs: { ...ZERO_ATTRS },
      allocatedStats: { ...ZERO_ATTRS },
      guardCharges: 0,
      critGuarantee: false,
      shadowCharges: 0,
      statusEffects: [],
      rebirths: (s.rebirths ?? 0) + 1,
    }));
    setMetrics((m) => ({
      ...m,
      peakLevel: Math.max(m.peakLevel ?? 1, stats.level),
      totalGoldEarned: m.totalGoldEarned + goldBonus,
    }));
    pushActionLog(
      goldBonus > 0
        ? `🌟 ${heroName} renasceu no Nível 1 como Aprendiz (+${goldBonus} GP)!`
        : `🌟 ${heroName} renasceu no Nível 1 como Aprendiz!`
    );
    showToast(
      goldBonus > 0
        ? `🌟 Renascimento concluído (+${goldBonus} GP)! Você voltou a ser Aprendiz.`
        : '🌟 Renascimento concluído! Você voltou a ser Aprendiz.'
    );
  };

  const handleStartClassTrial = async (targetClassId: PlayableHeroClass) => {
    if (!userId) {
      showToast('⚠️ A Provação da Classe Tier 2 requer login no clã.');
      return;
    }
    await withActionLock(async () => {
      const res = await callGameRpc('start_class_trial', { p_class_id: targetClassId });
      if (!res.ok || !res.profile) {
        showToast(formatRpcErrorMessage(res.error));
        return;
      }
      applyServerProfile(res.profile);
      showToast('🔥 Provação da Classe iniciada! Cumpra os objetivos no seu dia a dia.');
    });
  };

  const handleCancelClassTrial = async () => {
    if (!userId) return;
    await withActionLock(async () => {
      const res = await callGameRpc('cancel_class_trial');
      if (!res.ok || !res.profile) {
        showToast(formatRpcErrorMessage(res.error));
        return;
      }
      applyServerProfile(res.profile);
      showToast('Provação cancelada. Você pode escolher outro ramo de evolução.');
    });
  };

  const handleCompleteClassTrial = async () => {
    if (!userId) return;
    await withActionLock(async () => {
      const res = await callGameRpc<{ evolvedTo?: string }>('complete_class_trial');
      if (!res.ok || !res.profile) {
        showToast(formatRpcErrorMessage(res.error));
        return;
      }
      applyServerProfile(res.profile);
      if (res.party) applyServerParty(res.party);
      setEvolutionOpen(false);
      showToast('🌟 Evolução Tier 2 selada! Novas habilidades e passiva desbloqueadas.');
    });
  };

  const handleUseRedestinyScroll = async () => {
    if (!userId) return;
    await withActionLock(async () => {
      const res = await callGameRpc('use_redestiny_scroll');
      if (!res.ok || !res.profile) {
        showToast(formatRpcErrorMessage(res.error));
        return;
      }
      applyServerProfile(res.profile);
      setPlayerGrant((g) => (g ? { ...g, redestiny_scroll_available: false } : g));
      setStatsOpen(false);
      showToast('📜 Pergaminho de Redestino usado! Reatribua seus pontos e escolha sua nova classe.');
    });
  };

  const handleResetLocal = () => {
    if (userId) {
      showToast('🔒 Zerar progresso local fica bloqueado com conta conectada.');
      return;
    }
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
    setMessages(DEFAULT_MESSAGES);
    showToast('🔄 Progresso local zerado para o Nível 1!');
  };

  const handleLogoutReset = () => {
    localStorage.removeItem(STORAGE_KEY);
    lastSyncedCosmeticsRef.current = '';
    setUserId(null);
    setUserEmail(null);
    setOnlineLoaded(false);
    setRemoteParty(null);
    setRemoteMembers([]);
    setPlayerGrant(null);
    setInspectedMember(null);
    setHeroName('Herói');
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
    setMessages(DEFAULT_MESSAGES);
    showToast('👋 Sessão encerrada e cache local limpo.');
  };

  const handleBuyPotion = async () => {
    if (stats.gold < 15 || stats.hp >= stats.max_hp) return;
    if (userId) {
      await withActionLock(async () => {
        const res = await callGameRpc('buy_consumable', { p_kind: 'potion', p_count: 1 });
        if (!res.ok || !res.profile) {
          showToast(formatRpcErrorMessage(res.error));
          return;
        }
        applyServerProfile(res.profile);
        showToast('🧪 Tônico de Estamina usado (+30 STA)!');
      });
      return;
    }
    setStats((s) => ({
      ...s,
      gold: s.gold - 15,
      hp: Math.min(s.max_hp, s.hp + 30),
    }));
    pushActionLog(`🧪 ${heroName} usou um Tônico de Estamina (+30 STA, -15 GP).`);
    showToast('🧪 Tônico de Estamina usado (+30 STA)!');
  };

  const handleBuyHatchPotion = async (count = 1) => {
    if (!Number.isInteger(count) || count <= 0 || count > 10) return;
    const cost = 25 * count;
    if (stats.gold < cost) return;
    if (userId) {
      await withActionLock(async () => {
        const res = await callGameRpc('buy_consumable', {
          p_kind: 'hatch_potion',
          p_count: count,
        });
        if (!res.ok || !res.profile) {
          showToast(formatRpcErrorMessage(res.error));
          return;
        }
        applyServerProfile(res.profile);
        showToast(`🧪 Comprou +${count} Poção de Chocar!`);
      });
      return;
    }
    setStats((s) => ({ ...s, gold: s.gold - cost }));
    setStable((prev) => ({
      ...prev,
      potions: prev.potions + count,
    }));
    pushActionLog(`🧪 ${heroName} comprou ${count}x Poção de Chocar (-${cost} GP).`);
    showToast(`🧪 Comprou +${count} Poção de Chocar!`);
  };

  const handleSellEgg = async () => {
    if (stable.eggs <= 0) return;
    if (userId) {
      await withActionLock(async () => {
        const res = await callGameRpc('sell_stable_item', { p_kind: 'egg' });
        if (res.ok && res.profile) {
          applyServerProfile(res.profile);
          showToast('🪙 Ovo vendido por +5 GP!');
        }
      });
      return;
    }
    setStable((prev) => ({
      ...prev,
      eggs: prev.eggs - 1,
    }));
    setStats((s) => ({ ...s, gold: s.gold + 5 }));
    setMetrics((m) => ({ ...m, totalGoldEarned: m.totalGoldEarned + 5 }));
    showToast('🪙 Ovo vendido por +5 GP!');
  };

  const handleSellPotion = async () => {
    if (stable.potions <= 0) return;
    if (userId) {
      await withActionLock(async () => {
        const res = await callGameRpc('sell_stable_item', { p_kind: 'potion' });
        if (res.ok && res.profile) {
          applyServerProfile(res.profile);
          showToast('🪙 Poção de Chocar vendida por +5 GP!');
        }
      });
      return;
    }
    setStable((prev) => ({
      ...prev,
      potions: prev.potions - 1,
    }));
    setStats((s) => ({ ...s, gold: s.gold + 5 }));
    setMetrics((m) => ({ ...m, totalGoldEarned: m.totalGoldEarned + 5 }));
    showToast('🪙 Poção de Chocar vendida por +5 GP!');
  };

  const syncServerClock = async () => {
    const serverMs = await fetchServerNowMs();
    if (serverMs) {
      serverAnchorRef.current = { serverMs, perfMs: performance.now() };
      setNowTs(serverMs);
    }
    return serverMs;
  };

  const claimBossDefeatsOnline = async (showAlert = true) => {
    if (claimingDefeatsRef.current || !userIdRef.current) return;
    claimingDefeatsRef.current = true;
    try {
      const res = await claimBossDefeatRewardsRpc();
      if (!res.ok) return;
      if (res.profile) applyServerProfile(res.profile);
      if (res.party) applyServerParty(res.party);
      if (res.claimedCount > 0 && showAlert) {
        const dropText =
          res.gearLabels && res.gearLabels.length > 0 ? ` · 🎁 ${res.gearLabels.join(', ')}` : '';
        if ((res.totalGold ?? 0) > 0) {
          const fragText = (res.totalFragments ?? 0) > 0 ? `, +${res.totalFragments} Frag.` : '';
          const bondText = (res.totalBondXp ?? 0) > 0 ? `, +${res.totalBondXp} Vínculo` : '';
          showToast(
            `🏆 A KTZ derrotou ${res.bossName}! +${res.totalGold} GP, +${res.totalXp} XP, +${res.totalEggs ?? 0} Ovo/Poção${fragText}${bondText}${dropText} e STA/MP restaurados!`
          );
        } else {
          showToast(
            `🏆 A KTZ derrotou ${res.bossName}! Sem hábito real neste Boss: +0 XP / +0 GP / +0 MP (registre Estudo ou Treino no próximo para receber loot).`
          );
        }
      }
    } finally {
      claimingDefeatsRef.current = false;
    }
  };

  const loadOnlineBundle = async (uid: string) => {
    setOnlineLoaded(false);
    await syncServerClock();
    let bundle = await fetchUserBundle(uid);

    if (!bundle || !bundle.party) {
      await ensureKtzMembershipRpc();
      bundle = await fetchUserBundle(uid);
      if (!bundle) return;
    }

    setPlayerGrant(bundle.grant ?? null);
    applyServerProfile(bundle.profile);
    if (bundle.party) {
      applyServerParty(bundle.party);
    }
    setRemoteMembers(bundle.members);
    setMessages(
      bundle.messages.length > 0
        ? bundle.messages.map((m) => ({
            id: m.id,
            author: m.username,
            kind: m.kind,
            text: m.content,
            time: formatShortDateTime(m.created_at),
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

    const pMetrics: HeroMetrics = { ...DEFAULT_METRICS, ...(bundle.profile.metrics ?? {}) };
    const nowD = new Date(getServerNowMs());
    const srvQuests = pMetrics.quests;
    const expectedQuests = syncQuestsPeriod(
      srvQuests,
      nowD,
      Array.isArray(bundle.profile.study_entries) ? bundle.profile.study_entries : [],
      Array.isArray(bundle.profile.workout_entries) ? bundle.profile.workout_entries : [],
      Boolean(bundle.grant?.nov2026_workout_grant)
    );
    if (
      !srvQuests ||
      srvQuests.dailyKey !== expectedQuests.dailyKey ||
      srvQuests.weeklyKey !== expectedQuests.weeklyKey ||
      srvQuests.monthlyKey !== expectedQuests.monthlyKey
    ) {
      const qRes = await callGameRpc('sync_quests_period');
      if (qRes.ok && qRes.profile) {
        applyServerProfile(qRes.profile);
      }
    }

    setOnlineLoaded(true);
    await claimBossDefeatsOnline(true);
  };

  const refreshSupabaseSession = async () => {
    if (!isSupabaseConfigured()) {
      setUserId(null);
      setUserEmail(null);
      setOnlineLoaded(false);
      setRemoteParty(null);
      setRemoteMembers([]);
      setPlayerGrant(null);
      return;
    }
    const supabase = createClient();
    const { data } = await supabase.auth.getUser();
    const uid = data.user?.id ?? null;
    setUserId(uid);
    userIdRef.current = uid;
    setUserEmail(data.user?.email ?? null);
    if (uid) {
      await loadOnlineBundle(uid);
    } else {
      setOnlineLoaded(false);
      setRemoteParty(null);
      setRemoteMembers([]);
      setPlayerGrant(null);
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
        setUserId(uid);
        userIdRef.current = uid;
        setUserEmail(data.user?.email ?? null);
        if (uid) {
          void loadOnlineBundle(uid);
        } else if (localStorage.getItem(WELCOME_SEEN_KEY)) {
          setAuthOpen(true);
        }
      });
    return () => {
      cancelled = true;
    };
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, []);

  // Sincroniza APENAS cosméticos (appearance, costume, use_costume) diretamente no Supabase
  useEffect(() => {
    if (!hydrated || !userId || !onlineLoaded || !isSupabaseConfigured()) return;
    const serialized = JSON.stringify({ appearance, costume, useCostume });
    if (serialized === lastSyncedCosmeticsRef.current) return;

    const t = setTimeout(async () => {
      const res = await syncCosmeticsToSupabase(userId, {
        appearance,
        costume,
        use_costume: useCostume,
      });
      if (res.ok) {
        lastSyncedCosmeticsRef.current = serialized;
      } else {
        showToast(
          res.outdated
            ? '⚠️ Nova versão disponível! Recarregue a página para salvar seu visual.'
            : '⚠️ Falha temporária ao salvar aparência no servidor.'
        );
      }
    }, 450);
    return () => clearTimeout(t);
  }, [hydrated, userId, onlineLoaded, appearance, costume, useCostume]);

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
          applyServerParty(payload.new as RemoteParty);
        }
      )
      .on(
        'postgres_changes',
        { event: 'INSERT', schema: 'public', table: 'party_boss_defeats', filter: `party_id=eq.${pid}` },
        () => {
          void claimBossDefeatsOnline(true);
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
              if (!data) return;
              const rows = data as RemoteProfile[];
              setRemoteMembers(rows);
              const mine = rows.find((r) => r.id === userIdRef.current);
              if (mine) {
                applyServerProfile(mine, true);
              }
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
          if (m.kind === 'system' && m.user_id && m.user_id !== userIdRef.current) {
            const parsed = parsePartySkillMessage(m.content);
            if (parsed) {
              showToast(m.content);
            }
          }
          setMessages((prev) => {
            if (prev.some((x) => x.id === m.id)) return prev;
            return [
              {
                id: m.id,
                author: m.username,
                kind: m.kind,
                text: m.content,
                time: formatShortDateTime(m.created_at),
              },
              ...prev.slice(0, 99),
            ];
          });
        }
      )
      .subscribe();

    const refreshPartyFromServer = async () => {
      await syncServerClock();
      const fresh = await fetchLatestPartyBoss(pid);
      if (fresh) {
        applyServerParty(fresh);
        if (fresh.boss_instance_id !== metricsRef.current.currentBossInstanceId) {
          void claimBossDefeatsOnline(true);
        }
      }
      const { data } = await supabase.from('profiles').select('*').eq('party_id', pid);
      if (data) {
        const rows = data as RemoteProfile[];
        setRemoteMembers(rows);
        const mine = rows.find((r) => r.id === userIdRef.current);
        if (mine) {
          applyServerProfile(mine, true);
        }
      }

      const freshMsgs = await fetchLatestPartyMessages(pid, 80);
      if (freshMsgs.length > 0) {
        setMessages(
          freshMsgs.map((fm) => ({
            id: fm.id,
            author: fm.username,
            kind: fm.kind,
            text: fm.content,
            time: formatShortDateTime(fm.created_at),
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
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [remoteParty?.id, userId]);

  const handleSelectBossMission = async (bossIndex: number, cycle: number) => {
    const targetStage = cycle * BOSS_CATALOG.length + bossIndex + 1;
    const chosen = getBossAtIndexAndCycle(bossIndex, cycle);

    if (userId) {
      if (remoteParty?.leader_id && remoteParty.leader_id !== userId) {
        showToast('🔒 Apenas o líder da guilda pode trocar ou reiniciar o Boss.');
        return;
      }
      await withActionLock(async () => {
        const res = await callGameRpc<{ bossStage: number; bossName: string; bossMaxHp: number }>(
          'select_party_boss',
          {
            p_boss_index: bossIndex,
            p_cycle: cycle,
          }
        );
        if (!res.ok) {
          showToast(formatRpcErrorMessage(res.error));
          return;
        }
        if (res.profile) applyServerProfile(res.profile);
        if (res.party) applyServerParty(res.party);
        const r = res.result;
        if (r) {
          showToast(`🧭 Boss alterado para #${r.bossStage} ${r.bossName} (${r.bossMaxHp} HP)!`);
        }
      });
      return;
    }

    setBossMods({});
    setStats((s) => ({ ...s, buffs: { ...ZERO_ATTRS } }));
    setMetrics((m) => {
      const nextHist = { ...(m.bossStageHistory ?? {}) };
      delete nextHist[String(targetStage)];
      return {
        ...m,
        currentBossStage: targetStage,
        currentBossDamage: 0,
        currentBossAssist: 0,
        bossStageHistory: nextHist,
        lastClaimedBossStage: Math.max(m.lastClaimedBossStage ?? 0, targetStage - 1),
      };
    });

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

    pushActionLog(
      `🧭 ${heroName} alterou o Boss da Guilda para #${targetStage} ${chosen.name} (${chosen.maxHp} HP)!`
    );
    showToast(`🧭 Boss alterado para #${targetStage} ${chosen.name} (${chosen.maxHp} HP)!`);
  };

  const handleBuyArmoire = async (count = 1) => {
    if (!Number.isInteger(count) || count <= 0 || count > 50) return;
    const cost = 40 * count;
    if (stats.gold < cost) return;

    if (userId) {
      await withActionLock(async () => {
        const prevInvSet = new Set(inventory);
        const prevEggs = stable.eggs;
        const prevPotions = stable.potions;
        const res = await callGameRpc<{ count: number; summary: string }>('buy_consumable', {
          p_kind: 'armoire',
          p_count: count,
        });
        if (!res.ok || !res.profile) {
          showToast(formatRpcErrorMessage(res.error));
          return;
        }
        applyServerProfile(res.profile);
        const nextInv = Array.isArray(res.profile.inventory)
          ? res.profile.inventory.map(String)
          : [];
        const newIds = nextInv.filter((id) => !prevInvSet.has(id));
        const newItems = newIds
          .map((id) => getEquipmentById(id))
          .filter((it): it is EquipmentItem => Boolean(it));
        const nextStable = normalizeStableState(res.profile.stable);
        const eggsGained = Math.max(0, nextStable.eggs - prevEggs);
        const potionsGained = Math.max(0, nextStable.potions - prevPotions);

        if (newIds.length > 0) {
          setSessionRecentItemIds((prev) => [
            ...newIds.slice().reverse(),
            ...prev.filter((id) => !newIds.includes(id)),
          ]);
        }
        setArmoireModalData({
          kind: 'armoire',
          count,
          items: newItems,
          eggs: eggsGained,
          potions: potionsGained,
        });

        const r = res.result;
        if (r) {
          showToast(
            r.count === 1
              ? `🎁 Armoire Encantado: ${r.summary}!`
              : `🎁 ${r.count}x Armoire: ${r.summary}!`
          );
        }
      });
      return;
    }

    const simInventory = [...inventory];
    let totalEggs = 0;
    let totalPotions = 0;
    const newEquipNames: string[] = [];
    const newItems: EquipmentItem[] = [];
    let lastSingleLabel = '';

    for (let i = 0; i < count; i++) {
      const reward = rollArmoireReward(simInventory);
      lastSingleLabel = reward.label;
      if (reward.kind === 'equipment') {
        if (!simInventory.includes(reward.item.id)) {
          simInventory.push(reward.item.id);
          newItems.push(reward.item);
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
    if (newItems.length > 0) {
      const newIds = newItems.map((it) => it.id);
      setSessionRecentItemIds((prev) => [
        ...newIds.slice().reverse(),
        ...prev.filter((id) => !newIds.includes(id)),
      ]);
    }
    if (totalEggs > 0 || totalPotions > 0) {
      setStable((prev) => ({
        ...prev,
        eggs: prev.eggs + totalEggs,
        potions: prev.potions + totalPotions,
      }));
    }

    setArmoireModalData({
      count,
      items: newItems,
      eggs: totalEggs,
      potions: totalPotions,
    });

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
    if (userId) {
      showToast('🔒 Importação de backup bloqueada com conta conectada.');
      return;
    }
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

  const handleSendChat = async (text: string) => {
    if (remoteParty && userId) {
      const res = await sendRemoteChatMessage(remoteParty.id, userId, heroName, text);
      if (!res.ok) {
        showToast('⚠️ Falha ao enviar mensagem no chat.');
      }
      return;
    }
    setMessages((prev) => [
      {
        id: crypto.randomUUID(),
        author: heroName,
        kind: 'chat',
        text,
        time: formatShortDateTime(getServerNowMs()),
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

  const catchUpInfo = getCatchUpInfo(stats.level, guildReferenceLevel, metrics.peakLevel);
  const hasNovWorkoutGrant = Boolean(userId && playerGrant?.nov2026_workout_grant);

  useEffect(() => {
    let active = true;
    const initTimer = setTimeout(() => {
      if (active) setNowTs(getServerNowMs());
    }, 0);
    const refreshFromServerClock = async () => {
      await syncServerClock();
    };
    void refreshFromServerClock();
    const tickId = setInterval(() => {
      if (active) setNowTs(getServerNowMs());
    }, 15_000);
    const clockSyncId = setInterval(() => {
      void refreshFromServerClock();
    }, 60_000);
    const onFocusOrVis = () => {
      if (!document.hidden) void refreshFromServerClock();
    };
    window.addEventListener('focus', onFocusOrVis);
    document.addEventListener('visibilitychange', onFocusOrVis);
    return () => {
      active = false;
      clearTimeout(initTimer);
      clearInterval(tickId);
      clearInterval(clockSyncId);
      window.removeEventListener('focus', onFocusOrVis);
      document.removeEventListener('visibilitychange', onFocusOrVis);
    };
  }, []);

  const questsState = useMemo(
    () =>
      nowTs !== null
        ? syncQuestsPeriod(metrics.quests, new Date(nowTs), studyEntries, workoutEntries, hasNovWorkoutGrant)
        : null,
    [metrics.quests, nowTs, studyEntries, workoutEntries, hasNovWorkoutGrant]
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
      if (userId && onlineLoaded) {
        void callGameRpc('sync_quests_period').then((res) => {
          if (res.ok && res.profile) {
            applyServerProfile(res.profile);
          }
        });
        return;
      }
      const tId = setTimeout(() => {
        setMetrics((prev) => ({ ...prev, quests: questsState }));
      }, 0);
      return () => clearTimeout(tId);
    }
  }, [metrics.quests, questsState, userId, onlineLoaded]);

  const periodTotals = useMemo(
    () =>
      nowTs !== null
        ? computePeriodTotals(studyEntries, workoutEntries, new Date(nowTs), hasNovWorkoutGrant)
        : {
            daily: { studyMinutes: 0, questionsDone: 0, runKm: 0, workoutsCount: 0 },
            weekly: { studyMinutes: 0, questionsDone: 0, runKm: 0, workoutsCount: 0 },
            monthly: { studyMinutes: 0, questionsDone: 0, runKm: 0, workoutsCount: 0 },
          },
    [studyEntries, workoutEntries, nowTs, hasNovWorkoutGrant]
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

  const pendingMonthlyChests: PendingMonthlyChest[] = useMemo(
    () => (questsState ? normalizePendingMonthlyChests(questsState) : []),
    [questsState]
  );

  const readyQuestsCount =
    [...dailyQuests, ...weeklyQuests, ...monthlyQuests].filter((q) => q.completed && !q.claimed)
      .length +
    (canClaimMonthlyBonus ? 1 : 0) +
    pendingMonthlyChests.length;

  const activeCompensation: CompensationPackage | null = useMemo(() => {
    if (!hydrated || !userId || !playerGrant?.pending_compensation) return null;
    if (metrics.claimedCompensations?.includes('boss_exploit_comp_1_0_6_1')) return null;
    return {
      ...playerGrant.pending_compensation,
      username: heroName,
    };
  }, [hydrated, userId, playerGrant, heroName, metrics.claimedCompensations]);

  const handleClaimCompensation = async () => {
    if (!activeCompensation || !userId) return;
    await withActionLock(async () => {
      const res = await callGameRpc<{ xp: number; gold: number; gearLabel?: string | null }>(
        'claim_compensation'
      );
      if (!res.ok || !res.profile) {
        showToast(formatRpcErrorMessage(res.error));
        return;
      }
      setPlayerGrant((g) => (g ? { ...g, pending_compensation: null } : null));
      applyServerProfile(res.profile);
      const r = res.result;
      if (r) {
        const dropLabel = r.gearLabel ? ` · 🎁 ${r.gearLabel}` : '';
        showToast(`🎁 Compensação resgatada! +${r.xp} XP, +${r.gold} GP${dropLabel}`);
      }
    });
  };

  const canCheckInToday =
    nowTs !== null && canClaimDailyCheckIn(metrics.checkin, new Date(nowTs));
  const currentCheckInStreak = metrics.checkin?.streak ?? 0;

  const handleClaimCheckIn = async () => {
    const now = new Date(getServerNowMs());
    const todayKey = getDayKey(now);
    if (!canClaimDailyCheckIn(metrics.checkin, now)) return;

    if (userId) {
      await withActionLock(async () => {
        const res = await callGameRpc<{
          streak: number;
          gold: number;
          staRestore?: number;
          staminaRestored?: number;
          mpRestore?: number;
          mpRestored?: number;
          extraEggs: number;
          extraPotions: number;
          armoireLabel?: string;
        }>('claim_daily_checkin');
        if (!res.ok || !res.profile) {
          showToast(formatRpcErrorMessage(res.error));
          return;
        }
        applyServerProfile(res.profile);
        const r = res.result;
        if (r) {
          const staGain = r.staRestore ?? r.staminaRestored ?? 0;
          const mpGain = r.mpRestore ?? r.mpRestored ?? 0;
          const bonusParts: string[] = [];
          if (r.extraEggs > 0) bonusParts.push(`+${r.extraEggs} Ovo`);
          if (r.extraPotions > 0) bonusParts.push(`+${r.extraPotions} Poção`);
          if (r.armoireLabel) bonusParts.push(`🎁 ${r.armoireLabel}`);
          const bonusText = bonusParts.length > 0 ? ` · ${bonusParts.join(', ')}` : '';
          showToast(
            `📅 Check-in ${r.streak}d! +${r.gold} GP, +${staGain} STA, +${mpGain} MP${bonusText}`
          );
        }
      });
      return;
    }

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

  const handleClaimQuest = async (questId: string, cycle: QuestCycle) => {
    const def = getQuestById(questId);
    if (!def) return;

    const list =
      cycle === 'daily' ? dailyQuests : cycle === 'weekly' ? weeklyQuests : monthlyQuests;
    const item = list.find((q) => q.def.id === questId);
    if (!item || !item.completed || item.claimed) return;

    if (userId) {
      await withActionLock(async () => {
        const res = await callGameRpc<{
          xp: number;
          gold: number;
          eggs: number;
          potions: number;
          gearLabel?: string | null;
        }>('claim_quest_reward', {
          p_quest_id: questId,
          p_cycle: cycle,
        });
        if (!res.ok || !res.profile) {
          showToast(formatRpcErrorMessage(res.error));
          return;
        }
        applyServerProfile(res.profile);
        const r = res.result;
        if (r) {
          const extraParts: string[] = [];
          if (r.eggs > 0) extraParts.push(`+${r.eggs} Ovo`);
          if (r.potions > 0) extraParts.push(`+${r.potions} Poção`);
          if (r.gearLabel) extraParts.push(`🎁 ${r.gearLabel}`);
          const extraText = extraParts.length > 0 ? ` · ${extraParts.join(', ')}` : '';
          showToast(`🎯 Missão Concluída! +${r.xp} XP, +${r.gold} GP${extraText}`);
        }
      });
      return;
    }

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

    const nowD = new Date(getServerNowMs());
    setMetrics((prev) => {
      const synced = syncQuestsPeriod(prev.quests, nowD, studyEntries, workoutEntries, false);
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

  const openMonthlyChestLocal = (tier: MonthlyChestTier, pendingMonthKey: string | null) => {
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

    const nowD = new Date(getServerNowMs());
    setMetrics((prev) => {
      const synced = syncQuestsPeriod(prev.quests, nowD, studyEntries, workoutEntries, false);
      const nextQueue = pendingMonthKey
        ? normalizePendingMonthlyChests(synced).filter((c) => c.monthKey !== pendingMonthKey)
        : normalizePendingMonthlyChests(synced);
      return {
        ...prev,
        totalGoldEarned: prev.totalGoldEarned + spec.gold,
        quests: {
          ...synced,
          monthlyBonusClaimed: pendingMonthKey ? synced.monthlyBonusClaimed : true,
          pendingMonthlyChest: nextQueue[0] ?? null,
          pendingMonthlyChests: nextQueue,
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

  const handleClaimMonthlyBonus = async () => {
    if (!canClaimMonthlyBonus) return;
    if (userId) {
      await withActionLock(async () => {
        const res = await callGameRpc<{
          chestName: string;
          tier: number;
          xp: number;
          gold: number;
          eggs: number;
          potions: number;
          gearLabel?: string | null;
        }>('open_monthly_chest', { p_mode: 'current' });
        if (!res.ok || !res.profile) {
          showToast(formatRpcErrorMessage(res.error));
          return;
        }
        applyServerProfile(res.profile);
        const r = res.result;
        if (r) {
          const parts = [`+${r.xp} XP`, `+${r.gold} GP`];
          if (r.eggs > 0) parts.push(`+${r.eggs} Ovo`);
          if (r.potions > 0) parts.push(`+${r.potions} Poção`);
          if (r.gearLabel) parts.push(`🎁 ${r.gearLabel}`);
          showToast(`👑 ${r.chestName}! ${parts.join(', ')}`);
        }
      });
      return;
    }
    openMonthlyChestLocal(4, null);
  };

  const handleClaimPendingChest = async (monthKey: string) => {
    const chest = pendingMonthlyChests.find((c) => c.monthKey === monthKey);
    if (!chest) return;
    if (userId) {
      await withActionLock(async () => {
        const res = await callGameRpc<{
          chestName: string;
          tier: number;
          xp: number;
          gold: number;
          eggs: number;
          potions: number;
          gearLabel?: string | null;
        }>('open_monthly_chest', { p_mode: 'pending', p_month_key: monthKey });
        if (!res.ok || !res.profile) {
          showToast(formatRpcErrorMessage(res.error));
          return;
        }
        applyServerProfile(res.profile);
        const r = res.result;
        if (r) {
          const parts = [`+${r.xp} XP`, `+${r.gold} GP`];
          if (r.eggs > 0) parts.push(`+${r.eggs} Ovo`);
          if (r.potions > 0) parts.push(`+${r.potions} Poção`);
          if (r.gearLabel) parts.push(`🎁 ${r.gearLabel}`);
          showToast(`👑 ${r.chestName}! ${parts.join(', ')}`);
        }
      });
      return;
    }
    openMonthlyChestLocal(chest.tier, chest.monthKey);
  };

  const handleSpinRoulette = async (): Promise<RouletteSpinResult> => {
    const curState = metrics.roulette ?? DEFAULT_ROULETTE_STATE;
    if (userId) {
      const locked = await withActionLock(async (): Promise<RouletteSpinResult> => {
        const res = await callGameRpc<{
          ok: boolean;
          slotIndex: number;
          prizeId: RoulettePrizeId;
          hitPity: boolean;
          nextState: NonNullable<HeroMetrics['roulette']>;
          reward: {
            gold: number;
            fragments: number;
            eggs: number;
            potions: number;
            itemId?: string | null;
            fallbackFragments?: number;
          };
        }>('spin_roulette');
        if (!res.ok || !res.profile || !res.result) {
          showToast(formatRpcErrorMessage(res.error));
          return {
            ok: false,
            reason: res.error?.includes('LOCKED') ? 'locked' : 'no_tokens',
            slotIndex: curState.lastSlotIndex ?? 0,
            prize: getRoulettePrizeMeta('gold_small'),
            hitPity: false,
            reward: { gold: 0, fragments: 0, eggs: 0, potions: 0, fallbackFragments: 0 },
            nextState: curState,
          };
        }
        const srvRes = res.result;
        const srvProfile = res.profile;
        const grantedItem = srvRes.reward.itemId ? getEquipmentById(srvRes.reward.itemId) : undefined;
        setTimeout(() => {
          applyServerProfile(srvProfile);
          showToast(`🎡 Roleta: ${srvRes.nextState.lastPrizeLabel}!`);
        }, 4600);
        return {
          ok: true,
          slotIndex: srvRes.slotIndex,
          prize: getRoulettePrizeMeta(srvRes.prizeId),
          hitPity: srvRes.hitPity,
          reward: {
            gold: srvRes.reward.gold,
            fragments: srvRes.reward.fragments,
            eggs: srvRes.reward.eggs,
            potions: srvRes.reward.potions,
            item: grantedItem,
            fallbackFragments: srvRes.reward.fallbackFragments ?? 0,
          },
          nextState: srvRes.nextState,
        };
      });
      return (
        locked ?? {
          ok: false,
          reason: 'no_tokens',
          slotIndex: curState.lastSlotIndex ?? 0,
          prize: getRoulettePrizeMeta('gold_small'),
          hitPity: false,
          reward: { gold: 0, fragments: 0, eggs: 0, potions: 0, fallbackFragments: 0 },
          nextState: curState,
        }
      );
    }

    const res = spinRoulette(curState, inventory, new Date(getServerNowMs()));
    if (!res.ok) {
      showToast(
        res.reason === 'locked'
          ? '🔒 A Roleta abre apenas na data programada (horário do servidor)!'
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

  const handleUpgradeItem = async (item: EquipmentItem) => {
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

    if (userId) {
      await withActionLock(async () => {
        const res = await callGameRpc<{ itemName: string; nextLevel: number }>(
          'forge_upgrade_item',
          { p_item_id: item.id }
        );
        if (!res.ok || !res.profile) {
          showToast(formatRpcErrorMessage(res.error));
          return;
        }
        applyServerProfile(res.profile);
        showToast(`⚒️ ${item.name} aprimorado para +${res.result?.nextLevel ?? curLv + 1}!`);
      });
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

  const handleBuyCosmeticChest = async (count = 1) => {
    if (!Number.isInteger(count) || count <= 0 || count > 10) return;
    const cost = COSMETIC_CHEST_PRICE * count;
    if (stats.gold < cost) return;

    if (userId) {
      await withActionLock(async () => {
        const prevInvSet = new Set(inventory);
        const res = await callGameRpc<{ count: number; cost: number; summary: string }>(
          'buy_consumable',
          { p_kind: 'cosmetic_chest', p_count: count }
        );
        if (!res.ok || !res.profile) {
          showToast(formatRpcErrorMessage(res.error));
          return;
        }
        applyServerProfile(res.profile);
        const nextInv = Array.isArray(res.profile.inventory)
          ? res.profile.inventory.map(String)
          : [];
        const newIds = nextInv.filter((id) => !prevInvSet.has(id));
        const newItems = newIds
          .map((id) => getEquipmentById(id))
          .filter((it): it is EquipmentItem => Boolean(it));

        if (newIds.length > 0) {
          setSessionRecentItemIds((prev) => [
            ...newIds.slice().reverse(),
            ...prev.filter((id) => !newIds.includes(id)),
          ]);
        }
        setArmoireModalData({
          kind: 'cosmetic_chest',
          count: newItems.length || count,
          items: newItems,
          eggs: 0,
          potions: 0,
        });
        if (res.result) {
          showToast(`🎭 Baú Cosmético: ${res.result.summary}!`);
        }
      });
      return;
    }

    const ownedSet = new Set(inventory);
    const pool = EQUIPMENT_CATALOG.filter(
      (it) =>
        it.stats.str + it.stats.int + it.stats.con + it.stats.per === 0 &&
        !ownedSet.has(it.id)
    );
    if (pool.length === 0) {
      showToast('✨ Você já coletou todos os visuais cosméticos!');
      return;
    }
    const drawCount = Math.min(count, pool.length);
    const actualCost = drawCount * COSMETIC_CHEST_PRICE;
    if (stats.gold < actualCost) return;

    const chosen: EquipmentItem[] = [];
    const remaining = [...pool];
    for (let i = 0; i < drawCount; i++) {
      const idx = Math.floor(Math.random() * remaining.length);
      chosen.push(remaining.splice(idx, 1)[0]);
    }
    const newIds = chosen.map((c) => c.id);
    setStats((s) => ({ ...s, gold: s.gold - actualCost }));
    setInventory((prev) => [...prev, ...newIds]);
    setSessionRecentItemIds((prev) => [
      ...newIds.slice().reverse(),
      ...prev.filter((id) => !newIds.includes(id)),
    ]);
    setArmoireModalData({
      kind: 'cosmetic_chest',
      count: drawCount,
      items: chosen,
      eggs: 0,
      potions: 0,
    });
    showToast(
      drawCount === 1
        ? `🎭 Baú Cosmético: ${chosen[0].name}!`
        : `🎭 ${drawCount}x Baú Cosmético abertos!`
    );
  };

  const handleSalvageItems = async (itemIds: string[]) => {
    if (itemIds.length === 0) return;
    if (userId) {
      await withActionLock(async () => {
        const uniqueIds = Array.from(new Set(itemIds));
        const res = await callGameRpc<{ count: number; fragments: number }>(
          'forge_salvage_items',
          { p_item_ids: uniqueIds }
        );
        if (!res.ok || !res.profile) {
          showToast(formatRpcErrorMessage(res.error));
          return;
        }
        applyServerProfile(res.profile);
        const r = res.result;
        if (r) {
          showToast(`💎 +${r.fragments} Fragmentos obtidos (${r.count} item(ns))!`);
        }
      });
      return;
    }

    const idSet = new Set(itemIds);
    const curEnhancements = metrics.itemEnhancements ?? {};
    const totalFragPct = getTotalSalvageFragmentsBonusPct(
      stats.heroClass,
      deckBonuses.fragmentsPct
    );
    const fragMult = 1 + totalFragPct / 100;
    let totalFrags = 0;
    const salvagedIds: string[] = [];

    for (const id of inventory) {
      if (!idSet.has(id) || salvagedIds.includes(id)) continue;
      const item = getEquipmentById(id);
      if (!item || !canSalvageItem(item, equipped, costume)) continue;
      totalFrags += Math.round(getItemSalvageFragments(item, curEnhancements[id] ?? 0) * fragMult);
      salvagedIds.push(id);
    }

    if (salvagedIds.length === 0 || totalFrags <= 0) {
      showToast('⚠️ Nenhum item elegível para desfragmentar.');
      return;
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

  const handleSelectUniverse = async (universeId: string) => {
    if (userId) {
      await withActionLock(async () => {
        const res = await callGameRpc('switch_active_universe', { p_universe_id: universeId });
        if (!res.ok || !res.profile) {
          showToast(formatRpcErrorMessage(res.error));
          return;
        }
        applyServerProfile(res.profile);
        showToast('🌌 Expedição iniciada no novo universo!');
      });
      return;
    }
    const nowMs = getServerNowMs();
    setMetrics((m) => ({
      ...m,
      universes: switchActiveUniverse(m.universes ?? DEFAULT_UNIVERSES_STATE, universeId, nowMs),
    }));
    showToast('🌌 Expedição iniciada no novo universo!');
  };

  const handleCollectUniverseCards = async (universeId: string): Promise<CollectedCardDrop[]> => {
    if (userId) {
      const locked = await withActionLock(async () => {
        const res = await callGameRpc<{
          collected: { cardId: string; isNew: boolean; newCount: number }[];
        }>('collect_universe_cards', { p_universe_id: universeId });
        if (!res.ok || !res.profile) {
          showToast(formatRpcErrorMessage(res.error));
          return [] as CollectedCardDrop[];
        }
        applyServerProfile(res.profile);
        const rawDrops = res.result?.collected ?? [];
        const mapped: CollectedCardDrop[] = rawDrops
          .map((d) => {
            const card = getCardById(d.cardId);
            if (!card) return null;
            return { card, isNew: d.isNew, newCount: d.newCount };
          })
          .filter((d): d is CollectedCardDrop => Boolean(d));
        if (mapped.length > 0) {
          showToast(`🃏 +${mapped.length} carta(s) coletada(s)!`);
        }
        return mapped;
      });
      return locked ?? [];
    }

    const nowMs = getServerNowMs();
    const cur = metrics.universes ?? DEFAULT_UNIVERSES_STATE;
    const { nextState, collected } = collectUniverseCards(cur, nowMs, universeId);
    if (collected.length === 0) return [];

    setMetrics((m) => ({ ...m, universes: nextState }));
    const labels = collected.map((d) => `${d.card.name}${d.isNew ? ' (NOVA!)' : ` (x${d.newCount})`}`);
    pushActionLog(`🃏 ${heroName} coletou ${collected.length} carta(s) na Expedição: ${labels.join(', ')}!`);
    showToast(`🃏 +${collected.length} carta(s) coletada(s)!`);
    return collected;
  };

  const handleToggleDeckCard = async (cardId: string) => {
    if (userId) {
      await withActionLock(async () => {
        const res = await callGameRpc<{ action: 'equipped' | 'removed' | 'deck_full' | 'not_owned' }>(
          'toggle_deck_card',
          { p_card_id: cardId }
        );
        if (!res.ok || !res.profile) {
          showToast(formatRpcErrorMessage(res.error));
          return;
        }
        applyServerProfile(res.profile);
        const action = res.result?.action;
        if (action === 'deck_full') {
          showToast('🃏 Deck cheio (máx. 3 cartas)! Remova uma antes de equipar outra.');
        } else if (action === 'equipped') {
          showToast('🃏 Carta equipada no Deck Ativo!');
        } else if (action === 'removed') {
          showToast('🃏 Carta removida do Deck.');
        }
      });
      return;
    }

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
        petId={getDisplayedPetId(stable)}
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
          stats={stats}
          attributes={totalAttributes}
          bossAttack={activeBossAttack}
          deckBonuses={deckBonuses}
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
          effortCharges={
            nowTs !== null && metrics.effortChargesDayKey === getDayKey(new Date(nowTs))
              ? (metrics.effortCharges ?? 0)
              : 0
          }
          activeClassTrial={metrics.activeClassTrial}
          onOpenEvolution={() => setEvolutionOpen(true)}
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
                nowTs={nowTs}
                disabled={(Boolean(userId) && !onlineLoaded) || isActionPending}
                onAddStudy={handleAddStudy}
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
                nowTs={nowTs}
                disabled={(Boolean(userId) && !onlineLoaded) || isActionPending}
                onAddWorkout={handleAddWorkout}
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
          pendingMonthlyChests={pendingMonthlyChests}
          totalQuestsCompleted={questsState.totalQuestsCompleted}
          dailyKey={questsState.dailyKey}
          weeklyKey={questsState.weeklyKey}
          monthlyKey={questsState.monthlyKey}
          nowTs={nowTs}
          onClaimQuest={handleClaimQuest}
          onClaimMonthlyBonus={handleClaimMonthlyBonus}
          onClaimPendingChest={handleClaimPendingChest}
          onPeriodTick={() => {
            void syncServerClock();
            setNowTs(getServerNowMs());
          }}
        />
      )}

      {/* Aba Roleta de Produção */}
      {showRouletteSection && (
        <main className="max-w-7xl w-full mx-auto px-4 pt-4">
          <RoulettePanel
            roulette={metrics.roulette ?? DEFAULT_ROULETTE_STATE}
            nowTs={nowTs}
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
            petId={getDisplayedPetId(stable)}
            nowTs={nowTs}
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
        recentItemIds={sessionRecentItemIds}
        purchasedShopIds={metrics.purchasedShopIds ?? []}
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
        onBuyCosmeticChest={handleBuyCosmeticChest}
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
        onToggleCosmeticPet={handleToggleCosmeticPet}
        onToggleFavoritePet={handleToggleFavoritePet}
      />

      {/* Aba 4: KTZ - KNOW THE ZERO (2 Colunas Estilo Guild/Party do Habitica) */}
      <PartyPanel
        visible={showKtzSection}
        isOnline={Boolean(userId)}
        currentUserId={userId}
        heroName={heroName}
        heroStats={stats}
        heroMetrics={metrics}
        heroAppearance={appearance}
        heroEquipped={equipped}
        heroCostume={costume}
        heroUseCostume={useCostume}
        heroPetId={getDisplayedPetId(stable)}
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
          if (!userId) {
            setMetrics((m) => ({ ...m, seasonSeen: SEASON_VERSION }));
            if (isSupabaseConfigured()) {
              setAuthOpen(true);
            }
          }
        }}
      />

      <CompensationModal
        open={!welcomeOpen && Boolean(activeCompensation)}
        pkg={activeCompensation}
        disabled={isActionPending}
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
        nowTs={nowTs}
        disabled={isActionPending}
        onClaimCheckIn={handleClaimCheckIn}
      />

      <MemberProfileModal
        member={inspectedMember}
        bossStage={activeBossStage}
        bossInstanceId={remoteParty?.boss_instance_id ?? null}
        onClose={() => setInspectedMember(null)}
      />
      <StatsModal
        open={statsOpen}
        onClose={() => setStatsOpen(false)}
        level={stats.level}
        heroClass={stats.heroClass}
        shadowCharges={stats.shadowCharges ?? 0}
        deckBonuses={deckBonuses}
        rebirths={stats.rebirths ?? 0}
        unallocatedPoints={unallocatedPoints}
        petsCount={Object.keys(stable.pets).length}
        attributes={totalAttributes}
        metrics={metrics}
        studyEntries={studyEntries}
        workoutEntries={workoutEntries}
        isAuthenticated={Boolean(userId)}
        onAllocateStat={handleAllocateStat}
        onRebirth={handleRebirth}
        redestinyScrollAvailable={Boolean(userId && playerGrant?.redestiny_scroll_available)}
        onUseRedestinyScroll={handleUseRedestinyScroll}
        onResetLocal={handleResetLocal}
        onExportSave={handleExportSave}
        onImportSave={handleImportSave}
      />

      <ClassEvolutionModal
        open={evolutionOpen}
        onClose={() => setEvolutionOpen(false)}
        heroClass={stats.heroClass}
        level={stats.level}
        activeTrial={metrics.activeClassTrial}
        onStartTrial={handleStartClassTrial}
        onCancelTrial={handleCancelClassTrial}
        onCompleteTrial={handleCompleteClassTrial}
      />

      <AuthModal
        open={authOpen}
        onClose={() => setAuthOpen(false)}
        heroName={heroName}
        onChangeHeroName={setHeroName}
        userEmail={userEmail}
        onAuthSuccess={refreshSupabaseSession}
        onAfterLogout={handleLogoutReset}
      />

      <ArmoireRewardsModal
        data={armoireModalData}
        gold={stats.gold}
        heroClass={stats.heroClass}
        equipped={equipped}
        costume={costume}
        enhancements={metrics.itemEnhancements ?? {}}
        fragmentsPct={deckBonuses.fragmentsPct}
        onToggleEquip={handleToggleEquip}
        onToggleCostumeEquip={handleToggleCostumeEquip}
        onSalvageItem={(id) => {
          void handleSalvageItems([id]);
        }}
        onBuyMore={handleBuyArmoire}
        onBuyMoreCosmetic={handleBuyCosmeticChest}
        onClose={() => setArmoireModalData(null)}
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
