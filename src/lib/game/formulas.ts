import { Attributes, PlayableHeroClass } from './items';
import { computeEffectiveCardioKm } from './cardio';
import { getClassDefinition, getClassFamily, StatusEffect } from './classes';
import { PARTY_BUFF_CAP } from './party-effects';
import { ClassSkill, SkillDamageProfile } from './skills';
import { DeckBonusSummary } from './universes';

export interface PlayerStats {
  level: number;
  /** Estamina atual (0 = Exausto) */
  hp: number;
  /** Estamina máxima */
  max_hp: number;
  mp: number;
  max_mp: number;
  xp: number;
  xp_to_next: number;
  gold: number;
  heroClass: PlayableHeroClass;
  buffs: Attributes;
  allocatedStats?: Attributes;
  rebirths?: number;
  /** Cargas de redução de dano de Estamina (-50%) da Postura Defensiva (Escudeiro) */
  guardCharges?: number;
  /** Crítico garantido (1.75x) e ignora Exaustão no próximo ataque (Espadachim) */
  critGuarantee?: boolean;
  /** Cargas de +20% crítico e -40% perda de Estamina de Passos Sombrios (Batedor) */
  shadowCharges?: number;
  /** Efeitos genéricos de status (base para futuras classes e evoluções) */
  statusEffects?: StatusEffect[];
}

export interface BossCombatModifiers {
  vulnerable?: boolean; // +20% dano recebido pelo Boss
  weakened?: boolean; // -25% ataque do Boss
  physicalArmor?: number;
  magicResist?: number;
  bossStage?: number;
  statusEffects?: StatusEffect[];
}

export function getBossStatusValue(
  effects: StatusEffect[] | undefined,
  id: string
): number {
  if (!effects || effects.length === 0) return 0;
  let maxVal = 0;
  for (const eff of effects) {
    if (eff.id === id) {
      maxVal = Math.max(maxVal, Number(eff.value ?? 0));
    }
  }
  return maxVal;
}

export function hasBossStatus(
  bossMods: BossCombatModifiers | undefined,
  id: string
): boolean {
  if (!bossMods?.statusEffects) return false;
  return bossMods.statusEffects.some((e) => e.id === id && (e.stacks === undefined || e.stacks > 0));
}

export function getEffectiveBossDefenses(bossMods?: BossCombatModifiers): {
  baseArm: number;
  baseRm: number;
  effectiveArm: number;
  effectiveRm: number;
  armShredPct: number;
  mrShredPct: number;
  armReductionPct: number;
  rmReductionPct: number;
} {
  const baseArm = Math.max(0, bossMods?.physicalArmor ?? 0);
  const baseRm = Math.max(0, bossMods?.magicResist ?? 0);
  const armShredPct = Math.min(80, Math.max(0, getBossStatusValue(bossMods?.statusEffects, 'armor_shred')));
  const mrShredPct = Math.min(80, Math.max(0, getBossStatusValue(bossMods?.statusEffects, 'mr_shred')));
  const effectiveArm = Math.max(0, Math.round(baseArm * (1 - armShredPct / 100)));
  const effectiveRm = Math.max(0, Math.round(baseRm * (1 - mrShredPct / 100)));
  const armReductionPct = Math.round((1 - 100 / (100 + effectiveArm)) * 100);
  const rmReductionPct = Math.round((1 - 100 / (100 + effectiveRm)) * 100);
  return {
    baseArm,
    baseRm,
    effectiveArm,
    effectiveRm,
    armShredPct,
    mrShredPct,
    armReductionPct,
    rmReductionPct,
  };
}

export function applyDamageProfile(
  baseDamage: number,
  profile: SkillDamageProfile | undefined,
  bossMods?: BossCombatModifiers,
  armorPenPct = 0
): number {
  if (baseDamage <= 0) return 0;
  const p = profile ?? { physical: 1.0 };
  const physShare = Math.max(0, p.physical ?? 0);
  const magShare = Math.max(0, p.magic ?? 0);
  const trueShare = Math.max(0, p.trueDmg ?? 0);
  const totalShare = physShare + magShare + trueShare;
  if (totalShare <= 0) return Math.round(baseDamage);

  const { effectiveArm, effectiveRm } = getEffectiveBossDefenses(bossMods);
  const penetratedArm = Math.max(0, effectiveArm * (1 - Math.min(1, Math.max(0, armorPenPct))));
  const physMult = 100 / (100 + penetratedArm);
  const magMult = 100 / (100 + effectiveRm);

  const combinedMult =
    (physShare / totalShare) * physMult +
    (magShare / totalShare) * magMult +
    (trueShare / totalShare) * 1.0;

  return Math.max(1, Math.round(baseDamage * combinedMult));
}

export function computeBossRawThreat(bossAttack: number, bossStage = 1): number {
  const safeStage = Math.max(1, bossStage);
  const onboardingMult = safeStage <= 5 ? 0.8 : 1.0;
  return (Math.max(1, bossAttack) * 1.2 + Math.min(100, safeStage) * 0.22) * onboardingMult;
}

export function computeMamoniteGoldCost(level: number): number {
  return Math.min(60, 30 + Math.floor(Math.max(1, level) * 0.6));
}

export interface RewardPreview {
  xp: number;
  gold: number;
  bossDamage: number;
  staminaLost: number;
  mpGain: number;
}

export const ZERO_ATTRS: Attributes = { str: 0, int: 0, con: 0, per: 0 };

export const MAX_STUDY_MINUTES_PER_ENTRY = 480;
export const MAX_STUDY_QUESTIONS_PER_ENTRY = 250;
export const MAX_STUDY_TOTAL_FACTOR = 20;
export const MAX_DAILY_STUDY_MINUTES = 960;
export const MAX_DAILY_QUESTIONS = 600;

export function computeExpectedMaxHp(level: number, totalCon: number): number {
  return 50 + Math.max(0, level - 1) * 5 + Math.max(0, Math.round(totalCon)) * 2;
}

export function computeExpectedMaxMp(level: number, totalInt: number): number {
  return 50 + Math.max(1, level) + Math.floor(Math.max(0, Math.round(totalInt)) * 0.5);
}

export function computeSkillLevelScale(level: number): number {
  return 1 + (getLevelScale(level) - 1) * 0.35;
}

export function computeIntSkillPowerMult(
  totalInt: number,
  heroClass?: PlayableHeroClass
): number {
  const safeInt = Math.max(0, totalInt);
  const intMult = 1 + (safeInt * 0.6) / (safeInt + 100);
  const wizardMult = getClassFamily(heroClass) === 'wizard' ? 1.12 : 1.0;
  return intMult * wizardMult;
}

export function computeEffectiveSkillMpCost(baseMpCost: number, totalInt: number): number {
  const safeInt = Math.max(0, totalInt);
  const discount = Math.min(0.15, (safeInt * 0.22) / (safeInt + 100));
  return Math.max(8, Math.round(baseMpCost * (1 - discount)));
}

export function computeConMitigation(totalCon: number): number {
  const safeCon = Math.max(0, totalCon);
  return Math.max(0.25, 1 - (safeCon * 0.75) / (safeCon + 45));
}

export function computeDropChance(totalPer: number, deckDropPct = 0): number {
  const safePer = Math.max(0, totalPer);
  const base = 0.14 + (safePer * 0.36) / (safePer + 90);
  return Math.min(0.5, base + Math.max(0, deckDropPct) / 100);
}

/**
 * Drop proporcional ao esforço (v3.1.0): elimina vantagem artificial de micro-lançamentos
 * sem impor teto de produção (sessões maiores ganham até 1.5x chance, teto 50%).
 */
export function computeEffortScaledDropChance(
  totalPer: number,
  effortFactor: number,
  deckDropPct = 0
): number {
  const base = computeDropChance(totalPer, deckDropPct);
  const scale = Math.min(1.5, Math.max(0.05, Math.max(0, effortFactor) / 1.5));
  return Math.min(0.5, base * scale);
}

export function computeArcaneOverchargePct(totalInt: number): number {
  const safeInt = Math.max(0, totalInt);
  return Math.min(50, Math.round(35 + (safeInt * 15) / (safeInt + 60)));
}

export function hasStatusEffect(stats: Pick<PlayerStats, 'statusEffects'>, id: string): boolean {
  return Boolean(stats.statusEffects?.some((e) => e.id === id));
}

function consumeStatusEffect(
  effects: StatusEffect[] | undefined,
  id: string
): StatusEffect[] | undefined {
  if (!effects || effects.length === 0) return effects;
  return effects.filter((e) => e.id !== id);
}

/**
 * Curva polinomial equilibrada de XP para o próximo nível:
 * Nível 1->2 = 350 | Nível 5->6 = 1.054 | Nível 10->11 = 2.339 | Nível 50->51 = 28.819
 */
export function getXpToNextLevel(level: number): number {
  const safe = Math.max(1, level);
  return 350 + (safe - 1) * 140 + Math.pow(safe - 1, 2) * 9;
}

export function getTotalStatPointsForLevel(level: number): number {
  const safe = Math.max(1, Math.floor(level));
  return Math.max(0, safe - 1) + Math.floor(safe / 5) * 5;
}

export function getUnallocatedStatPoints(level: number, allocated?: Attributes): number {
  const a = allocated ?? ZERO_ATTRS;
  const spent = a.str + a.int + a.con + a.per;
  return Math.max(0, getTotalStatPointsForLevel(level) - spent);
}

function applyLevelUps(
  level: number,
  xp: number,
  _xpToNext: number,
  hp: number,
  maxHp: number,
  mp: number,
  maxMp: number,
  attrs: Attributes,
  heroClass: PlayableHeroClass = 'apprentice'
) {
  let nextLevel = level;
  let nextXp = xp;
  let nextXpToNext = getXpToNextLevel(level);
  let nextHp = hp;
  let nextMaxHp = maxHp;
  let nextMp = mp;
  let nextMaxMp = maxMp;
  let leveledUp = false;

  while (nextXp >= nextXpToNext) {
    nextXp -= nextXpToNext;
    nextLevel += 1;
    nextXpToNext = getXpToNextLevel(nextLevel);
    nextMaxHp = computeExpectedMaxHp(nextLevel, attrs.con);
    nextHp = Math.min(nextMaxHp, nextHp + Math.round(nextMaxHp * 0.4));
    nextMaxMp = computeExpectedMaxMp(nextLevel, attrs.int);
    const levelMpRestore = getClassFamily(heroClass) === 'wizard' ? 18 : 14;
    nextMp = Math.min(nextMaxMp, nextMp + levelMpRestore);
    leveledUp = true;
  }

  return {
    level: nextLevel,
    xp: nextXp,
    xp_to_next: nextXpToNext,
    hp: nextHp,
    max_hp: nextMaxHp,
    mp: nextMp,
    max_mp: nextMaxMp,
    leveledUp,
  };
}

/**
 * Concede XP/Ouro de fontes permitidas (vitória de Boss, estudos/treinos, ouro de baú)
 * garantindo verificação de Level-Up, restauração opcional de STA/MP
 * e reset de buffs temporários de combate.
 */
export function grantXpAndResources(
  stats: PlayerStats,
  attrs: Attributes,
  opts: {
    xp?: number;
    goldDelta?: number;
    fullRestore?: boolean;
    bossVictoryRestore?: boolean;
    resetBuffs?: boolean;
  }
): { nextStats: PlayerStats; leveledUp: boolean } {
  const effectiveAttrs = opts.resetBuffs
    ? {
        str: Math.max(0, attrs.str - stats.buffs.str),
        int: Math.max(0, attrs.int - stats.buffs.int),
        con: Math.max(0, attrs.con - stats.buffs.con),
        per: Math.max(0, attrs.per - stats.buffs.per),
      }
    : attrs;

  const baseMaxHp = computeExpectedMaxHp(stats.level, effectiveAttrs.con);
  const baseMaxMp = computeExpectedMaxMp(stats.level, effectiveAttrs.int);
  const startHp = opts.fullRestore
    ? baseMaxHp
    : opts.bossVictoryRestore
    ? Math.min(baseMaxHp, Math.min(baseMaxHp, stats.hp) + Math.round(baseMaxHp * 0.25))
    : Math.min(baseMaxHp, stats.hp);
  const bossMpRestore = getClassFamily(stats.heroClass) === 'wizard' ? 12 : 8;
  const startMp = opts.fullRestore
    ? baseMaxMp
    : opts.bossVictoryRestore
    ? Math.min(baseMaxMp, Math.min(baseMaxMp, stats.mp) + bossMpRestore)
    : Math.min(baseMaxMp, stats.mp);

  const progressed = applyLevelUps(
    stats.level,
    stats.xp + (opts.xp ?? 0),
    stats.xp_to_next,
    startHp,
    baseMaxHp,
    startMp,
    baseMaxMp,
    effectiveAttrs,
    stats.heroClass
  );

  return {
    nextStats: {
      ...stats,
      level: progressed.level,
      hp: opts.fullRestore ? progressed.max_hp : progressed.hp,
      max_hp: progressed.max_hp,
      mp: opts.fullRestore ? progressed.max_mp : progressed.mp,
      max_mp: progressed.max_mp,
      xp: progressed.xp,
      xp_to_next: progressed.xp_to_next,
      gold: Math.max(0, stats.gold + (opts.goldDelta ?? 0)),
      buffs: opts.resetBuffs ? { ...ZERO_ATTRS } : stats.buffs,
      guardCharges: opts.resetBuffs ? 0 : stats.guardCharges,
      critGuarantee: opts.resetBuffs ? false : stats.critGuarantee,
      shadowCharges: opts.resetBuffs ? 0 : stats.shadowCharges,
      statusEffects: opts.resetBuffs ? [] : stats.statusEffects,
    },
    leveledUp: progressed.leveledUp,
  };
}

function computeStaminaLoss(
  bossAttack: number,
  attrs: Attributes,
  stats: PlayerStats,
  bossMods?: BossCombatModifiers,
  extraMitigationMult = 1.0,
  deckBonuses?: DeckBonusSummary
): number {
  if (hasBossStatus(bossMods, 'boss_paralyzed')) {
    return 0;
  }
  const conMitigation = computeConMitigation(attrs.con);
  const family = getClassFamily(stats.heroClass);
  const healerPassiveMit = family === 'healer' ? 0.85 : 1.0;
  const specMit =
    stats.heroClass === 'guardian'
      ? 0.9
      : stats.heroClass === 'knight'
        ? 0.9
        : stats.heroClass === 'herald'
          ? 0.9
          : stats.heroClass === 'war_mage'
            ? 0.88
            : stats.heroClass === 'elementalist' &&
                (hasBossStatus(bossMods, 'boss_weakened') ||
                  hasBossStatus(bossMods, 'boss_blinded') ||
                  hasBossStatus(bossMods, 'mr_shred'))
              ? 0.85
              : 1.0;
  const auraMit = hasBossStatus(bossMods, 'party_sta_aura') ? 0.85 : 1.0;
  const bossWeakMult = bossMods?.weakened ? 0.75 : 1.0;
  const guardMult = (stats.guardCharges ?? 0) > 0 ? (stats.heroClass === 'guardian' ? 0.4 : 0.5) : 1.0;
  const shadowMult = (stats.shadowCharges ?? 0) > 0 ? (stats.heroClass === 'assassin' ? 0.5 : 0.6) : 1.0;
  const deckMit = Math.max(0.7, 1 - (deckBonuses?.staminaMitigationPct ?? 0) / 100);
  const rawThreat = computeBossRawThreat(bossAttack, bossMods?.bossStage ?? 1);
  return Math.max(
    2,
    Math.round(
      rawThreat *
        conMitigation *
        healerPassiveMit *
        specMit *
        auraMit *
        bossWeakMult *
        guardMult *
        shadowMult *
        extraMitigationMult *
        deckMit
    )
  );
}

export function getLevelScale(level: number): number {
  return 1 + Math.min(3.5, Math.max(0, level - 1) * 0.055);
}

export function getQuestScale(level: number): number {
  return 1 + Math.min(2.0, Math.max(0, level - 1) * 0.03);
}

/**
 * Calcula o Nível de Referência da Guilda usando a média dos Top 3 membros mais altos.
 */
export function getGuildReferenceLevel(memberLevels: number[]): number {
  const valid = memberLevels.filter((l) => Number.isFinite(l) && l >= 1).sort((a, b) => b - a);
  if (valid.length === 0) return 1;
  const top = valid.slice(0, 3);
  const avg = top.reduce((acc, l) => acc + l, 0) / top.length;
  return Math.max(1, Math.round(avg));
}

/**
 * Impulso da Guilda (Catch-Up de XP):
 * Jogadores 2+ níveis abaixo da referência da KTZ ganham +12% XP por nível de atraso (até +100% / 2.0x)
 * exclusivamente em Estudos e Treinos Físicos.
 * Usa `peakLevel` (maior nível alcançado) para impedir loop de Renascimento <-> Catch-Up.
 */
export function getCatchUpInfo(
  playerLevel: number,
  referenceLevel: number,
  peakLevel?: number
): { diff: number; bonusPercent: number; multiplier: number } {
  const effectiveLevel = Math.max(playerLevel, peakLevel ?? playerLevel);
  const diff = Math.max(0, referenceLevel - effectiveLevel);
  if (diff < 2) {
    return { diff, bonusPercent: 0, multiplier: 1.0 };
  }
  const multiplier = Math.min(2.0, Math.round((1.0 + diff * 0.12) * 100) / 100);
  const bonusPercent = Math.round((multiplier - 1) * 100);
  return { diff, bonusPercent, multiplier };
}

function computeBasePreview(
  stats: PlayerStats,
  baseXp: number,
  baseGold: number,
  baseBossDamage: number,
  attrs: Attributes,
  bossAttack: number,
  bossMods?: BossCombatModifiers,
  effortScale = 1.0,
  catchUpMult = 1.0,
  deckBonuses?: DeckBonusSummary,
  activityKind: 'study' | 'workout' = 'study',
  baseMp = 0
): RewardPreview {
  if (baseXp <= 0) {
    return { xp: 0, gold: 0, bossDamage: 0, staminaLost: 0, mpGain: 0 };
  }
  const hasOvercharge = activityKind === 'study' && hasStatusEffect(stats, 'arcane_overcharge');
  const ignoreExhaust = Boolean(stats.critGuarantee) || hasOvercharge;
  const exhaustMult = stats.hp <= 0 && !ignoreExhaust ? 0.7 : 1.0;
  const vulnMult = bossMods?.vulnerable ? 1.2 : 1.0;
  const levelScale = getLevelScale(stats.level);
  const deckGoldMult = 1 + (deckBonuses?.goldPct ?? 0) / 100;
  const deckBossMult = 1 + (deckBonuses?.bossDamagePct ?? 0) / 100;
  const family = getClassFamily(stats.heroClass);
  const rogueGoldMult =
    stats.heroClass === 'treasure_hunter'
      ? 1.2
      : stats.heroClass === 'herald'
        ? 1.1
        : family === 'rogue'
          ? 1.1
          : 1.0;
  const shadowGoldMult = (stats.shadowCharges ?? 0) > 0 ? (stats.heroClass === 'treasure_hunter' ? 1.3 : 1.15) : 1.0;
  const warriorDmgMult = family === 'warrior' ? 1.05 : 1.0;
  const workoutFuryMult =
    activityKind === 'workout' && stats.critGuarantee && family === 'warrior'
      ? stats.heroClass === 'berserker'
        ? 1.35
        : 1.25
      : 1.0;
  const studyOverchargeMult = hasOvercharge
    ? 1 + computeArcaneOverchargePct(attrs.int) / 100
    : 1.0;
  const critPreviewMult = stats.critGuarantee
    ? family === 'warrior'
      ? 1.9
      : 1.75
    : 1.0;
  const goldCritPreviewMult = stats.critGuarantee ? 1.75 : 1.0;

  // XP é 100% neutro de classe/atributos/cartas (INT, Crítico e Deck não alteram XP)
  const xp = Math.max(1, Math.round(baseXp * levelScale * Math.max(1, catchUpMult)));
  const gold = Math.max(
    1,
    Math.round(
      baseGold *
        (1 + attrs.per * 0.02) *
        rogueGoldMult *
        shadowGoldMult *
        goldCritPreviewMult *
        exhaustMult *
        deckGoldMult
    )
  );
  const bossDamage = Math.max(
    1,
    Math.round(
      baseBossDamage *
        (1 + attrs.str * 0.02 + attrs.int * 0.014 + attrs.con * 0.012 + attrs.per * 0.01) *
        warriorDmgMult *
        workoutFuryMult *
        studyOverchargeMult *
        critPreviewMult *
        exhaustMult *
        vulnMult *
        levelScale *
        deckBossMult
    )
  );
  const staminaLost = computeStaminaLoss(bossAttack, attrs, stats, bossMods, effortScale, deckBonuses);
  const mpGain = baseMp > 0 ? Math.max(1, Math.floor(baseMp)) : 0;
  return { xp, gold, bossDamage, staminaLost, mpGain };
}

/**
 * Prévia determinística para exibir em tempo real no card de Estudo.
 * Linearidade pura: minutos=0 é permitido quando houver questões.
 */
export function previewStudyReward(
  stats: PlayerStats,
  minutes: number,
  didQuestions: boolean,
  questionsDone: number,
  attrs: Attributes = ZERO_ATTRS,
  bossAttack = 12,
  bossMods?: BossCombatModifiers,
  catchUpMult = 1.0,
  deckBonuses?: DeckBonusSummary
): RewardPreview {
  const safeMinutes = Math.min(MAX_STUDY_MINUTES_PER_ENTRY, Math.max(0, minutes || 0));
  const safeQuestions = didQuestions
    ? Math.min(MAX_STUDY_QUESTIONS_PER_ENTRY, Math.max(0, questionsDone || 0))
    : 0;
  const totalFactor = Math.min(MAX_STUDY_TOTAL_FACTOR, safeMinutes / 30 + safeQuestions * 0.06);

  if (totalFactor <= 0) {
    return { xp: 0, gold: 0, bossDamage: 0, staminaLost: 0, mpGain: 0 };
  }

  const effortScale = Math.min(1.5, Math.max(0.15, totalFactor / 2.0));

  return computeBasePreview(
    stats,
    34 * totalFactor,
    6 * totalFactor,
    11 * totalFactor,
    attrs,
    bossAttack,
    bossMods,
    effortScale,
    catchUpMult,
    deckBonuses,
    'study',
    Math.max(1, Math.round(2.2 * totalFactor))
  );
}

/**
 * Prévia determinística para exibir em tempo real no card de Treino.
 * kmEq já vem convertido pela modalidade (Corrida/Caminhada por Pace, Bike por Velocidade ou HIIT).
 */
export function previewWorkoutReward(
  stats: PlayerStats,
  cardio: boolean,
  musculacao: boolean,
  attrs: Attributes = ZERO_ATTRS,
  bossAttack = 12,
  bossMods?: BossCombatModifiers,
  kmEq = 0,
  catchUpMult = 1.0,
  deckBonuses?: DeckBonusSummary,
  todayKmEqBefore = 0
): RewardPreview {
  if (!cardio && !musculacao) {
    return { xp: 0, gold: 0, bossDamage: 0, staminaLost: 0, mpGain: 0 };
  }
  const safeKmEq = cardio ? Math.min(22.5, Math.max(0, Number(kmEq) || 0)) : 0;
  if (cardio && !musculacao && safeKmEq <= 0) {
    return { xp: 0, gold: 0, bossDamage: 0, staminaLost: 0, mpGain: 0 };
  }

  const effKm = cardio ? computeEffectiveCardioKm(safeKmEq, todayKmEqBefore) : 0;
  const baseXp = (musculacao ? 92 : 0) + (cardio ? 21 * effKm : 0);
  const baseGold = (musculacao ? 14 : 0) + (cardio ? 4 * effKm : 0);
  const baseDmg = (musculacao ? 22 : 0) + (cardio ? 8 * effKm : 0);
  const baseMp =
    (musculacao ? 5 : 0) +
    (cardio ? Math.max(1, Math.round(safeKmEq * 1.4)) : 0);
  const effortScale = Math.min(1.5, Math.max(0.2, (musculacao ? 1.0 : 0) + safeKmEq / 3.0));

  return computeBasePreview(
    stats,
    baseXp,
    baseGold,
    baseDmg,
    attrs,
    bossAttack,
    bossMods,
    effortScale,
    catchUpMult,
    deckBonuses,
    'workout',
    baseMp
  );
}

export interface CritBreakdown {
  rawCrit: number;
  critChance: number;
  overcap: number;
  /** Bônus extra no multiplicador de crítico (+1% por 1% overcap, máx. +25%) exclusivo para dano em Boss. */
  bossCritDamageBonus: number;
}

export function computeCritBreakdown(
  heroClass: PlayableHeroClass,
  attrs: Attributes,
  stats: Pick<PlayerStats, 'shadowCharges'>,
  deckBonuses?: DeckBonusSummary
): CritBreakdown {
  const weighted = Math.max(0, attrs.str) * 0.24 + Math.max(0, attrs.per) * 0.32;
  const attrCrit = (weighted / (weighted + 50)) * 0.42;
  const roguePassiveCrit = getClassFamily(heroClass) === 'rogue' ? 0.05 : 0;
  const shadowBonusCrit = (stats.shadowCharges ?? 0) > 0 ? (heroClass === 'assassin' ? 0.25 : 0.2) : 0;
  const deckCrit = Math.max(0, deckBonuses?.critChancePct ?? 0) / 100;
  const rawCrit = 0.08 + attrCrit + roguePassiveCrit + shadowBonusCrit + deckCrit;
  const critChance = Math.min(0.6, rawCrit);
  const overcap = Math.max(0, rawCrit - 0.6);
  const bossCritDamageBonus = Math.min(0.25, overcap);
  return { rawCrit, critChance, overcap, bossCritDamageBonus };
}

export function computeCritChance(
  heroClass: PlayableHeroClass,
  attrs: Attributes,
  stats: Pick<PlayerStats, 'shadowCharges'>,
  deckBonuses?: DeckBonusSummary
): number {
  return computeCritBreakdown(heroClass, attrs, stats, deckBonuses).critChance;
}

function applyProgressReward(
  stats: PlayerStats,
  baseXp: number,
  baseGold: number,
  baseBossDamage: number,
  baseMp: number,
  attrs: Attributes,
  bossAttack: number,
  bossMods?: BossCombatModifiers,
  effortScale = 1.0,
  effortFactor = 1.5,
  catchUpMult = 1.0,
  deckBonuses?: DeckBonusSummary,
  activityKind: 'study' | 'workout' = 'study'
) {
  const family = getClassFamily(stats.heroClass);
  const guaranteedCrit = Boolean(stats.critGuarantee);
  const hasOvercharge = activityKind === 'study' && hasStatusEffect(stats, 'arcane_overcharge');
  const isExhausted = stats.hp <= 0 && !guaranteedCrit && !hasOvercharge;
  const exhaustMult = isExhausted ? 0.7 : 1.0;
  const vulnMult = bossMods?.vulnerable ? 1.2 : 1.0;
  const levelScale = getLevelScale(stats.level);

  const critInfo = computeCritBreakdown(stats.heroClass, attrs, stats, deckBonuses);
  const isCritical = guaranteedCrit || Math.random() < critInfo.critChance;
  const baseCritMult = guaranteedCrit
    ? family === 'warrior'
      ? 1.9
      : 1.75
    : isCritical
      ? family === 'warrior'
        ? 1.65
        : 1.5
      : 1.0;
  // Overcap de Crítico aplica-se exclusivamente ao dano em Boss (Ouro travado em 1.50x/1.75x)
  const bossCritMult = isCritical ? baseCritMult + critInfo.bossCritDamageBonus : 1.0;
  const goldCritMult = isCritical ? Math.min(1.75, guaranteedCrit ? 1.75 : 1.5) : 1.0;

  const deckGoldMult = 1 + (deckBonuses?.goldPct ?? 0) / 100;
  const deckBossMult = 1 + (deckBonuses?.bossDamagePct ?? 0) / 100;
  const rogueGoldMult =
    stats.heroClass === 'treasure_hunter'
      ? 1.2
      : family === 'rogue' || stats.heroClass === 'herald'
        ? 1.1
        : 1.0;
  const shadowGoldMult =
    (stats.shadowCharges ?? 0) > 0
      ? stats.heroClass === 'treasure_hunter'
        ? 1.3
        : 1.15
      : 1.0;
  const warriorDmgMult = family === 'warrior' ? 1.05 : 1.0;
  const workoutFuryMult =
    activityKind === 'workout' && guaranteedCrit && family === 'warrior'
      ? stats.heroClass === 'berserker'
        ? 1.35
        : 1.25
      : 1.0;
  const studyOverchargeMult = hasOvercharge
    ? 1 + computeArcaneOverchargePct(attrs.int) / 100
    : 1.0;

  // XP é 100% neutro de classe/atributos/cartas (sem bônus de INT, Crítico nem Deck), com Impulso Catch-Up quando aplicável
  const gainedXp = Math.max(1, Math.round(baseXp * levelScale * Math.max(1, catchUpMult)));
  const gainedGold = Math.max(
    1,
    Math.round(
      baseGold *
        (1 + attrs.per * 0.02) *
        rogueGoldMult *
        shadowGoldMult *
        goldCritMult *
        exhaustMult *
        deckGoldMult
    )
  );
  const bossDamage = Math.max(
    1,
    Math.round(
      baseBossDamage *
        (1 + attrs.str * 0.02 + attrs.int * 0.014 + attrs.con * 0.012 + attrs.per * 0.01) *
        warriorDmgMult *
        workoutFuryMult *
        studyOverchargeMult *
        levelScale *
        bossCritMult *
        exhaustMult *
        vulnMult *
        deckBossMult
    )
  );
  // Ganho de MP em atividades desacoplado de INT: igual para todas as classes, sem teto diário
  const gainedMp = baseMp > 0 ? Math.max(1, Math.floor(baseMp)) : 0;

  const staminaLost = computeStaminaLoss(bossAttack, attrs, stats, bossMods, effortScale, deckBonuses);
  const staminaAfterHit = Math.max(0, stats.hp - staminaLost);

  const guardAssistPoints =
    (stats.guardCharges ?? 0) > 0 && staminaLost > 0
      ? Math.round((18 + attrs.con * 0.35) * computeSkillLevelScale(stats.level))
      : 0;

  const maxHp = computeExpectedMaxHp(stats.level, attrs.con);
  const maxMp = computeExpectedMaxMp(stats.level, attrs.int);
  const regeneratedMp = Math.min(maxMp, Math.min(maxMp, stats.mp) + gainedMp);

  const progressed = applyLevelUps(
    stats.level,
    stats.xp + gainedXp,
    stats.xp_to_next,
    staminaAfterHit,
    maxHp,
    regeneratedMp,
    maxMp,
    attrs,
    stats.heroClass
  );

  return {
    nextStats: {
      ...stats,
      level: progressed.level,
      hp: progressed.hp,
      max_hp: progressed.max_hp,
      mp: progressed.mp,
      max_mp: progressed.max_mp,
      xp: progressed.xp,
      xp_to_next: progressed.xp_to_next,
      gold: stats.gold + gainedGold,
      guardCharges: Math.max(0, (stats.guardCharges ?? 0) - 1),
      shadowCharges: Math.max(0, (stats.shadowCharges ?? 0) - 1),
      critGuarantee: false,
      statusEffects: hasOvercharge
        ? consumeStatusEffect(stats.statusEffects, 'arcane_overcharge')
        : stats.statusEffects,
    },
    deltaXp: gainedXp,
    deltaGold: gainedGold,
    deltaMp: progressed.mp - stats.mp,
    staminaLost,
    bossDamage,
    guardAssistPoints,
    leveledUp: progressed.leveledUp,
    isCritical,
    becameExhausted: stats.hp > 0 && progressed.hp === 0,
    effortFactor,
  };
}

export function calculateStudyReward(
  stats: PlayerStats,
  minutes: number,
  didQuestions: boolean,
  questionsDone: number,
  attrs: Attributes = ZERO_ATTRS,
  bossAttack = 12,
  bossMods?: BossCombatModifiers,
  catchUpMult = 1.0,
  deckBonuses?: DeckBonusSummary
) {
  const safeMinutes = Math.min(MAX_STUDY_MINUTES_PER_ENTRY, Math.max(0, minutes || 0));
  const safeQuestions = didQuestions
    ? Math.min(MAX_STUDY_QUESTIONS_PER_ENTRY, Math.max(0, questionsDone || 0))
    : 0;
  const totalFactor = Math.min(MAX_STUDY_TOTAL_FACTOR, safeMinutes / 30 + safeQuestions * 0.06);
  if (totalFactor <= 0) {
    return {
      nextStats: stats,
      deltaXp: 0,
      deltaGold: 0,
      deltaMp: 0,
      staminaLost: 0,
      bossDamage: 0,
      leveledUp: false,
      isCritical: false,
      becameExhausted: false,
      effortFactor: 0,
    };
  }
  const effortScale = Math.min(1.5, Math.max(0.15, totalFactor / 2.0));

  return applyProgressReward(
    stats,
    34 * totalFactor,
    6 * totalFactor,
    11 * totalFactor,
    Math.max(1, Math.round(2.2 * totalFactor)),
    attrs,
    bossAttack,
    bossMods,
    effortScale,
    totalFactor,
    catchUpMult,
    deckBonuses,
    'study'
  );
}

export function calculateWorkoutReward(
  stats: PlayerStats,
  cardio: boolean,
  musculacao: boolean,
  attrs: Attributes = ZERO_ATTRS,
  bossAttack = 12,
  bossMods?: BossCombatModifiers,
  kmEq = 0,
  catchUpMult = 1.0,
  deckBonuses?: DeckBonusSummary,
  todayKmEqBefore = 0
) {
  const safeKmEq = cardio ? Math.min(22.5, Math.max(0, Number(kmEq) || 0)) : 0;
  if ((!cardio && !musculacao) || (cardio && !musculacao && safeKmEq <= 0)) {
    return {
      nextStats: stats,
      deltaXp: 0,
      deltaGold: 0,
      deltaMp: 0,
      staminaLost: 0,
      bossDamage: 0,
      leveledUp: false,
      isCritical: false,
      becameExhausted: false,
      effortFactor: 0,
    };
  }
  const effKm = cardio ? computeEffectiveCardioKm(safeKmEq, todayKmEqBefore) : 0;
  const baseXp = (musculacao ? 92 : 0) + (cardio ? 21 * effKm : 0);
  const baseGold = (musculacao ? 14 : 0) + (cardio ? 4 * effKm : 0);
  const baseDmg = (musculacao ? 22 : 0) + (cardio ? 8 * effKm : 0);
  const baseMp =
    (musculacao ? 5 : 0) +
    (cardio ? Math.max(1, Math.round(safeKmEq * 1.4)) : 0);
  const effortScale = Math.min(1.5, Math.max(0.2, (musculacao ? 1.0 : 0) + safeKmEq / 3.0));
  const effortFactor = Math.min(2.5, Math.max(0.3, (musculacao ? 1.5 : 0) + safeKmEq * 0.35));

  return applyProgressReward(
    stats,
    baseXp,
    baseGold,
    baseDmg,
    baseMp,
    attrs,
    bossAttack,
    bossMods,
    effortScale,
    effortFactor,
    catchUpMult,
    deckBonuses,
    'workout'
  );
}

export interface SkillCastResult {
  ok: boolean;
  reason?:
    | 'no_mp'
    | 'full_stamina'
    | 'buff_maxed'
    | 'party_full_stamina'
    | 'allies_full_mana'
    | 'boss_already_weakened';
  nextStats: PlayerStats;
  bossDamage: number;
  assistPoints?: number;
  healedHp: number;
  gainedGold: number;
  staminaLost: number;
  dodged?: boolean;
  bonusDropRoll?: boolean;
  groupHealAmount?: number;
  groupManaAmount?: number;
  groupBuffDelta?: Partial<Attributes>;
  appliedBossVulnerable?: boolean;
  appliedBossWeakened?: boolean;
}

export interface ClassSkillCastOptions {
  partyNeedsHeal?: boolean;
  alliesNeedMana?: boolean;
}

/**
 * Executa qualquer uma das 18 habilidades (ZERO XP concedido por skills).
 */
export function applyClassSkill(
  stats: PlayerStats,
  skill: ClassSkill,
  attrs: Attributes,
  bossAttack = 12,
  bossMods?: BossCombatModifiers,
  deckBonuses?: DeckBonusSummary,
  options?: ClassSkillCastOptions
): SkillCastResult {
  const effectiveMpCost = computeEffectiveSkillMpCost(skill.mpCost, attrs.int);
  if (stats.mp < effectiveMpCost) {
    return {
      ok: false,
      reason: 'no_mp',
      nextStats: stats,
      bossDamage: 0,
      healedHp: 0,
      gainedGold: 0,
      staminaLost: 0,
    };
  }

  if (skill.id === 'quick_breath' && stats.hp >= stats.max_hp) {
    return {
      ok: false,
      reason: 'full_stamina',
      nextStats: stats,
      bossDamage: 0,
      healedHp: 0,
      gainedGold: 0,
      staminaLost: 0,
    };
  }

  if (skill.id === 'guild_wall' && options?.partyNeedsHeal === false) {
    return {
      ok: false,
      reason: 'party_full_stamina',
      nextStats: stats,
      bossDamage: 0,
      healedHp: 0,
      gainedGold: 0,
      staminaLost: 0,
    };
  }

  if (skill.id === 'ethereal_wave' && options?.alliesNeedMana === false) {
    return {
      ok: false,
      reason: 'allies_full_mana',
      nextStats: stats,
      bossDamage: 0,
      healedHp: 0,
      gainedGold: 0,
      staminaLost: 0,
    };
  }

  if (skill.id === 'curse_weakness' && bossMods?.weakened) {
    return {
      ok: false,
      reason: 'boss_already_weakened',
      nextStats: stats,
      bossDamage: 0,
      healedHp: 0,
      gainedGold: 0,
      staminaLost: 0,
    };
  }

  const family = getClassFamily(stats.heroClass);
  const guaranteedCrit = Boolean(stats.critGuarantee);
  const hasArcaneOvercharge =
    skill.id === 'arcane_bolt' && hasStatusEffect(stats, 'arcane_overcharge');
  const critInfo = computeCritBreakdown(stats.heroClass, attrs, stats, deckBonuses);
  const naturalCritRoll = !guaranteedCrit && Math.random() < critInfo.critChance;
  const exhaustMult = stats.hp <= 0 && !guaranteedCrit && !hasArcaneOvercharge ? 0.7 : 1.0;
  const vulnMult = bossMods?.vulnerable ? 1.2 : 1.0;
  const baseCritMult = guaranteedCrit
    ? family === 'warrior'
      ? 1.9
      : 1.75
    : naturalCritRoll
      ? family === 'warrior'
        ? 1.65
        : 1.5
      : 1.0;
  const critMult = guaranteedCrit || naturalCritRoll ? baseCritMult + critInfo.bossCritDamageBonus : 1.0;
  const skillLevelScale = computeSkillLevelScale(stats.level);
  const skillPowerMult = computeIntSkillPowerMult(attrs.int, stats.heroClass);
  const healerHealPassive = family === 'healer' ? 1.15 : 1.0;

  const nextStats: PlayerStats = {
    ...stats,
    mp: stats.mp - effectiveMpCost,
  };
  let bossDamage = 0;
  let assistPoints = 0;
  let healedHp = 0;
  let gainedGold = 0;
  let staminaLost = 0;
  let dodged = false;
  let bonusDropRoll = false;
  let groupHealAmount = 0;
  let groupManaAmount = 0;
  let groupBuffDelta: Partial<Attributes> | undefined;
  let appliedBossVulnerable = false;
  let appliedBossWeakened = false;

  switch (skill.id) {
    // --- APRENDIZ ---
    case 'improvised_strike': {
      bossDamage = Math.max(
        1,
        Math.round(
          (8 + attrs.str * 0.6 + attrs.int * 0.3) *
            skillLevelScale *
            skillPowerMult *
            exhaustMult *
            vulnMult *
            critMult
        )
      );
      staminaLost = computeStaminaLoss(bossAttack, attrs, nextStats, bossMods, 0.9, deckBonuses);
      nextStats.hp = Math.max(0, nextStats.hp - staminaLost);
      nextStats.critGuarantee = false;
      break;
    }
    case 'quick_breath': {
      healedHp = Math.min(
        nextStats.max_hp - nextStats.hp,
        Math.round((10 + attrs.con * 0.6) * skillPowerMult * healerHealPassive)
      );
      nextStats.hp += healedHp;
      break;
    }

    // --- ESCUDEIRO (CON / TANK) ---
    case 'shield_bash': {
      bossDamage = Math.max(
        1,
        Math.round(
          (12 + attrs.con * 1.05 + attrs.str * 0.45) *
            skillLevelScale *
            skillPowerMult *
            exhaustMult *
            vulnMult *
            critMult
        )
      );
      staminaLost = computeStaminaLoss(bossAttack, attrs, nextStats, bossMods, 0.5, deckBonuses);
      nextStats.hp = Math.max(0, nextStats.hp - staminaLost);
      nextStats.critGuarantee = false;
      break;
    }
    case 'guild_wall': {
      const amount = Math.min(
        240,
        Math.max(1, Math.round((16 + attrs.con * 1.0) * healerHealPassive * skillPowerMult))
      );
      healedHp = Math.min(nextStats.max_hp - nextStats.hp, amount);
      nextStats.hp += healedHp;
      groupHealAmount = amount;
      assistPoints = Math.round((45 + attrs.con * 0.6) * skillLevelScale * skillPowerMult);
      gainedGold = 12;
      nextStats.gold += gainedGold;
      break;
    }
    case 'defensive_stance': {
      nextStats.guardCharges = 3;
      break;
    }
    case 'guild_bastion': {
      const bonus = Math.max(8, Math.round(attrs.con * 0.15));
      const nextCon = Math.min(PARTY_BUFF_CAP, nextStats.buffs.con + bonus);
      const appliedCon = nextCon - nextStats.buffs.con;
      if (appliedCon <= 0) {
        return {
          ok: false,
          reason: 'buff_maxed',
          nextStats: stats,
          bossDamage: 0,
          healedHp: 0,
          gainedGold: 0,
          staminaLost: 0,
        };
      }
      nextStats.buffs = { ...nextStats.buffs, con: nextCon };
      groupBuffDelta = { con: appliedCon };
      assistPoints = Math.round(50 * skillLevelScale * skillPowerMult);
      gainedGold = 12;
      nextStats.gold += gainedGold;
      break;
    }

    // --- ESPADACHIM (STR / DANO BRUTO) ---
    case 'heavy_slash': {
      bossDamage = Math.max(
        1,
        Math.round(
          (15 + attrs.str * 1.35 + attrs.con * 0.25) *
            skillLevelScale *
            skillPowerMult *
            exhaustMult *
            vulnMult *
            critMult
        )
      );
      staminaLost = computeStaminaLoss(bossAttack, attrs, nextStats, bossMods, 1.0, deckBonuses);
      nextStats.hp = Math.max(0, nextStats.hp - staminaLost);
      nextStats.critGuarantee = false;
      break;
    }
    case 'sure_strike': {
      nextStats.critGuarantee = true;
      break;
    }
    case 'guard_break': {
      bossDamage = Math.max(
        1,
        Math.round(
          (10 + attrs.str * 0.85) *
            skillLevelScale *
            skillPowerMult *
            exhaustMult *
            vulnMult *
            critMult
        )
      );
      staminaLost = computeStaminaLoss(bossAttack, attrs, nextStats, bossMods, 1.0, deckBonuses);
      nextStats.hp = Math.max(0, nextStats.hp - staminaLost);
      nextStats.critGuarantee = false;
      appliedBossVulnerable = true;
      if (!bossMods?.vulnerable) {
        assistPoints = Math.round(45 * skillLevelScale * skillPowerMult);
        gainedGold = 12;
        nextStats.gold += gainedGold;
      }
      break;
    }
    case 'war_cry': {
      const bonus = Math.max(8, Math.round(attrs.str * 0.15));
      const nextStr = Math.min(PARTY_BUFF_CAP, nextStats.buffs.str + bonus);
      const appliedStr = nextStr - nextStats.buffs.str;
      if (appliedStr <= 0) {
        return {
          ok: false,
          reason: 'buff_maxed',
          nextStats: stats,
          bossDamage: 0,
          healedHp: 0,
          gainedGold: 0,
          staminaLost: 0,
        };
      }
      nextStats.buffs = { ...nextStats.buffs, str: nextStr };
      groupBuffDelta = { str: appliedStr };
      assistPoints = Math.round(50 * skillLevelScale * skillPowerMult);
      gainedGold = 12;
      nextStats.gold += gainedGold;
      break;
    }

    // --- BATEDOR (PER / AGILIDADE & SAQUE) ---
    case 'agile_dash': {
      bossDamage = Math.max(
        1,
        Math.round(
          (12 + attrs.per * 1.2 + attrs.str * 0.25) *
            skillLevelScale *
            skillPowerMult *
            exhaustMult *
            vulnMult *
            critMult
        )
      );
      dodged = Math.random() < 0.5;
      staminaLost = dodged
        ? 0
        : computeStaminaLoss(bossAttack, attrs, nextStats, bossMods, 1.0, deckBonuses);
      nextStats.hp = Math.max(0, nextStats.hp - staminaLost);
      nextStats.critGuarantee = false;
      break;
    }
    case 'opportunist_loot': {
      const lootLevelMult = 1 + Math.min(0.6, Math.max(0, stats.level - 1) * 0.015);
      gainedGold = Math.min(
        80,
        Math.max(1, Math.round((14 + attrs.per * 0.75) * lootLevelMult * skillPowerMult * exhaustMult))
      );
      nextStats.gold += gainedGold;
      assistPoints = Math.round(25 * skillLevelScale * skillPowerMult);
      bonusDropRoll = true;
      break;
    }
    case 'shadow_steps': {
      nextStats.shadowCharges = 3;
      break;
    }
    case 'mark_prey': {
      const bonus = Math.max(8, Math.round(attrs.per * 0.15));
      const nextPer = Math.min(PARTY_BUFF_CAP, nextStats.buffs.per + bonus);
      const appliedPer = nextPer - nextStats.buffs.per;
      if (appliedPer <= 0) {
        return {
          ok: false,
          reason: 'buff_maxed',
          nextStats: stats,
          bossDamage: 0,
          healedHp: 0,
          gainedGold: 0,
          staminaLost: 0,
        };
      }
      nextStats.buffs = { ...nextStats.buffs, per: nextPer };
      groupBuffDelta = { per: appliedPer };
      assistPoints = Math.round(50 * skillLevelScale * skillPowerMult);
      gainedGold = 15;
      nextStats.gold += gainedGold;
      break;
    }

    // --- NOVIÇO ARCANO (INT / MAGIA & MANA) ---
    case 'arcane_bolt': {
      const overchargeMult = hasArcaneOvercharge ? 1.35 : 1.0;
      bossDamage = Math.max(
        1,
        Math.round(
          (14 + attrs.int * 1.25 + attrs.per * 0.2) *
            skillLevelScale *
            skillPowerMult *
            overchargeMult *
            exhaustMult *
            vulnMult *
            critMult
        )
      );
      staminaLost = computeStaminaLoss(bossAttack, attrs, nextStats, bossMods, 0.9, deckBonuses);
      nextStats.hp = Math.max(0, nextStats.hp - staminaLost);
      nextStats.critGuarantee = false;
      if (hasArcaneOvercharge) {
        nextStats.statusEffects = consumeStatusEffect(nextStats.statusEffects, 'arcane_overcharge');
      }
      break;
    }
    case 'arcane_overcharge': {
      const existing = (nextStats.statusEffects ?? []).filter((e) => e.id !== 'arcane_overcharge');
      nextStats.statusEffects = [
        ...existing,
        {
          id: 'arcane_overcharge',
          stacks: 1,
          value: computeArcaneOverchargePct(attrs.int),
          expiresOn: 'consumed',
        },
      ];
      break;
    }
    case 'ethereal_wave': {
      const amount = Math.min(18, Math.max(8, Math.round(10 + attrs.int * 0.1)));
      groupManaAmount = amount;
      assistPoints = Math.round((50 + attrs.int * 0.4) * skillLevelScale * skillPowerMult);
      gainedGold = 10;
      nextStats.gold += gainedGold;
      break;
    }
    case 'curse_weakness': {
      appliedBossWeakened = true;
      if (!bossMods?.weakened) {
        assistPoints = Math.round(55 * skillLevelScale * skillPowerMult);
        gainedGold = 12;
        nextStats.gold += gainedGold;
      }
      break;
    }

    // --- TIER 2 (Modo Offline / Fallback Local) ---
    case 'brutal_cleave':
    case 'rend_flesh':
    case 'steel_charge':
    case 'shatter_armor':
    case 'runic_slash':
    case 'rupture_seal':
    case 'bulwark_impact':
    case 'holy_strike':
    case 'judgment_hammer':
    case 'radiant_blade':
    case 'shadow_ambush':
    case 'poisoned_blade':
    case 'piercing_shot':
    case 'shieldbreaker_arrow':
    case 'mamonite_strike':
    case 'arcane_lance':
    case 'ethereal_collapse':
    case 'elemental_storm':
    case 'war_spellblade':
    case 'cataclysmic_strike': {
      if (skill.id === 'mamonite_strike') {
        const goldCost = computeMamoniteGoldCost(stats.level);
        if (nextStats.gold < goldCost) {
          return {
            ok: false,
            reason: 'no_mp',
            nextStats: stats,
            bossDamage: 0,
            healedHp: 0,
            gainedGold: 0,
            staminaLost: 0,
          };
        }
        nextStats.gold -= goldCost;
      }
      const furyStacks = (stats.statusEffects ?? []).find((e) => e.id === 'berserker_fury')?.stacks ?? 0;
      const furyMult = (skill.id === 'brutal_cleave' || skill.id === 'rend_flesh') ? 1 + furyStacks * 0.08 : 1.0;
      const rawBase =
        skill.id === 'brutal_cleave' ? (19 + attrs.str * 1.55 + attrs.con * 0.2) * furyMult :
        skill.id === 'rend_flesh' ? (18 + attrs.str * 1.3) * furyMult :
        skill.id === 'steel_charge' ? (16 + attrs.str * 1.35 + attrs.con * 0.35) :
        skill.id === 'shatter_armor' ? (14 + attrs.str * 1.0 + attrs.con * 0.3) :
        skill.id === 'runic_slash' ? (16 + attrs.str * 1.15 + attrs.int * 0.55) :
        skill.id === 'rupture_seal' ? (14 + attrs.str * 0.9 + attrs.int * 0.5) :
        skill.id === 'bulwark_impact' ? (14 + attrs.con * 1.2 + attrs.str * 0.5) :
        skill.id === 'holy_strike' ? (14 + attrs.con * 0.95 + attrs.str * 0.75) :
        skill.id === 'judgment_hammer' ? (13 + attrs.con * 0.9 + attrs.str * 0.6) :
        skill.id === 'radiant_blade' ? (15 + attrs.con * 0.8 + attrs.int * 0.7) :
        skill.id === 'shadow_ambush' ? (16 + attrs.per * 1.45 + attrs.str * 0.3) :
        skill.id === 'poisoned_blade' ? (15 + attrs.per * 1.25) :
        skill.id === 'piercing_shot' ? (15 + attrs.per * 1.25 + attrs.str * 0.65) :
        skill.id === 'shieldbreaker_arrow' ? (12 + attrs.per * 0.9 + attrs.str * 0.45) :
        skill.id === 'mamonite_strike' ? (12 + attrs.per * 1.25 + attrs.str * 0.25) * 1.38 :
        skill.id === 'arcane_lance' ? (17 + attrs.int * 1.5 + attrs.per * 0.2) * 1.1 :
        skill.id === 'ethereal_collapse' ? (16 + attrs.int * 1.35) * 1.1 :
        skill.id === 'elemental_storm' ? (16 + attrs.int * 1.35 + attrs.per * 0.2) :
        skill.id === 'war_spellblade' ? (16 + attrs.int * 1.2 + attrs.str * 0.6) :
        (18 + attrs.int * 1.3 + attrs.str * 0.65);

      const armorPen = skill.id === 'piercing_shot' ? 0.25 : 0;
      const rawScaled = rawBase * skillLevelScale * skillPowerMult * exhaustMult * vulnMult * critMult;
      bossDamage = applyDamageProfile(rawScaled, skill.damageProfile, bossMods, armorPen);

      const staScale =
        skill.id === 'bulwark_impact' ? 0.4 :
        skill.id === 'steel_charge' || skill.id === 'holy_strike' ? 0.6 :
        skill.id === 'piercing_shot' ? 0.7 :
        skill.id === 'elemental_storm' || skill.id === 'war_spellblade' ? 0.85 :
        skill.id === 'runic_slash' || skill.id === 'arcane_lance' ? 0.9 :
        1.0;

      if (skill.id === 'shadow_ambush' || skill.id === 'mamonite_strike') {
        const dodgeChance = skill.id === 'shadow_ambush' ? 0.55 : 0.38;
        dodged = Math.random() < dodgeChance;
      }
      staminaLost = dodged ? 0 : computeStaminaLoss(bossAttack, attrs, nextStats, bossMods, staScale, deckBonuses);
      nextStats.hp = Math.max(0, nextStats.hp - staminaLost);
      nextStats.critGuarantee = false;
      if (skill.id === 'shatter_armor') {
        appliedBossVulnerable = true;
        assistPoints = Math.round(55 * skillLevelScale * skillPowerMult);
      } else if (['rupture_seal', 'bulwark_impact', 'judgment_hammer', 'poisoned_blade', 'shieldbreaker_arrow', 'ethereal_collapse'].includes(skill.id)) {
        assistPoints = Math.round(50 * skillLevelScale * skillPowerMult);
      }
      break;
    }

    case 'advanced_training_fury':
    case 'iron_discipline':
    case 'blade_of_discipline':
    case 'hunters_focus': {
      nextStats.critGuarantee = true;
      if (skill.id === 'iron_discipline') nextStats.guardCharges = Math.max(nextStats.guardCharges ?? 0, 2);
      break;
    }

    case 'unyielding_aegis': {
      nextStats.guardCharges = 3;
      break;
    }

    case 'cloak_of_shadows':
    case 'smugglers_route': {
      nextStats.shadowCharges = 3;
      break;
    }

    case 'supreme_overcharge':
    case 'power_trance':
    case 'elemental_attunement':
    case 'arcane_fortress': {
      if (skill.id === 'arcane_fortress') nextStats.guardCharges = Math.max(nextStats.guardCharges ?? 0, 2);
      break;
    }

    case 'iron_refuge':
    case 'sanctuary_of_light':
    case 'sacred_oath': {
      const amount = Math.min(260, Math.max(1, Math.round((18 + attrs.con * 1.05) * healerHealPassive * skillPowerMult)));
      healedHp = Math.min(nextStats.max_hp - nextStats.hp, amount);
      nextStats.hp += healedHp;
      groupHealAmount = amount;
      assistPoints = Math.round((50 + attrs.con * 0.6) * skillLevelScale * skillPowerMult);
      gainedGold = 12;
      nextStats.gold += gainedGold;
      break;
    }

    case 'thunder_chains': {
      const amount = Math.min(20, Math.max(10, Math.round(11 + attrs.int * 0.1)));
      groupManaAmount = amount;
      assistPoints = Math.round((65 + attrs.int * 0.4) * skillLevelScale * skillPowerMult);
      gainedGold = 12;
      nextStats.gold += gainedGold;
      break;
    }

    case 'carnage_howl':
    case 'war_banner':
    case 'song_of_blades':
    case 'ktz_fortress':
    case 'inspiration_aura':
    case 'banner_of_valor':
    case 'shadow_signal':
    case 'target_locked':
    case 'shared_treasure': {
      assistPoints = Math.round(55 * skillLevelScale * skillPowerMult);
      gainedGold = 14;
      nextStats.gold += gainedGold;
      break;
    }

    case 'legendary_loot': {
      const lootLevelMult = 1 + Math.min(0.65, Math.max(0, stats.level - 1) * 0.015);
      gainedGold = Math.min(
        90,
        Math.max(1, Math.round((18 + attrs.per * 0.85) * lootLevelMult * skillPowerMult * exhaustMult))
      );
      nextStats.gold += gainedGold;
      assistPoints = Math.round(30 * skillLevelScale * skillPowerMult);
      bonusDropRoll = true;
      break;
    }
  }

  if (bossDamage > 0) {
    const skillMult = 1 + ((deckBonuses?.skillDamagePct ?? 0) + (deckBonuses?.bossDamagePct ?? 0)) / 100;
    bossDamage = Math.max(1, Math.round(bossDamage * skillMult));
    nextStats.shadowCharges = Math.max(0, (nextStats.shadowCharges ?? 0) - 1);
  }
  if (staminaLost > 0) {
    nextStats.guardCharges = Math.max(0, (nextStats.guardCharges ?? 0) - 1);
  }
  if (assistPoints > 0 && (deckBonuses?.assistPct ?? 0) > 0) {
    assistPoints = Math.round(assistPoints * (1 + (deckBonuses?.assistPct ?? 0) / 100));
  }

  return {
    ok: true,
    nextStats,
    bossDamage,
    assistPoints,
    healedHp,
    gainedGold,
    staminaLost,
    dodged,
    bonusDropRoll,
    groupHealAmount,
    groupManaAmount,
    groupBuffDelta,
    appliedBossVulnerable,
    appliedBossWeakened,
  };
}

export interface SkillPreview {
  mpCost: number;
  badges: string[];
}

/**
 * Prévia determinística com números reais calculados para exibir no card de cada Skill antes de conjurar.
 */
export function previewClassSkill(
  stats: PlayerStats,
  skill: ClassSkill,
  attrs: Attributes,
  bossAttack = 12,
  bossMods?: BossCombatModifiers,
  deckBonuses?: DeckBonusSummary,
  effortCharges = 0
): SkillPreview {
  const mpCost = computeEffectiveSkillMpCost(skill.mpCost, attrs.int);
  const skillLevelScale = computeSkillLevelScale(stats.level);
  const skillPowerMult = computeIntSkillPowerMult(attrs.int, stats.heroClass);
  const family = getClassFamily(stats.heroClass);
  const healerHealPassive = family === 'healer' ? 1.15 : 1.0;
  const vulnMult = bossMods?.vulnerable ? 1.2 : 1.0;
  const hasArcaneOvercharge =
    (skill.id === 'arcane_bolt' || skill.id === 'arcane_lance') &&
    hasStatusEffect(stats, 'arcane_overcharge');
  const exhaustMult = stats.hp <= 0 && !stats.critGuarantee && !hasArcaneOvercharge ? 0.7 : 1.0;
  const deckSkillMult = 1 + ((deckBonuses?.skillDamagePct ?? 0) + (deckBonuses?.bossDamagePct ?? 0)) / 100;
  const deckAssistMult = 1 + (deckBonuses?.assistPct ?? 0) / 100;
  const specAssistMult =
    stats.heroClass === 'knight' || stats.heroClass === 'herald' || stats.heroClass === 'elementalist'
      ? 1.2
      : 1.0;
  const classDef = getClassDefinition(stats.heroClass);
  const hybridTaxMult = classDef.isHybrid ? 0.96 : 1.0;
  const critInfo = computeCritBreakdown(stats.heroClass, attrs, stats, deckBonuses);
  const critChancePct = Math.round(critInfo.critChance * 100);
  const critMult =
    (stats.critGuarantee
      ? family === 'warrior'
        ? 1.9
        : 1.75
      : family === 'warrior'
        ? 1.65
        : 1.5) + critInfo.bossCritDamageBonus;

  const calcDmg = (base: number, armorPenPct = 0, profileOverride = skill.damageProfile) => {
    const rawNormal = Math.max(
      1,
      Math.round(
        Math.max(1, Math.round(base * hybridTaxMult * skillLevelScale * skillPowerMult * exhaustMult * vulnMult)) *
          deckSkillMult
      )
    );
    const rawCrit = Math.max(
      1,
      Math.round(
        Math.max(
          1,
          Math.round(base * hybridTaxMult * skillLevelScale * skillPowerMult * exhaustMult * vulnMult * critMult)
        ) * deckSkillMult
      )
    );
    return {
      normal: applyDamageProfile(rawNormal, profileOverride, bossMods, armorPenPct),
      crit: applyDamageProfile(rawCrit, profileOverride, bossMods, armorPenPct),
    };
  };

  switch (skill.id) {
    case 'improvised_strike': {
      const d = calcDmg(8 + attrs.str * 0.6 + attrs.int * 0.3);
      const loss = computeStaminaLoss(bossAttack, attrs, stats, bossMods, 0.9, deckBonuses);
      return {
        mpCost,
        badges: [`⚔️ ${d.normal} dano (Crít ${critChancePct}%: ${d.crit})`, `🩸 -${loss} STA`],
      };
    }
    case 'quick_breath': {
      const heal = Math.round((10 + attrs.con * 0.6) * skillPowerMult * healerHealPassive);
      return { mpCost, badges: [`💚 +${heal} STA`] };
    }
    case 'shield_bash': {
      const d = calcDmg(12 + attrs.con * 1.05 + attrs.str * 0.45);
      const loss = computeStaminaLoss(bossAttack, attrs, stats, bossMods, 0.5, deckBonuses);
      return {
        mpCost,
        badges: [`⚔️ ${d.normal} dano (Crít ${critChancePct}%: ${d.crit})`, `🛡️ -${loss} STA (-50%)`],
      };
    }
    case 'guild_wall': {
      const heal = Math.min(240, Math.max(1, Math.round((16 + attrs.con * 1.0) * healerHealPassive * skillPowerMult)));
      const assist = Math.round((45 + attrs.con * 0.6) * skillLevelScale * skillPowerMult * deckAssistMult);
      return { mpCost, badges: [`💚 +${heal} STA KTZ`, `🤝 +${assist} Assist`, `🪙 +12 GP`] };
    }
    case 'defensive_stance': {
      const assistPerHit = Math.round((18 + attrs.con * 0.35) * skillLevelScale);
      return { mpCost, badges: [`🛡️ 3x -50% STA`, `🤝 +${assistPerHit} Assist/ação`] };
    }
    case 'guild_bastion': {
      const bonus = Math.max(8, Math.round(attrs.con * 0.15));
      const assist = Math.round(50 * skillLevelScale * skillPowerMult * deckAssistMult);
      return { mpCost, badges: [`🛡️ +${bonus} CON KTZ (cap +25)`, `🤝 +${assist} Assist`, `🪙 +12 GP`] };
    }
    case 'heavy_slash': {
      const d = calcDmg(15 + attrs.str * 1.35 + attrs.con * 0.25);
      const loss = computeStaminaLoss(bossAttack, attrs, stats, bossMods, 1.0, deckBonuses);
      return {
        mpCost,
        badges: [`⚔️ ${d.normal} dano (Crít ${critChancePct}%: ${d.crit})`, `🩸 -${loss} STA`],
      };
    }
    case 'sure_strike': {
      return {
        mpCost,
        badges: [`🎯 Crítico 1.90x`, `💪 +25% dano no próximo Treino`],
      };
    }
    case 'guard_break': {
      const d = calcDmg(10 + attrs.str * 0.85);
      const loss = computeStaminaLoss(bossAttack, attrs, stats, bossMods, 1.0, deckBonuses);
      const assist = Math.round(45 * skillLevelScale * skillPowerMult * deckAssistMult);
      return {
        mpCost,
        badges: [
          `⚔️ ${d.normal} dano (Crít: ${d.crit})`,
          `💥 Boss +20% dano`,
          `🤝 +${assist} Assist · 🪙 +12 GP`,
          `🩸 -${loss} STA`,
        ],
      };
    }
    case 'war_cry': {
      const bonus = Math.max(8, Math.round(attrs.str * 0.15));
      const assist = Math.round(50 * skillLevelScale * skillPowerMult * deckAssistMult);
      return { mpCost, badges: [`🔥 +${bonus} STR KTZ (cap +25)`, `🤝 +${assist} Assist`, `🪙 +12 GP`] };
    }
    case 'agile_dash': {
      const d = calcDmg(12 + attrs.per * 1.2 + attrs.str * 0.25);
      const loss = computeStaminaLoss(bossAttack, attrs, stats, bossMods, 1.0, deckBonuses);
      return {
        mpCost,
        badges: [`⚔️ ${d.normal} dano (Crít ${critChancePct}%: ${d.crit})`, `💨 50% Esquiva (ou -${loss} STA)`],
      };
    }
    case 'opportunist_loot': {
      const lootLevelMult = 1 + Math.min(0.6, Math.max(0, stats.level - 1) * 0.015);
      const gold = Math.min(80, Math.max(1, Math.round((14 + attrs.per * 0.75) * lootLevelMult * skillPowerMult * exhaustMult)));
      const dropPct = Math.round(computeDropChance(attrs.per, deckBonuses?.dropChancePct ?? 0) * 100);
      const assist = Math.round(25 * skillLevelScale * skillPowerMult * deckAssistMult);
      return { mpCost, badges: [`🪙 +${gold} GP`, `🎁 ${dropPct}% Drop`, `🤝 +${assist} Assist`] };
    }
    case 'shadow_steps': {
      return { mpCost, badges: [`🌑 3x +20% Crít`, `🛡️ -40% STA`, `🪙 +15% Ouro`] };
    }
    case 'mark_prey': {
      const bonus = Math.max(8, Math.round(attrs.per * 0.15));
      const assist = Math.round(50 * skillLevelScale * skillPowerMult * deckAssistMult);
      return { mpCost, badges: [`🎯 +${bonus} PER KTZ (cap +25)`, `🤝 +${assist} Assist`, `🪙 +15 GP`] };
    }
    case 'arcane_bolt': {
      const overMult = hasArcaneOvercharge ? 1.35 : 1.0;
      const d = calcDmg((14 + attrs.int * 1.25 + attrs.per * 0.2) * overMult);
      const loss = computeStaminaLoss(bossAttack, attrs, stats, bossMods, 0.9, deckBonuses);
      return {
        mpCost,
        badges: [`⚡ ${d.normal} dano (Crít ${critChancePct}%: ${d.crit})`, `🩸 -${loss} STA (-10%)`],
      };
    }
    case 'arcane_overcharge': {
      const pct = computeArcaneOverchargePct(attrs.int);
      return { mpCost, badges: [`📚 +${pct}% dano no próximo Estudo`, `⚡ +35% no Raio Arcano`, `✨ Ignora Exaustão`] };
    }
    case 'ethereal_wave': {
      const mana = Math.min(18, Math.max(8, Math.round(10 + attrs.int * 0.1)));
      const assist = Math.round((50 + attrs.int * 0.4) * skillLevelScale * skillPowerMult * deckAssistMult);
      return { mpCost, badges: [`💙 +${mana} MP Aliados`, `🤝 +${assist} Assist`, `🪙 +10 GP`] };
    }
    case 'curse_weakness': {
      const assist = Math.round(55 * skillLevelScale * skillPowerMult * deckAssistMult);
      return { mpCost, badges: [`🌀 Boss -25% Ataque`, `🤝 +${assist} Assist`, `🪙 +12 GP`] };
    }

    // =========================================================================
    // TIER 2 — ESPADACHIM
    // =========================================================================
    case 'brutal_cleave': {
      const furyStacks = (stats.statusEffects ?? []).find((e) => e.id === 'berserker_fury')?.stacks ?? 0;
      const furyMult = 1 + furyStacks * 0.08;
      const d = calcDmg((19 + attrs.str * 1.55 + attrs.con * 0.2) * furyMult);
      const loss = computeStaminaLoss(bossAttack, attrs, stats, bossMods, 1.0, deckBonuses);
      return { mpCost, badges: [`⚔️ ${d.normal} dano (Crít ${critChancePct}%: ${d.crit})`, `🩸 -${loss} STA`] };
    }
    case 'advanced_training_fury': {
      return { mpCost, badges: [`🎯 Crítico 1.90x`, `💪 +35% dano no Treino`, `⚡ +1 Carga Esforço`] };
    }
    case 'rend_flesh': {
      const furyStacks = (stats.statusEffects ?? []).find((e) => e.id === 'berserker_fury')?.stacks ?? 0;
      const furyMult = 1 + furyStacks * 0.08;
      const hasTrue = effortCharges >= 2;
      const profile = hasTrue ? { physical: 0.6, trueDmg: 0.4 } : { physical: 1.0 };
      const d = calcDmg((18 + attrs.str * 1.3) * furyMult, 0, profile);
      const loss = computeStaminaLoss(bossAttack, attrs, stats, bossMods, 1.0, deckBonuses);
      const assist = Math.round(45 * skillLevelScale * skillPowerMult * deckAssistMult);
      return {
        mpCost,
        badges: [
          `⚔️ ${d.normal} dano (Crít: ${d.crit})`,
          hasTrue ? `✨ 40% Dano Verdadeiro (2/2 Cargas)` : `🔒 40% Verdadeiro (requer 2 Cargas)`,
          `🤝 +${assist} Assist · 🩸 -${loss} STA`,
        ],
      };
    }
    case 'carnage_howl': {
      const bonus = Math.max(10, Math.round(attrs.str * 0.18));
      const assist = Math.round(55 * skillLevelScale * skillPowerMult * deckAssistMult);
      return { mpCost, badges: [`🔥 +${bonus} STR + 5% Crít KTZ`, `🤝 +${assist} Assist`, `🪙 +12 GP`] };
    }
    case 'steel_charge': {
      const d = calcDmg(16 + attrs.str * 1.1 + attrs.con * 0.65);
      const loss = computeStaminaLoss(bossAttack, attrs, stats, bossMods, 0.6, deckBonuses);
      return { mpCost, badges: [`⚔️ ${d.normal} dano (Crít ${critChancePct}%: ${d.crit})`, `🛡️ -${loss} STA (-40%)`] };
    }
    case 'iron_discipline': {
      return { mpCost, badges: [`🎯 Crítico 1.90x (+20% Treino)`, `🛡️ 2x -40% STA`] };
    }
    case 'shatter_armor': {
      const d = calcDmg(13 + attrs.str * 0.85 + attrs.con * 0.45);
      const loss = computeStaminaLoss(bossAttack, attrs, stats, bossMods, 1.0, deckBonuses);
      const assist = Math.round(65 * skillLevelScale * skillPowerMult * deckAssistMult * specAssistMult);
      return { mpCost, badges: [`⚔️ ${d.normal} dano`, `🔨 -35% ARM · 💥 +20% Dano KTZ`, `🤝 +${assist} Assist · 🩸 -${loss} STA`] };
    }
    case 'war_banner': {
      const dual = Math.min(9, Math.max(6, Math.round(6 + (attrs.str + attrs.con) * 0.03)));
      const assist = Math.round(60 * skillLevelScale * skillPowerMult * deckAssistMult * specAssistMult);
      return { mpCost, badges: [`🚩 +${dual} STR & +${dual} CON KTZ`, `🤝 +${assist} Assist`, `🪙 +12 GP`] };
    }
    case 'runic_slash': {
      const d = calcDmg(16 + attrs.str * 1.05 + attrs.int * 0.75);
      const loss = computeStaminaLoss(bossAttack, attrs, stats, bossMods, 0.9, deckBonuses);
      return { mpCost, badges: [`⚔️ ${d.normal} dano (70/30 · Crít: ${d.crit})`, `🩸 -${loss} STA (-10%)`] };
    }
    case 'blade_of_discipline': {
      return { mpCost, badges: [`💪 Treino: Crít 1.90x +25%`, `📚 Estudo: +30% dano`, `✨ Ressonância Rúnica`] };
    }
    case 'rupture_seal': {
      const d = calcDmg(14 + attrs.str * 0.8 + attrs.int * 0.65);
      const loss = computeStaminaLoss(bossAttack, attrs, stats, bossMods, 1.0, deckBonuses);
      const assist = Math.round(55 * skillLevelScale * skillPowerMult * deckAssistMult);
      return { mpCost, badges: [`⚔️ ${d.normal} dano (70/30)`, `🔮 -35% RM`, `🤝 +${assist} Assist · 🩸 -${loss} STA`] };
    }
    case 'song_of_blades': {
      const strB = Math.min(9, Math.max(6, Math.round(6 + attrs.str * 0.05)));
      const assist = Math.round(55 * skillLevelScale * skillPowerMult * deckAssistMult);
      return { mpCost, badges: [`⚔️ +${strB} STR & +10% Poder Skills KTZ`, `🤝 +${assist} Assist`, `🪙 +12 GP`] };
    }

    // =========================================================================
    // TIER 2 — ESCUDEIRO
    // =========================================================================
    case 'bulwark_impact': {
      const d = calcDmg(15 + attrs.con * 1.25 + attrs.str * 0.45);
      const loss = computeStaminaLoss(bossAttack, attrs, stats, bossMods, 0.4, deckBonuses);
      const assist = Math.round(35 * skillLevelScale * skillPowerMult * deckAssistMult);
      return { mpCost, badges: [`🛡️ ${d.normal} dano (Crít: ${d.crit})`, `🛡️ -${loss} STA (-60%)`, `🤝 +${assist} Assist`] };
    }
    case 'unyielding_aegis': {
      const assistPerHit = Math.round((24 + attrs.con * 0.4) * skillLevelScale);
      return { mpCost, badges: [`🛡️ 3x -60% STA · 💚 +8 STA/ação`, `🤝 +${assistPerHit} Assist/ação`] };
    }
    case 'iron_refuge': {
      const heal = Math.min(280, Math.max(1, Math.round((22 + attrs.con * 1.2) * healerHealPassive * skillPowerMult)));
      const assist = Math.round((55 + attrs.con * 0.65) * skillLevelScale * skillPowerMult * deckAssistMult);
      return { mpCost, badges: [`💚 +${heal} STA KTZ`, `🛡️ 1x -25% STA KTZ`, `🤝 +${assist} Assist · 🪙 +12 GP`] };
    }
    case 'ktz_fortress': {
      const bonus = Math.max(10, Math.round(attrs.con * 0.18));
      const assist = Math.round(60 * skillLevelScale * skillPowerMult * deckAssistMult);
      return { mpCost, badges: [`🛡️ +${bonus} CON KTZ (cap +25)`, `🤝 +${assist} Assist`, `🪙 +12 GP`] };
    }
    case 'luminous_judgment': {
      const d = calcDmg(14 + attrs.con * 0.95 + attrs.int * 0.85);
      const loss = computeStaminaLoss(bossAttack, attrs, stats, bossMods, 0.55, deckBonuses);
      return { mpCost, badges: [`✨ ${d.normal} dano Mágico (Crít: ${d.crit})`, `🛡️ -${loss} STA (-45%)`] };
    }
    case 'light_meditation': {
      return { mpCost, badges: [`📚 Estudo: -50% STA · +20% dano`, `💚 Cura +15 STA KTZ ao concluir`] };
    }
    case 'restoring_light': {
      const heal = Math.min(300, Math.max(1, Math.round((28 + attrs.con * 1.15 + attrs.int * 0.65) * healerHealPassive * skillPowerMult)));
      const assist = Math.round((65 + attrs.con * 0.65) * skillLevelScale * skillPowerMult * deckAssistMult);
      return { mpCost, badges: [`💚 +${heal} STA KTZ (+20 Exaustos)`, `🤝 +${assist} Assist`, `🪙 +12 GP`] };
    }
    case 'guild_sanctuary': {
      const conB = Math.min(9, Math.max(6, Math.round(6 + attrs.con * 0.05)));
      const assist = Math.round(60 * skillLevelScale * skillPowerMult * deckAssistMult);
      return { mpCost, badges: [`🛡️ +${conB} CON & 💙 +8 MP KTZ`, `🤝 +${assist} Assist`, `🪙 +12 GP`] };
    }
    case 'verdict_hammer': {
      const d = calcDmg(15 + attrs.con * 0.95 + attrs.str * 0.75);
      const loss = computeStaminaLoss(bossAttack, attrs, stats, bossMods, 0.55, deckBonuses);
      return { mpCost, badges: [`🔨 ${d.normal} dano (60/40 · Crít: ${d.crit})`, `🛡️ -${loss} STA (-45%)`] };
    }
    case 'anvil_vow': {
      return { mpCost, badges: [`🎯 Crítico 1.75x (+25% Treino)`, `🛡️ 2x -50% STA`] };
    }
    case 'redemption_flame': {
      const heal = Math.min(260, Math.max(1, Math.round((20 + attrs.con * 1.0) * healerHealPassive * skillPowerMult)));
      const assist = Math.round((55 + attrs.con * 0.55) * skillLevelScale * skillPowerMult * deckAssistMult);
      return { mpCost, badges: [`💚 +${heal} STA KTZ (+15 <30%)`, `🤝 +${assist} Assist`, `🪙 +12 GP`] };
    }
    case 'templar_oath': {
      const conB = Math.min(9, Math.max(6, Math.round(6 + attrs.con * 0.05)));
      const assist = Math.round(60 * skillLevelScale * skillPowerMult * deckAssistMult);
      return { mpCost, badges: [`🛡️ +${conB} CON & -15% STA Aura KTZ`, `🤝 +${assist} Assist`, `🪙 +12 GP`] };
    }
    case 'impact_chord': {
      const d = calcDmg(14 + attrs.con * 0.95 + attrs.per * 0.7);
      const loss = computeStaminaLoss(bossAttack, attrs, stats, bossMods, 0.55, deckBonuses);
      return { mpCost, badges: [`🎵 ${d.normal} dano (60/40 · Crít: ${d.crit})`, `🛡️ -${loss} STA (-45%)`] };
    }
    case 'discipline_march': {
      return { mpCost, badges: [`🛡️ 3x -45% STA`, `🪙 +15% Ouro`, `🤝 Assist/ação`] };
    }
    case 'rallying_hymn': {
      const heal = Math.min(250, Math.max(1, Math.round((18 + attrs.con * 0.95) * healerHealPassive * skillPowerMult)));
      const goldBonus = Math.min(30, Math.round(8 + attrs.per * 0.25));
      const assist = Math.round((55 + attrs.con * 0.55) * skillLevelScale * skillPowerMult * deckAssistMult * specAssistMult);
      return { mpCost, badges: [`💚 +${heal} STA KTZ`, `🪙 +${goldBonus} GP & Drop`, `🤝 +${assist} Assist`] };
    }
    case 'victory_symphony': {
      const dual = Math.min(9, Math.max(6, Math.round(6 + (attrs.con + attrs.per) * 0.03)));
      const assist = Math.round(65 * skillLevelScale * skillPowerMult * deckAssistMult * specAssistMult);
      return { mpCost, badges: [`🎺 +${dual} CON & +${dual} PER KTZ`, `💥 Boss +20% dano`, `🤝 +${assist} Assist`] };
    }

    // =========================================================================
    // TIER 2 — BATEDOR
    // =========================================================================
    case 'shadow_cut': {
      const d = calcDmg(16 + attrs.per * 1.45 + attrs.str * 0.35);
      const loss = computeStaminaLoss(bossAttack, attrs, stats, bossMods, 1.0, deckBonuses);
      return { mpCost, badges: [`🗡️ ${d.normal} dano (Crít ${critChancePct}%: ${d.crit})`, `💨 60% Esquiva (ou -${loss} STA)`] };
    }
    case 'cloak_of_shadows': {
      return { mpCost, badges: [`🌑 3x +25% Crít · -50% STA`, `🪙 +15% Ouro`, `⚡ +1 Carga Esforço/ação`] };
    }
    case 'poisoned_blade': {
      const hasTrue = effortCharges >= 2;
      const profile = hasTrue ? { physical: 0.5, trueDmg: 0.5 } : { physical: 1.0 };
      const d = calcDmg(15 + attrs.per * 1.25, 0, profile);
      const assist = Math.round(45 * skillLevelScale * skillPowerMult * deckAssistMult);
      return {
        mpCost,
        badges: [
          `🗡️ ${d.normal} dano (Crít: ${d.crit})`,
          hasTrue ? `✨ 50% Dano Verdadeiro (2/2 Cargas)` : `🔒 50% Verdadeiro (2 Cargas)`,
          `👁️ Boss 25% Erro · 🤝 +${assist} Assist`,
        ],
      };
    }
    case 'shadow_signal': {
      const bonus = Math.max(10, Math.round(attrs.per * 0.18));
      const assist = Math.round(55 * skillLevelScale * skillPowerMult * deckAssistMult);
      return { mpCost, badges: [`🎯 +${bonus} PER & +10% Esquiva KTZ`, `🤝 +${assist} Assist`, `🪙 +15 GP`] };
    }
    case 'piercing_shot': {
      const d = calcDmg(15 + attrs.per * 1.25 + attrs.str * 0.65, 0.25);
      const loss = computeStaminaLoss(bossAttack, attrs, stats, bossMods, 0.7, deckBonuses);
      return { mpCost, badges: [`🏹 ${d.normal} dano (Fura 25% ARM · Crít: ${d.crit})`, `🛡️ -${loss} STA (-30%)`] };
    }
    case 'hunters_focus': {
      return { mpCost, badges: [`🎯 2x +25% Crít · +20% Dano`, `🛡️ -40% STA · 🪙 +15% Ouro`] };
    }
    case 'shieldbreaker_arrow': {
      const d = calcDmg(12 + attrs.per * 0.9 + attrs.str * 0.45);
      const loss = computeStaminaLoss(bossAttack, attrs, stats, bossMods, 1.0, deckBonuses);
      const assist = Math.round(55 * skillLevelScale * skillPowerMult * deckAssistMult);
      return { mpCost, badges: [`🏹 ${d.normal} dano`, `🔨 -35% ARM`, `🤝 +${assist} Assist · 🪙 +15 GP · 🩸 -${loss} STA`] };
    }
    case 'target_locked': {
      const dual = Math.min(9, Math.max(6, Math.round(6 + (attrs.per + attrs.str) * 0.03)));
      const assist = Math.round(60 * skillLevelScale * skillPowerMult * deckAssistMult);
      return { mpCost, badges: [`🎯 +${dual} PER & +${dual} STR KTZ`, `💥 Boss +20% dano`, `🤝 +${assist} Assist`] };
    }
    case 'mamonite_strike': {
      const goldCost = computeMamoniteGoldCost(stats.level);
      const d = calcDmg((12 + attrs.per * 1.25 + attrs.str * 0.25) * 1.38);
      const loss = computeStaminaLoss(bossAttack, attrs, stats, bossMods, 1.0, deckBonuses);
      return { mpCost, badges: [`💰 Custo: ${goldCost} GP`, `⚔️ ${d.normal} dano (Crít: ${d.crit})`, `💨 38% Esquiva (ou -${loss} STA)`] };
    }
    case 'smugglers_route': {
      return { mpCost, badges: [`🪙 3x +30% Ouro`, `🎯 +15% Crít`, `🛡️ -40% STA`] };
    }
    case 'legendary_loot': {
      const lootLevelMult = 1 + Math.min(0.65, Math.max(0, stats.level - 1) * 0.015);
      const gold = Math.min(90, Math.max(1, Math.round((18 + attrs.per * 0.85) * lootLevelMult * skillPowerMult * exhaustMult)));
      const dropPct = Math.round(computeDropChance(attrs.per, deckBonuses?.dropChancePct ?? 0) * 100);
      const assist = Math.round(30 * skillLevelScale * skillPowerMult * deckAssistMult);
      return { mpCost, badges: [`🪙 +${gold} GP`, `🎁 ${dropPct}% Drop · 25% Frag.`, `🤝 +${assist} Assist`] };
    }
    case 'shared_treasure': {
      const bonus = Math.max(10, Math.round(attrs.per * 0.18));
      const assist = Math.round(55 * skillLevelScale * skillPowerMult * deckAssistMult);
      return { mpCost, badges: [`🪙 +${bonus} PER & +15% Ouro KTZ`, `🤝 +${assist} Assist`] };
    }

    // =========================================================================
    // TIER 2 — NOVIÇO ARCANO
    // =========================================================================
    case 'arcane_lance': {
      const overMult = hasArcaneOvercharge ? 1.45 : 1.0;
      const d = calcDmg((17 + attrs.int * 1.5 + attrs.per * 0.2) * 1.1 * overMult);
      const loss = computeStaminaLoss(bossAttack, attrs, stats, bossMods, 0.9, deckBonuses);
      return { mpCost, badges: [`⚡ ${d.normal} dano Mágico (Crít: ${d.crit})`, `🩸 -${loss} STA (-10%)`] };
    }
    case 'supreme_overcharge': {
      const pct = Math.min(60, computeArcaneOverchargePct(attrs.int) + 10);
      return { mpCost, badges: [`📚 +${pct}% dano no próximo Estudo`, `⚡ +45% na Lança Arcana`, `✨ Ignora Exaustão`] };
    }
    case 'ethereal_collapse': {
      const hasTrue = effortCharges >= 2;
      const profile = hasTrue ? { magic: 0.6, trueDmg: 0.4 } : { magic: 1.0 };
      const d = calcDmg((16 + attrs.int * 1.35) * 1.1, 0, profile);
      const loss = computeStaminaLoss(bossAttack, attrs, stats, bossMods, 1.0, deckBonuses);
      const assist = Math.round(50 * skillLevelScale * skillPowerMult * deckAssistMult);
      return {
        mpCost,
        badges: [
          `🔮 ${d.normal} dano (Crít: ${d.crit})`,
          hasTrue ? `✨ 40% Dano Verdadeiro (2/2 Cargas)` : `🔒 40% Verdadeiro (2 Cargas)`,
          `🔮 -35% RM · 🤝 +${assist} Assist · 🩸 -${loss} STA`,
        ],
      };
    }
    case 'power_trance': {
      return { mpCost, badges: [`✨ 3x +15% Dano Mágico Aditivo`, `🎯 +10% Crítico`] };
    }
    case 'elemental_storm': {
      const d = calcDmg(16 + attrs.int * 1.35 + attrs.per * 0.2);
      const loss = computeStaminaLoss(bossAttack, attrs, stats, bossMods, 0.85, deckBonuses);
      return { mpCost, badges: [`🌪️ ${d.normal} dano Mágico (Crít: ${d.crit})`, `🩸 -${loss} STA (-15%)`] };
    }
    case 'elemental_attunement': {
      return { mpCost, badges: [`📚 Estudo: +30% dano · Ignora Exaustão`, `👁️ Aplica Boss 30% Erro ao concluir`] };
    }
    case 'thunder_chains': {
      const assist = Math.round((65 + attrs.int * 0.4) * skillLevelScale * skillPowerMult * deckAssistMult * specAssistMult);
      return { mpCost, badges: [`⚡ Paralisa Boss (3 ações)`, `💙 +10 MP Aliados`, `🤝 +${assist} Assist · 🪙 +10 GP`] };
    }
    case 'frost_plague': {
      const assist = Math.round(65 * skillLevelScale * skillPowerMult * deckAssistMult * specAssistMult);
      return { mpCost, badges: [`🌀 Boss -25% Ataque`, `🔮 -35% RM`, `🤝 +${assist} Assist · 🪙 +12 GP`] };
    }
    case 'arcane_thunder_strike': {
      const d = calcDmg(16 + attrs.int * 1.05 + attrs.str * 0.75);
      const loss = computeStaminaLoss(bossAttack, attrs, stats, bossMods, 0.75, deckBonuses);
      return { mpCost, badges: [`⚡ ${d.normal} dano (30/70 · Crít: ${d.crit})`, `🛡️ -${loss} STA (-25%)`] };
    }
    case 'battle_enchantment': {
      return { mpCost, badges: [`🛡️ 3x -40% STA (Égide)`, `📚/💪 +25% dano Estudo/Treino`] };
    }
    case 'war_siphon': {
      const d = calcDmg(14 + attrs.int * 0.9 + attrs.str * 0.65);
      const heal = Math.max(8, Math.round(stats.max_hp * 0.12));
      const assist = Math.round(40 * skillLevelScale * skillPowerMult * deckAssistMult);
      return { mpCost, badges: [`⚡ ${d.normal} dano (30/70)`, `💚 +${heal} STA própria`, `🤝 +${assist} Assist`] };
    }
    case 'battle_rupture': {
      const assist = Math.round(60 * skillLevelScale * skillPowerMult * deckAssistMult);
      return { mpCost, badges: [`💥 Quebra Híbrida (-20% ARM & -20% RM)`, `🤝 +${assist} Assist`, `🪙 +12 GP`] };
    }
    default:
      return { mpCost, badges: [] };
  }
}
