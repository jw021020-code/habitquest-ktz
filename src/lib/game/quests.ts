import { StudyEntry } from '@/components/StudyLogCard';
import { WorkoutEntry } from '@/components/WorkoutLogCard';
import { getCardioEquivalentKm } from './cardio';
import { getQuestScale } from './formulas';

export type QuestCycle = 'daily' | 'weekly' | 'monthly';
export type QuestPillar = 'study_hours' | 'questions' | 'run_km' | 'workout';

export interface QuestReward {
  xp: number;
  gold: number;
  eggOrPotionChance?: number; // 0..1 (Diária: 0.25)
  guaranteedEggOrPotion?: boolean; // Semanal: true
  eggs?: number; // Mensal: 1
  potions?: number; // Mensal: 1
}

export interface QuestDefinition {
  id: string;
  cycle: QuestCycle;
  pillar: QuestPillar;
  title: string;
  description: string;
  icon: string;
  /** Meta numérica na unidade da métrica (minutos para estudo, unid para questões/treinos, km para corrida) */
  target: number;
  /** Unidade de exibição */
  unit: 'horas' | 'questões' | 'km' | 'treinos';
  reward: QuestReward;
}

export type MonthlyChestTier = 1 | 2 | 3 | 4;

export interface PendingMonthlyChest {
  monthKey: string;
  tier: MonthlyChestTier;
}

export interface MonthlyChestSpec {
  tier: MonthlyChestTier;
  name: string;
  rarityLabel: string;
  xp: number;
  gold: number;
  eggs: number;
  potions: number;
  equipDesc: string;
  borderClass: string;
  textClass: string;
}

export const MONTHLY_CHEST_TIERS: Record<MonthlyChestTier, MonthlyChestSpec> = {
  1: {
    tier: 1,
    name: 'Baú Incomum',
    rarityLabel: 'Incomum',
    xp: 250,
    gold: 220,
    eggs: 1,
    potions: 1,
    equipDesc: 'Equipamento Incomum (65%) ou Raro (35%)',
    borderClass: 'border-[#24cc8f]/70',
    textClass: 'text-[#24cc8f]',
  },
  2: {
    tier: 2,
    name: 'Baú Raro',
    rarityLabel: 'Raro',
    xp: 400,
    gold: 350,
    eggs: 2,
    potions: 2,
    equipDesc: 'Equipamento Raro (65%), Épico (30%) ou Lendário (5%)',
    borderClass: 'border-[#50b5e9]/80',
    textClass: 'text-[#50b5e9]',
  },
  3: {
    tier: 3,
    name: 'Baú Épico',
    rarityLabel: 'Épico',
    xp: 520,
    gold: 450,
    eggs: 2,
    potions: 2,
    equipDesc: 'Equipamento Épico (80%) ou Lendário (20%)',
    borderClass: 'border-[#925cf3]',
    textClass: 'text-[#d6c7ff]',
  },
  4: {
    tier: 4,
    name: 'Baú Lendário',
    rarityLabel: 'Lendário',
    xp: 650,
    gold: 600,
    eggs: 3,
    potions: 3,
    equipDesc: '1 Equipamento Lendário 100% Garantido',
    borderClass: 'border-[#ffbe5d]',
    textClass: 'text-[#ffbe5d]',
  },
};

export interface QuestsState {
  dailyKey: string;
  dailyQuestIds: string[];
  dailyClaimedIds: string[];
  recentDailyQuestIds?: string[];
  weeklyKey: string;
  weeklyQuestIds: string[];
  weeklyClaimedIds: string[];
  monthlyKey: string;
  monthlyClaimedIds: string[];
  monthlyBonusClaimed: boolean;
  pendingMonthlyChest?: PendingMonthlyChest | null;
  pendingMonthlyChests?: PendingMonthlyChest[];
  totalQuestsCompleted: number;
}

export function normalizePendingMonthlyChests(
  state?: Pick<QuestsState, 'pendingMonthlyChest' | 'pendingMonthlyChests'> | null
): PendingMonthlyChest[] {
  if (!state) return [];
  const map = new Map<string, PendingMonthlyChest>();
  if (Array.isArray(state.pendingMonthlyChests)) {
    for (const c of state.pendingMonthlyChests) {
      if (c && c.monthKey) {
        map.set(c.monthKey, {
          monthKey: c.monthKey,
          tier: Math.min(4, Math.max(1, c.tier)) as MonthlyChestTier,
        });
      }
    }
  }
  if (state.pendingMonthlyChest && state.pendingMonthlyChest.monthKey) {
    const c = state.pendingMonthlyChest;
    if (!map.has(c.monthKey)) {
      map.set(c.monthKey, {
        monthKey: c.monthKey,
        tier: Math.min(4, Math.max(1, c.tier)) as MonthlyChestTier,
      });
    }
  }
  return Array.from(map.values()).sort((a, b) => a.monthKey.localeCompare(b.monthKey));
}

export interface PeriodTotals {
  studyMinutes: number;
  questionsDone: number;
  runKm: number;
  workoutsCount: number;
}

export interface QuestProgressItem {
  def: QuestDefinition;
  scaledXp: number;
  current: number;
  target: number;
  pct: number;
  completed: boolean;
  claimed: boolean;
  displayCurrent: string;
  displayTarget: string;
}

export function getQuestXpForLevel(baseXp: number, level = 1): number {
  return Math.max(1, Math.round(baseXp * getQuestScale(level)));
}

export const DAILY_QUESTS_POOL: QuestDefinition[] = [
  {
    id: 'daily_study_hours',
    cycle: 'daily',
    pillar: 'study_hours',
    title: 'Ritmo de Estudos: Horas Líquidas',
    description: 'Acumule 3 horas (180 min) de estudo teórico hoje.',
    icon: '📚',
    target: 180,
    unit: 'horas',
    reward: { xp: 80, gold: 45, eggOrPotionChance: 0.25 },
  },
  {
    id: 'daily_questions',
    cycle: 'daily',
    pillar: 'questions',
    title: 'Bateria Diária de Questões',
    description: 'Resolva 50 questões de estudo hoje.',
    icon: '✍️',
    target: 50,
    unit: 'questões',
    reward: { xp: 80, gold: 45, eggOrPotionChance: 0.25 },
  },
  {
    id: 'daily_run_km',
    cycle: 'daily',
    pillar: 'run_km',
    title: 'Fôlego do Dia: Cárdio',
    description: 'Acumule 3 km eq. no cárdio hoje (Corrida/Caminhada por Pace, Bike ou HIIT).',
    icon: '🏃',
    target: 3,
    unit: 'km',
    reward: { xp: 80, gold: 45, eggOrPotionChance: 0.25 },
  },
  {
    id: 'daily_workout',
    cycle: 'daily',
    pillar: 'workout',
    title: 'Treinamento Muscular (Diária)',
    description: 'Realize 1 treino muscular hoje.',
    icon: '💪',
    target: 1,
    unit: 'treinos',
    reward: { xp: 80, gold: 45, eggOrPotionChance: 0.25 },
  },
];

export const WEEKLY_QUESTS_POOL: QuestDefinition[] = [
  {
    id: 'weekly_study_hours',
    cycle: 'weekly',
    pillar: 'study_hours',
    title: 'Carga Horária Consistente (Semanal)',
    description: 'Acumule 20 horas (1.200 min) de estudo teórico nesta semana.',
    icon: '📚',
    target: 1200,
    unit: 'horas',
    reward: { xp: 250, gold: 180, guaranteedEggOrPotion: true },
  },
  {
    id: 'weekly_questions',
    cycle: 'weekly',
    pillar: 'questions',
    title: 'Maratona de Questões (Semanal)',
    description: 'Resolva 300 questões nesta semana.',
    icon: '✍️',
    target: 300,
    unit: 'questões',
    reward: { xp: 250, gold: 180, guaranteedEggOrPotion: true },
  },
  {
    id: 'weekly_run_km',
    cycle: 'weekly',
    pillar: 'run_km',
    title: 'Resistência no Cárdio (Semanal)',
    description: 'Acumule 15 km eq. no cárdio ao longo desta semana (Corrida, Caminhada, Bike ou HIIT).',
    icon: '🏃',
    target: 15,
    unit: 'km',
    reward: { xp: 250, gold: 180, guaranteedEggOrPotion: true },
  },
  {
    id: 'weekly_workout',
    cycle: 'weekly',
    pillar: 'workout',
    title: 'Treinamento Muscular (Semanal)',
    description: 'Realize 3 treinos musculares nesta semana.',
    icon: '💪',
    target: 3,
    unit: 'treinos',
    reward: { xp: 250, gold: 180, guaranteedEggOrPotion: true },
  },
];

export const MONTHLY_QUESTS_POOL: QuestDefinition[] = [
  {
    id: 'monthly_study_hours',
    cycle: 'monthly',
    pillar: 'study_hours',
    title: 'Base Teórica Sólida (Mensal)',
    description: 'Acumule 80 horas de estudo teórico no mês.',
    icon: '📚',
    target: 4800,
    unit: 'horas',
    reward: { xp: 600, gold: 500, eggs: 1, potions: 1 },
  },
  {
    id: 'monthly_questions',
    cycle: 'monthly',
    pillar: 'questions',
    title: 'Domínio das Questões (Mensal)',
    description: 'Resolva 1.200 questões no mês.',
    icon: '✍️',
    target: 1200,
    unit: 'questões',
    reward: { xp: 600, gold: 500, eggs: 1, potions: 1 },
  },
  {
    id: 'monthly_run_km',
    cycle: 'monthly',
    pillar: 'run_km',
    title: 'Resistência Aeróbica (Mensal)',
    description: 'Acumule 60 km eq. no cárdio no mês (Corrida, Caminhada, Bike ou HIIT).',
    icon: '🏃',
    target: 60,
    unit: 'km',
    reward: { xp: 600, gold: 500, eggs: 1, potions: 1 },
  },
  {
    id: 'monthly_workout',
    cycle: 'monthly',
    pillar: 'workout',
    title: 'Treinamento Muscular (Mensal)',
    description: 'Realize 12 treinos musculares no mês.',
    icon: '💪',
    target: 12,
    unit: 'treinos',
    reward: { xp: 600, gold: 500, eggs: 1, potions: 1 },
  },
];

const ALL_QUESTS_MAP = new Map<string, QuestDefinition>(
  [...DAILY_QUESTS_POOL, ...WEEKLY_QUESTS_POOL, ...MONTHLY_QUESTS_POOL].map((q) => [q.id, q])
);

export function getQuestById(id: string): QuestDefinition | undefined {
  return ALL_QUESTS_MAP.get(id);
}

/** Retorna YYYY-MM-DD no fuso de Brasília (America/Sao_Paulo). */
export function getDayKey(date: Date = new Date()): string {
  return new Intl.DateTimeFormat('en-CA', {
    timeZone: 'America/Sao_Paulo',
    year: 'numeric',
    month: '2-digit',
    day: '2-digit',
  }).format(date);
}

/** Retorna YYYY-Www (Semana ISO começando na segunda-feira, fuso America/Sao_Paulo). */
export function getWeekKey(date: Date = new Date()): string {
  const dayKey = getDayKey(date);
  const [y, m, d] = dayKey.split('-').map(Number);
  const utcDate = new Date(Date.UTC(y, m - 1, d));
  const dayNum = utcDate.getUTCDay() || 7; // 1 (Seg) .. 7 (Dom)
  utcDate.setUTCDate(utcDate.getUTCDate() + 4 - dayNum);
  const yearStart = new Date(Date.UTC(utcDate.getUTCFullYear(), 0, 1));
  const weekNo = Math.ceil(((utcDate.getTime() - yearStart.getTime()) / 86400000 + 1) / 7);
  return `${utcDate.getUTCFullYear()}-W${String(weekNo).padStart(2, '0')}`;
}

/** Retorna YYYY-MM no fuso de Brasília. */
export function getMonthKey(date: Date = new Date()): string {
  return getDayKey(date).slice(0, 7);
}

function pickRandomIds(pool: QuestDefinition[], count: number): string[] {
  const copy = [...pool];
  for (let i = copy.length - 1; i > 0; i--) {
    const j = Math.floor(Math.random() * (i + 1));
    [copy[i], copy[j]] = [copy[j], copy[i]];
  }
  return copy.slice(0, count).map((q) => q.id);
}

function pickDailyQuestNoRepeat(recentIds: string[] = []): string {
  const blocked = new Set(recentIds.slice(-2));
  const candidates = DAILY_QUESTS_POOL.filter((q) => !blocked.has(q.id));
  const pool = candidates.length > 0 ? candidates : DAILY_QUESTS_POOL;
  const idx = Math.floor(Math.random() * pool.length);
  return pool[idx].id;
}

export function createInitialQuestsState(now: Date = new Date()): QuestsState {
  const firstDaily = pickDailyQuestNoRepeat([]);
  return {
    dailyKey: getDayKey(now),
    dailyQuestIds: [firstDaily],
    dailyClaimedIds: [],
    recentDailyQuestIds: [firstDaily],
    weeklyKey: getWeekKey(now),
    weeklyQuestIds: pickRandomIds(WEEKLY_QUESTS_POOL, 2),
    weeklyClaimedIds: [],
    monthlyKey: getMonthKey(now),
    monthlyClaimedIds: [],
    monthlyBonusClaimed: false,
    pendingMonthlyChest: null,
    pendingMonthlyChests: [],
    totalQuestsCompleted: 0,
  };
}

const NOV_2026_MONTH_KEY = '2026-11';
const MONTHLY_WORKOUT_TARGET = 12;

export function hasNov2026WorkoutGrant(monthKey: string, grantActive = false): boolean {
  return monthKey === NOV_2026_MONTH_KEY && Boolean(grantActive);
}

function computeTotalsForMonthKey(
  monthKey: string,
  studyEntries: StudyEntry[],
  workoutEntries: WorkoutEntry[],
  hasNovWorkoutGrant = false
): PeriodTotals {
  const totals: PeriodTotals = {
    studyMinutes: 0,
    questionsDone: 0,
    runKm: 0,
    workoutsCount: 0,
  };
  for (const s of studyEntries) {
    const keys = getEntryPeriodKeys(s.loggedAt);
    if (!keys || keys.monthKey !== monthKey) continue;
    totals.studyMinutes += Math.max(0, s.minutes || 0);
    totals.questionsDone += s.didQuestions ? Math.max(0, s.questionsDone || 0) : 0;
  }
  for (const w of workoutEntries) {
    const keys = getEntryPeriodKeys(w.loggedAt);
    if (!keys || keys.monthKey !== monthKey) continue;
    totals.runKm += getCardioEquivalentKm(w);
    totals.workoutsCount += w.musculacao ? 1 : 0;
  }
  if (hasNov2026WorkoutGrant(monthKey, hasNovWorkoutGrant)) {
    totals.workoutsCount = Math.max(totals.workoutsCount, MONTHLY_WORKOUT_TARGET);
  }
  return totals;
}

/** Garante que as missões sorteadas correspondam ao dia/semana/mês atuais, com anti-repetição diária e fila de Baús Mensais. */
export function syncQuestsPeriod(
  current: QuestsState | undefined,
  now: Date = new Date(),
  studyEntries: StudyEntry[] = [],
  workoutEntries: WorkoutEntry[] = [],
  hasNovWorkoutGrant = false
): QuestsState {
  if (!current) return createInitialQuestsState(now);

  const dayKey = getDayKey(now);
  const weekKey = getWeekKey(now);
  const monthKey = getMonthKey(now);

  const validDailyIds = (current.dailyQuestIds ?? []).filter((id) => Boolean(getQuestById(id)));
  const validWeeklyIds = (current.weeklyQuestIds ?? []).filter((id) => Boolean(getQuestById(id)));

  const hadObsoleteWeekly = validWeeklyIds.length !== (current.weeklyQuestIds ?? []).length;
  const dailyChanged = current.dailyKey !== dayKey || validDailyIds.length === 0;
  const weeklyChanged = current.weeklyKey !== weekKey || validWeeklyIds.length < 2;
  const monthlyChanged = current.monthlyKey !== monthKey;
  const needsChestMigration = Boolean(current.pendingMonthlyChest) && !Array.isArray(current.pendingMonthlyChests);

  if (!dailyChanged && !weeklyChanged && !monthlyChanged && !hadObsoleteWeekly && !needsChestMigration) {
    return current;
  }

  let nextDailyQuestIds = validDailyIds;
  let nextRecent = (current.recentDailyQuestIds ?? validDailyIds).filter((id) => Boolean(getQuestById(id)));
  if (dailyChanged) {
    const picked = pickDailyQuestNoRepeat(nextRecent);
    nextDailyQuestIds = [picked];
    nextRecent = [...nextRecent, picked].slice(-2);
  }

  const nextPendingChests = normalizePendingMonthlyChests(current);
  if (monthlyChanged && !current.monthlyBonusClaimed && current.monthlyKey) {
    const prevTotals = computeTotalsForMonthKey(
      current.monthlyKey,
      studyEntries,
      workoutEntries,
      hasNovWorkoutGrant
    );
    const completedCount = MONTHLY_QUESTS_POOL.filter(
      (q) => getRawValueForPillar(prevTotals, q.pillar) >= q.target
    ).length;
    if (completedCount >= 1 && !nextPendingChests.some((c) => c.monthKey === current.monthlyKey)) {
      nextPendingChests.push({
        monthKey: current.monthlyKey,
        tier: Math.min(4, completedCount) as MonthlyChestTier,
      });
    }
  }

  return {
    dailyKey: dayKey,
    dailyQuestIds: nextDailyQuestIds,
    dailyClaimedIds: dailyChanged ? [] : current.dailyClaimedIds ?? [],
    recentDailyQuestIds: nextRecent,
    weeklyKey: weekKey,
    weeklyQuestIds: weeklyChanged ? pickRandomIds(WEEKLY_QUESTS_POOL, 2) : validWeeklyIds,
    weeklyClaimedIds: weeklyChanged ? [] : current.weeklyClaimedIds ?? [],
    monthlyKey: monthKey,
    monthlyClaimedIds: monthlyChanged ? [] : current.monthlyClaimedIds ?? [],
    monthlyBonusClaimed: monthlyChanged ? false : Boolean(current.monthlyBonusClaimed),
    pendingMonthlyChest: null,
    pendingMonthlyChests: nextPendingChests,
    totalQuestsCompleted: current.totalQuestsCompleted ?? 0,
  };
}

function getEntryPeriodKeys(loggedAt?: string): {
  dayKey: string;
  weekKey: string;
  monthKey: string;
} | null {
  if (!loggedAt) return null;
  const d = new Date(loggedAt);
  if (Number.isNaN(d.getTime())) return null;
  return {
    dayKey: getDayKey(d),
    weekKey: getWeekKey(d),
    monthKey: getMonthKey(d),
  };
}

export function computePeriodTotals(
  studyEntries: StudyEntry[],
  workoutEntries: WorkoutEntry[],
  now: Date = new Date(),
  hasNovWorkoutGrant = false
): { daily: PeriodTotals; weekly: PeriodTotals; monthly: PeriodTotals } {
  const curDay = getDayKey(now);
  const curWeek = getWeekKey(now);
  const curMonth = getMonthKey(now);

  const empty = (): PeriodTotals => ({
    studyMinutes: 0,
    questionsDone: 0,
    runKm: 0,
    workoutsCount: 0,
  });

  const daily = empty();
  const weekly = empty();
  const monthly = empty();

  for (const s of studyEntries) {
    const keys = getEntryPeriodKeys(s.loggedAt);
    if (!keys) continue;
    const mins = Math.max(0, s.minutes || 0);
    const qs = s.didQuestions ? Math.max(0, s.questionsDone || 0) : 0;

    if (keys.dayKey === curDay) {
      daily.studyMinutes += mins;
      daily.questionsDone += qs;
    }
    if (keys.weekKey === curWeek) {
      weekly.studyMinutes += mins;
      weekly.questionsDone += qs;
    }
    if (keys.monthKey === curMonth) {
      monthly.studyMinutes += mins;
      monthly.questionsDone += qs;
    }
  }

  for (const w of workoutEntries) {
    const keys = getEntryPeriodKeys(w.loggedAt);
    if (!keys) continue;
    const km = getCardioEquivalentKm(w);
    const count = w.musculacao ? 1 : 0;

    if (keys.dayKey === curDay) {
      daily.runKm += km;
      daily.workoutsCount += count;
    }
    if (keys.weekKey === curWeek) {
      weekly.runKm += km;
      weekly.workoutsCount += count;
    }
    if (keys.monthKey === curMonth) {
      monthly.runKm += km;
      monthly.workoutsCount += count;
    }
  }

  if (hasNov2026WorkoutGrant(curMonth, hasNovWorkoutGrant)) {
    monthly.workoutsCount = Math.max(monthly.workoutsCount, MONTHLY_WORKOUT_TARGET);
  }

  return { daily, weekly, monthly };
}

function formatMetricValue(value: number, unit: QuestDefinition['unit']): string {
  if (unit === 'horas') {
    const hours = value / 60;
    const rounded = Math.round(hours * 10) / 10;
    return `${rounded % 1 === 0 ? rounded.toFixed(0) : rounded.toFixed(1).replace('.', ',')}h`;
  }
  if (unit === 'km') {
    const rounded = Math.round(value * 10) / 10;
    return `${rounded % 1 === 0 ? rounded.toFixed(0) : rounded.toFixed(1).replace('.', ',')} km`;
  }
  return `${Math.floor(value)}`;
}

function getRawValueForPillar(totals: PeriodTotals, pillar: QuestPillar): number {
  switch (pillar) {
    case 'study_hours':
      return totals.studyMinutes;
    case 'questions':
      return totals.questionsDone;
    case 'run_km':
      return Math.round(totals.runKm * 100) / 100;
    case 'workout':
      return totals.workoutsCount;
  }
}

export function buildQuestProgressList(
  questIds: string[],
  claimedIds: string[],
  totals: PeriodTotals,
  level = 1
): QuestProgressItem[] {
  const claimedSet = new Set(claimedIds);
  const items: QuestProgressItem[] = [];

  for (const id of questIds) {
    const def = getQuestById(id);
    if (!def) continue;
    const raw = getRawValueForPillar(totals, def.pillar);
    const pct = Math.max(0, Math.min(100, Math.round((raw / def.target) * 100)));
    const completed = raw >= def.target;
    const claimed = claimedSet.has(def.id);

    items.push({
      def,
      scaledXp: getQuestXpForLevel(def.reward.xp, level),
      current: raw,
      target: def.target,
      pct,
      completed,
      claimed,
      displayCurrent: formatMetricValue(Math.min(raw, def.target), def.unit),
      displayTarget: formatMetricValue(def.target, def.unit),
    });
  }

  return items;
}

export interface CycleTimeRemaining {
  totalMs: number;
  label: string;
  isUrgent: boolean;
  isCritical: boolean;
}

function getBrasiliaWallParts(date: Date): {
  year: number;
  month: number;
  day: number;
  hour: number;
  minute: number;
  second: number;
} {
  const parts = new Intl.DateTimeFormat('en-US', {
    timeZone: 'America/Sao_Paulo',
    year: 'numeric',
    month: '2-digit',
    day: '2-digit',
    hour: '2-digit',
    minute: '2-digit',
    second: '2-digit',
    hour12: false,
  }).formatToParts(date);

  const num = (type: string) =>
    Number(parts.find((p) => p.type === type)?.value ?? 0);

  return {
    year: num('year'),
    month: num('month'),
    day: num('day'),
    hour: num('hour') === 24 ? 0 : num('hour'),
    minute: num('minute'),
    second: num('second'),
  };
}

/**
 * Calcula o tempo restante exato no fuso de Brasília (America/Sao_Paulo)
 * até o fim do dia (23:59:59), fim da semana (Domingo 23:59:59) ou fim do mês.
 */
export function getCycleTimeRemaining(
  cycle: QuestCycle,
  now: Date = new Date()
): CycleTimeRemaining {
  const p = getBrasiliaWallParts(now);
  const nowWallMs = Date.UTC(p.year, p.month - 1, p.day, p.hour, p.minute, p.second);

  let endWallMs = nowWallMs;
  if (cycle === 'daily') {
    endWallMs = Date.UTC(p.year, p.month - 1, p.day, 23, 59, 59);
  } else if (cycle === 'weekly') {
    const dow = new Date(Date.UTC(p.year, p.month - 1, p.day)).getUTCDay(); // 0=Dom .. 6=Sab
    const daysUntilSunday = dow === 0 ? 0 : 7 - dow;
    endWallMs = Date.UTC(p.year, p.month - 1, p.day + daysUntilSunday, 23, 59, 59);
  } else {
    // Último dia do mês atual: dia 0 do mês seguinte
    endWallMs = Date.UTC(p.year, p.month, 0, 23, 59, 59);
  }

  const totalMs = Math.max(0, endWallMs - nowWallMs);
  const totalSec = Math.floor(totalMs / 1000);
  const days = Math.floor(totalSec / 86400);
  const hours = Math.floor((totalSec % 86400) / 3600);
  const mins = Math.floor((totalSec % 3600) / 60);
  const secs = totalSec % 60;

  const pad = (n: number) => String(n).padStart(2, '0');
  const label =
    days > 0
      ? `${days}d ${pad(hours)}h ${pad(mins)}m`
      : `${pad(hours)}h ${pad(mins)}m ${pad(secs)}s`;

  const isUrgent =
    cycle === 'daily'
      ? totalSec < 3 * 3600
      : cycle === 'weekly'
      ? totalSec < 24 * 3600
      : totalSec < 48 * 3600;
  const isCritical = totalSec < 3600;

  return { totalMs, label, isUrgent, isCritical };
}
