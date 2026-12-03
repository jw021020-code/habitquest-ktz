import catalogRaw from './universes-catalog.json';
import { Attributes, ItemRarity } from './items';

export const CARD_CYCLE_MS = 8 * 60 * 60 * 1000; // 8 horas por carta
export const MAX_STORED_CARDS = 3;
export const MAX_PROGRESS_MS = MAX_STORED_CARDS * CARD_CYCLE_MS; // 24h (trava até coletar)
export const MAX_DECK_SIZE = 3;

export const CARD_RARITY_WEIGHTS: Record<ItemRarity, number> = {
  common: 48,
  uncommon: 28,
  rare: 15,
  epic: 7,
  legendary: 2,
};

export interface CardBonuses {
  str?: number;
  int?: number;
  con?: number;
  per?: number;
  bossDamagePct?: number;
  goldPct?: number;
  skillDamagePct?: number;
  critChancePct?: number;
  dropChancePct?: number;
  assistPct?: number;
  fragmentsPct?: number;
  staminaMitigationPct?: number;
}

export interface UniverseCard {
  id: string;
  universeId: string;
  name: string;
  phaseLabel: string;
  rarity: ItemRarity;
  imagePath: string;
  bonusIdentity: string;
  bonuses: CardBonuses;
}

export interface UniverseDef {
  id: string;
  name: string;
  fullName: string;
  anime: string;
  bgPath: string;
  comingSoon: boolean;
  cards: UniverseCard[];
}

export interface UniversesState {
  activeUniverseId: string | null;
  lastTickAt: number;
  progressByUniverse: Record<string, number>;
  ownedCards: Record<string, number>;
  equippedDeck: string[];
  totalCardsCollected: number;
}

export const DEFAULT_UNIVERSES_STATE: UniversesState = {
  activeUniverseId: null,
  lastTickAt: 0,
  progressByUniverse: {},
  ownedCards: {},
  equippedDeck: [],
  totalCardsCollected: 0,
};

export const UNIVERSES_CATALOG: UniverseDef[] = catalogRaw as UniverseDef[];

const UNIVERSE_BY_ID = new Map<string, UniverseDef>(
  UNIVERSES_CATALOG.map((u) => [u.id, u])
);
const CARD_BY_ID = new Map<string, UniverseCard>();
for (const u of UNIVERSES_CATALOG) {
  for (const c of u.cards) {
    CARD_BY_ID.set(c.id, c);
  }
}

export const TOTAL_COLLECTIBLE_CARDS = CARD_BY_ID.size;

export function getUniverseById(id?: string | null): UniverseDef | undefined {
  if (!id) return undefined;
  return UNIVERSE_BY_ID.get(id);
}

export function getCardById(id?: string | null): UniverseCard | undefined {
  if (!id) return undefined;
  return CARD_BY_ID.get(id);
}

/**
 * Sincroniza o tempo passivo decorrido no universo ativo, travando em 24h (3 cartas).
 */
export function syncUniverseProgress(
  state: UniversesState = DEFAULT_UNIVERSES_STATE,
  nowMs: number = Date.now()
): UniversesState {
  const safeNowMs = Math.max(0, Number.isFinite(nowMs) ? nowMs : Date.now());
  const rawLast = Number.isFinite(state.lastTickAt) ? state.lastTickAt : 0;
  // Protege contra clock tampering: nunca aceita lastTickAt no futuro nem negativo
  const clampedLast = rawLast > 0 ? Math.min(safeNowMs, rawLast) : safeNowMs;

  const activeId = state.activeUniverseId;
  if (!activeId) {
    if (rawLast === 0 || rawLast > safeNowMs) {
      return { ...state, lastTickAt: safeNowMs };
    }
    return state;
  }
  const uni = getUniverseById(activeId);
  if (!uni || uni.comingSoon) {
    return { ...state, activeUniverseId: null, lastTickAt: safeNowMs };
  }

  const elapsed = Math.max(0, safeNowMs - clampedLast);
  const prevMs = Math.min(MAX_PROGRESS_MS, Math.max(0, state.progressByUniverse[activeId] ?? 0));
  const nextMs = Math.min(MAX_PROGRESS_MS, prevMs + elapsed);

  if (nextMs === prevMs && state.lastTickAt === safeNowMs) {
    return state;
  }

  return {
    ...state,
    lastTickAt: safeNowMs,
    progressByUniverse: {
      ...state.progressByUniverse,
      [activeId]: nextMs,
    },
  };
}

/**
 * Troca o universo em expedição mantendo pausado o progresso individual do universo anterior.
 */
export function switchActiveUniverse(
  state: UniversesState = DEFAULT_UNIVERSES_STATE,
  nextUniverseId: string,
  nowMs: number = Date.now()
): UniversesState {
  const target = getUniverseById(nextUniverseId);
  if (!target || target.comingSoon) return state;

  const synced = syncUniverseProgress(state, nowMs);
  return {
    ...synced,
    activeUniverseId: nextUniverseId,
    lastTickAt: nowMs,
  };
}

/**
 * Acelera o relógio da expedição ativa de forma 100% linear conforme Estudo/Treino.
 */
export function accelerateUniverseProgress(
  state: UniversesState = DEFAULT_UNIVERSES_STATE,
  boostMs: number,
  nowMs: number = Date.now()
): { nextState: UniversesState; readyCount: number; newlyReady: number } {
  const synced = syncUniverseProgress(state, nowMs);
  const activeId = synced.activeUniverseId;
  if (!activeId || boostMs <= 0) {
    const curMs = activeId ? (synced.progressByUniverse[activeId] ?? 0) : 0;
    return {
      nextState: synced,
      readyCount: Math.floor(curMs / CARD_CYCLE_MS),
      newlyReady: 0,
    };
  }

  const prevMs = Math.max(0, synced.progressByUniverse[activeId] ?? 0);
  const prevReady = Math.floor(prevMs / CARD_CYCLE_MS);
  const nextMs = Math.min(MAX_PROGRESS_MS, prevMs + boostMs);
  const nextReady = Math.floor(nextMs / CARD_CYCLE_MS);

  return {
    nextState: {
      ...synced,
      lastTickAt: nowMs,
      progressByUniverse: {
        ...synced.progressByUniverse,
        [activeId]: nextMs,
      },
    },
    readyCount: nextReady,
    newlyReady: Math.max(0, nextReady - prevReady),
  };
}

export function computeStudyExpeditionBoostMs(
  minutes: number,
  didQuestions: boolean,
  questionsDone: number
): number {
  const m = Math.max(0, minutes || 0) * 1;
  const q = didQuestions ? Math.max(0, questionsDone || 0) * 2 : 0;
  return Math.round((m + q) * 60 * 1000);
}

export function computeWorkoutExpeditionBoostMs(
  cardio: boolean,
  kmEq: number,
  musculacao: boolean
): number {
  const musc = musculacao ? 60 : 0;
  const card = cardio ? Math.min(22.5, Math.max(0, Number(kmEq) || 0)) * 25 : 0;
  return Math.round((musc + card) * 60 * 1000);
}

function rollCardRarity(): ItemRarity {
  const entries = Object.entries(CARD_RARITY_WEIGHTS) as [ItemRarity, number][];
  const total = entries.reduce((acc, [, w]) => acc + w, 0);
  let r = Math.random() * total;
  for (const [rarity, weight] of entries) {
    if (r < weight) return rarity;
    r -= weight;
  }
  return 'common';
}

export interface CollectedCardDrop {
  card: UniverseCard;
  isNew: boolean;
  newCount: number;
}

/**
 * Coleta todas as cartas prontas (blocos de 8h) do universo ativo (ou informado),
 * sorteando primeiro a raridade (48/28/15/7/2%) e depois uma carta daquela raridade.
 */
export function collectUniverseCards(
  state: UniversesState = DEFAULT_UNIVERSES_STATE,
  nowMs: number = Date.now(),
  universeId?: string
): { nextState: UniversesState; collected: CollectedCardDrop[] } {
  const synced = syncUniverseProgress(state, nowMs);
  const targetId = universeId ?? synced.activeUniverseId;
  if (!targetId) return { nextState: synced, collected: [] };

  const uni = getUniverseById(targetId);
  if (!uni || uni.comingSoon || uni.cards.length === 0) {
    return { nextState: synced, collected: [] };
  }

  const curMs = Math.max(0, synced.progressByUniverse[targetId] ?? 0);
  const readyCount = Math.min(MAX_STORED_CARDS, Math.floor(curMs / CARD_CYCLE_MS));
  if (readyCount <= 0) {
    return { nextState: synced, collected: [] };
  }

  const nextOwned = { ...synced.ownedCards };
  const collected: CollectedCardDrop[] = [];

  for (let i = 0; i < readyCount; i++) {
    const rarity = rollCardRarity();
    const pool = uni.cards.filter((c) => c.rarity === rarity);
    const chosenPool = pool.length > 0 ? pool : uni.cards;
    const card = chosenPool[Math.floor(Math.random() * chosenPool.length)];
    const prevCount = nextOwned[card.id] ?? 0;
    const newCount = prevCount + 1;
    nextOwned[card.id] = newCount;
    collected.push({
      card,
      isNew: prevCount === 0,
      newCount,
    });
  }

  const remainingMs = Math.max(0, curMs - readyCount * CARD_CYCLE_MS);

  return {
    collected,
    nextState: {
      ...synced,
      lastTickAt: nowMs,
      ownedCards: nextOwned,
      totalCardsCollected: (synced.totalCardsCollected ?? 0) + readyCount,
      progressByUniverse: {
        ...synced.progressByUniverse,
        [targetId]: remainingMs,
      },
    },
  };
}

export function toggleDeckCard(
  state: UniversesState = DEFAULT_UNIVERSES_STATE,
  cardId: string
): { nextState: UniversesState; action: 'equipped' | 'unequipped' | 'deck_full' | 'not_owned' } {
  const deck = [...(state.equippedDeck ?? [])];
  const idx = deck.indexOf(cardId);
  if (idx >= 0) {
    deck.splice(idx, 1);
    return {
      action: 'unequipped',
      nextState: { ...state, equippedDeck: deck },
    };
  }
  if ((state.ownedCards?.[cardId] ?? 0) < 1) {
    return { action: 'not_owned', nextState: state };
  }
  if (deck.length >= MAX_DECK_SIZE) {
    return { action: 'deck_full', nextState: state };
  }
  deck.push(cardId);
  return {
    action: 'equipped',
    nextState: { ...state, equippedDeck: deck },
  };
}

export const UNIVERSE_SYNERGY_ATTR: Record<string, keyof Attributes> = {
  sala_do_templo_db: 'str',
  konoha_naruto: 'str',
  grand_line_one_piece: 'str',
  soul_society_bleach: 'int',
  escola_jujutsu_jjk: 'int',
  ilha_paradis_aot: 'str',
  greed_island_hxh: 'per',
  ua_high_bnha: 'con',
  aureole_frieren: 'int',
  o_eclipse_berserk: 'str',
  sede_fairy_tail_ft: 'int',
  doze_casas_cdz: 'con',
};

export interface DeckSynergyInfo {
  universeId: string;
  universeName: string;
  count: 2 | 3;
  attr: keyof Attributes;
  bonus: 4 | 8;
}

export interface DeckBonusSummary {
  attrs: Attributes;
  bossDamagePct: number;
  goldPct: number;
  skillDamagePct: number;
  critChancePct: number;
  dropChancePct: number;
  assistPct: number;
  fragmentsPct: number;
  staminaMitigationPct: number;
  synergy?: DeckSynergyInfo | null;
}

export function computeDeckBonuses(equippedDeck: string[] = []): DeckBonusSummary {
  const out: DeckBonusSummary = {
    attrs: { str: 0, int: 0, con: 0, per: 0 },
    bossDamagePct: 0,
    goldPct: 0,
    skillDamagePct: 0,
    critChancePct: 0,
    dropChancePct: 0,
    assistPct: 0,
    fragmentsPct: 0,
    staminaMitigationPct: 0,
    synergy: null,
  };

  const universeCounts = new Map<string, number>();

  for (const id of equippedDeck.slice(0, MAX_DECK_SIZE)) {
    const card = getCardById(id);
    if (!card) continue;
    universeCounts.set(card.universeId, (universeCounts.get(card.universeId) ?? 0) + 1);
    const b = card.bonuses;
    out.attrs.str += b.str ?? 0;
    out.attrs.int += b.int ?? 0;
    out.attrs.con += b.con ?? 0;
    out.attrs.per += b.per ?? 0;
    out.bossDamagePct += b.bossDamagePct ?? 0;
    out.goldPct += b.goldPct ?? 0;
    out.skillDamagePct += b.skillDamagePct ?? 0;
    out.critChancePct += b.critChancePct ?? 0;
    out.dropChancePct += b.dropChancePct ?? 0;
    out.assistPct += b.assistPct ?? 0;
    out.fragmentsPct += b.fragmentsPct ?? 0;
    out.staminaMitigationPct += b.staminaMitigationPct ?? 0;
  }

  // Sinergia Temática de Universo (v3.2.0): 2/3 (+4 attr) ou 3/3 (+8 attr)
  for (const [universeId, count] of universeCounts.entries()) {
    if (count >= 2) {
      const attr = UNIVERSE_SYNERGY_ATTR[universeId] ?? 'str';
      const bonus: 4 | 8 = count >= 3 ? 8 : 4;
      const universe = getUniverseById(universeId);
      out.attrs[attr] += bonus;
      out.synergy = {
        universeId,
        universeName: universe?.name ?? universeId,
        count: count >= 3 ? 3 : 2,
        attr,
        bonus,
      };
      break;
    }
  }

  return out;
}

export function formatCardBonusPills(bonuses: CardBonuses): string[] {
  const pills: string[] = [];
  if (bonuses.str) pills.push(`STR +${bonuses.str}`);
  if (bonuses.int) pills.push(`INT +${bonuses.int}`);
  if (bonuses.con) pills.push(`CON +${bonuses.con}`);
  if (bonuses.per) pills.push(`PER +${bonuses.per}`);
  if (bonuses.bossDamagePct) pills.push(`+${bonuses.bossDamagePct}% Dano Boss`);
  if (bonuses.goldPct) pills.push(`+${bonuses.goldPct}% Ouro`);
  if (bonuses.skillDamagePct) pills.push(`+${bonuses.skillDamagePct}% Skills`);
  if (bonuses.critChancePct) pills.push(`+${bonuses.critChancePct}% Crítico`);
  if (bonuses.dropChancePct) pills.push(`+${bonuses.dropChancePct}% Drops`);
  if (bonuses.assistPct) pills.push(`+${bonuses.assistPct}% Assist.`);
  if (bonuses.fragmentsPct) pills.push(`+${bonuses.fragmentsPct}% Frag.`);
  if (bonuses.staminaMitigationPct) pills.push(`-${bonuses.staminaMitigationPct}% Dano STA`);
  return pills;
}
