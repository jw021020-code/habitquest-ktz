import petsCatalogRaw from './pets-catalog.json';
import localSpritesRaw from '../../../scripts/sprites-manifest.json';
import { computeEffortScaledDropChance } from './formulas';
import type { Attributes, ItemRarity } from './items';
import type { DeckBonusSummary } from './universes';

export type PetCategory = 'drop' | 'quest' | 'premium' | 'wacky' | 'special';
export type PetRarity = ItemRarity;
export type PetAttrKey = keyof Attributes;
export type PetBonusType =
  | 'bossDamagePct'
  | 'goldPct'
  | 'skillDamagePct'
  | 'critChancePct'
  | 'dropChancePct'
  | 'assistPct'
  | 'fragmentsPct'
  | 'staminaMitigationPct';

export interface PetCatalogEntry {
  id: string;
  name: string;
  category: PetCategory;
  species: string;
  potion: string;
  rarity: PetRarity;
  primaryAttr: PetAttrKey;
  secondaryAttr: PetAttrKey | null;
  bonusType: PetBonusType | null;
  passiveId: string | null;
}

export interface StableState {
  eggs: number;
  potions: number;
  /** Mascotes desbloqueados pelo jogador (chave: petId) */
  pets: Record<string, number | boolean>;
  equippedPet?: string;
  /** Slot opcional de aparência cosmética (separado de combate) */
  cosmeticPet?: string;
  useCosmeticPet?: boolean;
  /** XP de vínculo acumulado por petId */
  petBondXp?: Record<string, number>;
  /** Controle do teto diário de Bond XP (400/dia em atividades) */
  dailyBondXp?: number;
  dailyBondDate?: string;
  /** Contadores de Pity da Incubadora */
  pityEpic?: number;
  pityLegendary?: number;
  /** Favoritos no Estábulo */
  favorites?: Record<string, boolean>;
  /** Sintonização diária de passiva Lendária (anti-pet-dancing) */
  attunedLegendaryId?: string;
  attunedDate?: string;
}

export interface LegendaryPassiveMeta {
  id: string;
  name: string;
  maxDaily: number;
  summary: string;
  nv1Label: string;
  nv5Label: string;
}

export interface PetLevelProgress {
  level: number;
  bondXp: number;
  currentLevelFloor: number;
  nextLevelTarget: number | null;
  progressPct: number;
  isMax: boolean;
}

export interface PetComputedStats {
  pet: PetCatalogEntry;
  level: number;
  bond: PetLevelProgress;
  attrs: Attributes;
  bonusType: PetBonusType | null;
  bonusPct: number;
  passive: LegendaryPassiveMeta | null;
}

export const PET_RARITY_ORDER: PetRarity[] = ['common', 'uncommon', 'rare', 'epic', 'legendary'];

export const PET_RARITY_WEIGHTS: Record<PetRarity, number> = {
  common: 45.0,
  uncommon: 30.0,
  rare: 16.0,
  epic: 7.5,
  legendary: 1.5,
};

export const PET_PITY_EPIC_THRESHOLD = 45;
export const PET_PITY_LEGENDARY_SOFT = 95;
export const PET_PITY_LEGENDARY_HARD = 120;

export const BOND_XP_DAILY_CAP = 400;
export const BOND_XP_BOSS_VICTORY = 150;

const BASE_BOND_THRESHOLDS = [0, 200, 650, 1500, 3000] as const;

const RARITY_BOND_MULT: Record<PetRarity, number> = {
  common: 1.0,
  uncommon: 1.25,
  rare: 1.5,
  epic: 2.0,
  legendary: 2.5,
};

const HARD_CAP_BONUSES = new Set<PetBonusType>([
  'critChancePct',
  'dropChancePct',
  'staminaMitigationPct',
]);

export const PET_BONUS_LABELS: Record<PetBonusType, string> = {
  bossDamagePct: 'Dano em Boss',
  goldPct: 'Ouro (GP)',
  skillDamagePct: 'Dano de Skills',
  critChancePct: 'Chance Crítica',
  dropChancePct: 'Drop de Estábulo',
  assistPct: 'Assistência',
  fragmentsPct: 'Fragmentos',
  staminaMitigationPct: 'Mitigação de Estamina',
};

export const LEGENDARY_PASSIVES: Record<string, LegendaryPassiveMeta> = {
  'Dragon-Hydra': {
    id: 'Dragon-Hydra',
    name: 'Fúria da Hidra',
    maxDaily: 2,
    summary: 'Em ações de dano ao Boss, causa dano bônus e aplica Queimadura (+5% dano nos próximos 2 ataques da guilda).',
    nv1Label: '+10% dano bônus + Queimadura',
    nv5Label: '+15% dano bônus + Queimadura',
  },
  'Dragon-Veteran': {
    id: 'Dragon-Veteran',
    name: 'Veterano de Guerra',
    maxDaily: 3,
    summary: 'Cada Estudo ou Treino válido acumula Dano em Boss até a meia-noite (máx. 3 acúmulos).',
    nv1Label: '+3,5%/acúmulo (máx. +10,5%)',
    nv5Label: '+5%/acúmulo (máx. +15%)',
  },
  'Wolf-Cerberus': {
    id: 'Wolf-Cerberus',
    name: 'Eco Arcano',
    maxDaily: 2,
    summary: 'Ao lançar uma Skill de combate, reembolsa MP e concede +10% de chance crítica na Skill.',
    nv1Label: 'Reembolsa 25% MP + 10% Crit',
    nv5Label: 'Reembolsa 35% MP + 10% Crit',
  },
  'Lion-Veteran': {
    id: 'Lion-Veteran',
    name: 'Rugido do Líder',
    maxDaily: 1,
    summary: 'Ao concluir Musculação, concede Fúria (+STR no dia) e reduz em 50% o contra-ataque em STA do próximo ataque.',
    nv1Label: '+8 STR + -50% contra-ataque',
    nv5Label: '+15 STR + -50% contra-ataque',
  },
  'Tiger-Veteran': {
    id: 'Tiger-Veteran',
    name: 'Bote Predatório',
    maxDaily: 2,
    summary: 'Em Treinos Físicos (Musculação ou Cárdio), o ataque ao Boss ganha chance crítica extra.',
    nv1Label: '+15% Chance Crítica',
    nv5Label: '+25% Chance Crítica',
  },
  'Wolf-Veteran': {
    id: 'Wolf-Veteran',
    name: 'Alcateia da KTZ',
    maxDaily: 2,
    summary: 'Ao atacar o Boss após outro membro da guilda já ter atacado hoje, causa dano cooperativo extra.',
    nv1Label: '+12% dano cooperativo',
    nv5Label: '+20% dano cooperativo',
  },
  'Gryphon-RoyalPurple': {
    id: 'Gryphon-RoyalPurple',
    name: 'Soberania Real',
    maxDaily: 1,
    summary: 'A primeira Skill de dano lançada no dia tem seu dano final aumentado.',
    nv1Label: '+20% dano final na 1ª Skill',
    nv5Label: '+35% dano final na 1ª Skill',
  },
  'Phoenix-Base': {
    id: 'Phoenix-Base',
    name: 'Renascimento',
    maxDaily: 1,
    summary: 'Se o contra-ataque do Boss reduzir STA abaixo de 30% ou a 0, restaura STA Máxima e evita Exaustão.',
    nv1Label: 'Restaura 25% STA Máx (mín. 15)',
    nv5Label: 'Restaura 40% STA Máx (mín. 25)',
  },
  'MagicalBee-Base': {
    id: 'MagicalBee-Base',
    name: 'Néctar do Foco',
    maxDaily: 2,
    summary: 'Ao concluir um registro válido de Estudo, restaura MP instantaneamente.',
    nv1Label: '+8 MP por Estudo',
    nv5Label: '+14 MP por Estudo',
  },
  'JackOLantern-Glow': {
    id: 'JackOLantern-Glow',
    name: 'Chama da Sabedoria',
    maxDaily: 2,
    summary: 'Ao registrar 20+ questões em Estudo, restaura MP e fortalece a próxima Skill do dia.',
    nv1Label: '+10 MP + 10% dano Skill',
    nv5Label: '+18 MP + 15% dano Skill',
  },
  'JackOLantern-RoyalPurple': {
    id: 'JackOLantern-RoyalPurple',
    name: 'Maldição Real',
    maxDaily: 1,
    summary: 'Ao registrar 45+ min de teoria, aplica Vulnerável pessoal no Boss para seu próximo ataque/Skill.',
    nv1Label: '+12% dano no próximo ataque',
    nv5Label: '+20% dano no próximo ataque',
  },
  'JackOLantern-Ghost': {
    id: 'JackOLantern-Ghost',
    name: 'Forma Espectral',
    maxDaily: 2,
    summary: 'Em registros de Estudo, reduz o contra-ataque de STA do Boss após a mitigação base.',
    nv1Label: '-35% contra-ataque de STA',
    nv5Label: '-55% contra-ataque de STA',
  },
  'Hippogriff-Hopeful': {
    id: 'Hippogriff-Hopeful',
    name: 'Voo da Esperança',
    maxDaily: 1,
    summary: 'Ao resgatar qualquer Missão (Diária, Semanal ou Mensal), restaura MP e STA.',
    nv1Label: '+12 MP e +12 STA',
    nv5Label: '+20 MP e +20 STA',
  },
  'Mammoth-Base': {
    id: 'Mammoth-Base',
    name: 'Fortitude Ancestral',
    maxDaily: 1,
    summary: 'Ao concluir uma sessão de Musculação, aplica Fortitude (+CON até o fim do dia).',
    nv1Label: '+10 CON até meia-noite',
    nv5Label: '+18 CON até meia-noite',
  },
  'Bear-Veteran': {
    id: 'Bear-Veteran',
    name: 'Pele de Ferro',
    maxDaily: 2,
    summary: 'Absorve pontos fixos de dano em STA sofridos por contra-ataque do Boss.',
    nv1Label: 'Absorve 10 de dano em STA',
    nv5Label: 'Absorve 18 de dano em STA',
  },
  'BearCub-Polar': {
    id: 'BearCub-Polar',
    name: 'Fôlego Ártico',
    maxDaily: 1,
    summary: 'Ao registrar 3+ km de Cárdio, restaura STA e reduz a penalidade de Exaustão em 50% no dia.',
    nv1Label: '+15 STA + -50% Exaustão',
    nv5Label: '+25 STA + -50% Exaustão',
  },
  'Cactus-Veteran': {
    id: 'Cactus-Veteran',
    name: 'Espinhos de Contra-Ataque',
    maxDaily: 2,
    summary: 'Ao sofrer contra-ataque do Boss em STA, devolve a STA perdida como dano direto ao Boss.',
    nv1Label: '150% da STA perdida em dano',
    nv5Label: '250% da STA perdida em dano',
  },
  'Orca-Base': {
    id: 'Orca-Base',
    name: 'Caça Abissal',
    maxDaily: 1,
    summary: 'Em Estudo ou Treino elegível, realiza 1 rolagem bônus independente de Ovo/Poção.',
    nv1Label: 'Rolagem bônus na taxa normal',
    nv5Label: '100% garantido 1 Ovo ou Poção',
  },
  'JackOLantern-Base': {
    id: 'JackOLantern-Base',
    name: 'Colheita Sombria',
    maxDaily: 1,
    summary: 'Ao concluir registro válido abaixo de 50% STA, ganha GP extra e restaura STA.',
    nv1Label: '+20 GP e +10 STA',
    nv5Label: '+35 GP e +18 STA',
  },
  'MantisShrimp-Base': {
    id: 'MantisShrimp-Base',
    name: 'Golpe Relâmpago',
    maxDaily: 2,
    summary: 'Ao acertar um golpe Crítico no Boss, adiciona dano crítico extra.',
    nv1Label: '+20% dano crítico extra',
    nv5Label: '+30% dano crítico extra',
  },
  'Gryphatrice-Jubilant': {
    id: 'Gryphatrice-Jubilant',
    name: 'Colheita Dourada',
    maxDaily: 2,
    summary: 'Os 2 primeiros Estudos/Treinos válidos do dia concedem GP e Fragmentos extras.',
    nv1Label: '+15 GP e +2 Fragmentos',
    nv5Label: '+25 GP e +4 Fragmentos',
  },
  'Turkey-Gilded': {
    id: 'Turkey-Gilded',
    name: 'Plumagem Real',
    maxDaily: 1,
    summary: 'O 1º Estudo/Treino válido do dia concede GP base extra + 10% GP ao resgatar Missões.',
    nv1Label: '+100% GP base + 10% Missões',
    nv5Label: '+150% GP base + 10% Missões',
  },
  'Turkey-Base': {
    id: 'Turkey-Base',
    name: 'Banquete da Guilda',
    maxDaily: 2,
    summary: 'Registros válidos de Estudo/Treino concedem GP extra e aceleração na Expedição de Universos.',
    nv1Label: '+12 GP e +15% Aceleração',
    nv5Label: '+22 GP e +25% Aceleração',
  },
  'Gryphon-Gryphatrice': {
    id: 'Gryphon-Gryphatrice',
    name: 'Olhar de Águia',
    maxDaily: 1,
    summary: 'Ao concluir Estudo com 15+ questões ou 30+ min, ganha Fragmentos e chance de Poção extra.',
    nv1Label: '+2 Frag + 20% chance Poção',
    nv5Label: '+4 Frag + 35% chance Poção',
  },
  'Fox-Veteran': {
    id: 'Fox-Veteran',
    name: 'Astúcia da Roleta',
    maxDaily: 1,
    summary: 'O primeiro registro válido do dia concede Energia extra da Roleta.',
    nv1Label: '+10 Energia da Roleta',
    nv5Label: '+20 Energia da Roleta',
  },
  'Jackalope-RoyalPurple': {
    id: 'Jackalope-RoyalPurple',
    name: 'Salto da Fortuna',
    maxDaily: 1,
    summary: 'Ao registrar 2+ km de Cárdio ou 1 sessão de Musculação, concede GP e Fragmentos extras.',
    nv1Label: '+20 GP e +2 Fragmentos',
    nv5Label: '+35 GP e +4 Fragmentos',
  },
};

const LOCAL_SPRITES = new Set<string>(localSpritesRaw as string[]);
const HABITICA_CDN = 'https://habitica-assets.s3.amazonaws.com/mobileApp/images';

export const PET_CATALOG: PetCatalogEntry[] = petsCatalogRaw as PetCatalogEntry[];

const PET_BY_ID = new Map<string, PetCatalogEntry>(
  PET_CATALOG.map((p) => [p.id, p])
);

export const ALL_PET_IDS: string[] = PET_CATALOG.map((p) => p.id);

export const DEFAULT_STABLE: StableState = {
  eggs: 0,
  potions: 0,
  pets: {},
  equippedPet: undefined,
  cosmeticPet: undefined,
  useCosmeticPet: false,
  petBondXp: {},
  dailyBondXp: 0,
  dailyBondDate: undefined,
  pityEpic: 0,
  pityLegendary: 0,
  favorites: {},
  attunedLegendaryId: undefined,
  attunedDate: undefined,
};

/**
 * Normaliza saves antigos (incluindo saves com `foods`, `mounts` ou `equippedMount`)
 * para a estrutura atual sem montarias ou rações.
 */
export function normalizeStableState(raw: unknown): StableState {
  if (!raw || typeof raw !== 'object') return DEFAULT_STABLE;
  const obj = raw as Record<string, unknown>;

  const sumCount = (val: unknown, fallback: number): number => {
    if (typeof val === 'number') return Math.max(0, val);
    if (val && typeof val === 'object') {
      return Object.values(val as Record<string, number>).reduce(
        (acc, n) => acc + (typeof n === 'number' ? n : 0),
        0
      );
    }
    return fallback;
  };

  return {
    eggs: sumCount(obj.eggs, DEFAULT_STABLE.eggs),
    potions: sumCount(obj.potions, DEFAULT_STABLE.potions),
    pets:
      obj.pets && typeof obj.pets === 'object'
        ? (obj.pets as Record<string, number | boolean>)
        : DEFAULT_STABLE.pets,
    equippedPet: typeof obj.equippedPet === 'string' && obj.equippedPet ? obj.equippedPet : undefined,
    cosmeticPet: typeof obj.cosmeticPet === 'string' && obj.cosmeticPet ? obj.cosmeticPet : undefined,
    useCosmeticPet: Boolean(obj.useCosmeticPet),
    petBondXp:
      obj.petBondXp && typeof obj.petBondXp === 'object'
        ? (obj.petBondXp as Record<string, number>)
        : {},
    dailyBondXp: typeof obj.dailyBondXp === 'number' ? Math.max(0, obj.dailyBondXp) : 0,
    dailyBondDate: typeof obj.dailyBondDate === 'string' ? obj.dailyBondDate : undefined,
    pityEpic: typeof obj.pityEpic === 'number' ? Math.max(0, obj.pityEpic) : 0,
    pityLegendary: typeof obj.pityLegendary === 'number' ? Math.max(0, obj.pityLegendary) : 0,
    favorites:
      obj.favorites && typeof obj.favorites === 'object'
        ? (obj.favorites as Record<string, boolean>)
        : {},
    attunedLegendaryId:
      typeof obj.attunedLegendaryId === 'string' && obj.attunedLegendaryId
        ? obj.attunedLegendaryId
        : undefined,
    attunedDate: typeof obj.attunedDate === 'string' ? obj.attunedDate : undefined,
  };
}

export function getPetById(petId?: string): PetCatalogEntry | undefined {
  if (!petId) return undefined;
  return PET_BY_ID.get(petId);
}

export function getDisplayedPetId(stable: StableState): string | undefined {
  if (stable.useCosmeticPet && stable.cosmeticPet && stable.pets[stable.cosmeticPet]) {
    return stable.cosmeticPet;
  }
  return stable.equippedPet;
}

export function getBondThresholds(rarity: PetRarity): number[] {
  const mult = RARITY_BOND_MULT[rarity] ?? 1.0;
  return BASE_BOND_THRESHOLDS.map((t) => Math.round(t * mult));
}

export function computePetLevel(bondXp: number, rarity: PetRarity): PetLevelProgress {
  const safeXp = Math.max(0, Math.floor(bondXp || 0));
  const thresholds = getBondThresholds(rarity);
  let level = 1;
  for (let i = 1; i < thresholds.length; i++) {
    if (safeXp >= thresholds[i]) level = i + 1;
  }
  const isMax = level >= 5;
  const currentLevelFloor = thresholds[level - 1];
  const nextLevelTarget = isMax ? null : thresholds[level];
  const progressPct = isMax
    ? 100
    : Math.min(
        100,
        Math.round(((safeXp - currentLevelFloor) / Math.max(1, nextLevelTarget! - currentLevelFloor)) * 100)
      );
  return { level, bondXp: safeXp, currentLevelFloor, nextLevelTarget, progressPct, isMax };
}

const PRIMARY_SCALE: Record<PetRarity, number[]> = {
  common: [4, 5, 6, 7, 8],
  uncommon: [5, 6, 7, 8, 9],
  rare: [7, 8, 9, 10, 12],
  epic: [9, 10, 12, 13, 17], // 15 + 2 Despertar no Nv.5
  legendary: [12, 14, 16, 18, 20],
};

const SECONDARY_SCALE: Record<PetRarity, number[]> = {
  common: [0, 0, 0, 0, 0],
  uncommon: [2, 2, 3, 3, 4],
  rare: [3, 4, 4, 5, 6],
  epic: [4, 5, 6, 7, 10], // 8 + 2 Despertar no Nv.5
  legendary: [6, 7, 8, 9, 10],
};

const STANDARD_BONUS_SCALE: Record<PetRarity, number[]> = {
  common: [0, 0, 0, 0, 0],
  uncommon: [0, 0, 0, 0, 0],
  rare: [2, 2.5, 3, 3.5, 4],
  epic: [3, 3.75, 4.5, 5.25, 6],
  legendary: [4, 5, 6, 7, 8],
};

const HARDCAP_BONUS_SCALE: Record<PetRarity, number[]> = {
  common: [0, 0, 0, 0, 0],
  uncommon: [0, 0, 0, 0, 0],
  rare: [1.5, 1.8, 2.2, 2.6, 3],
  epic: [2.5, 3, 3.5, 4, 4.5],
  legendary: [3.5, 4.1, 4.7, 5.3, 6],
};

export function computePetStats(petId: string | undefined, bondXp = 0): PetComputedStats | null {
  const pet = getPetById(petId);
  if (!pet) return null;
  const bond = computePetLevel(bondXp, pet.rarity);
  const idx = Math.max(0, Math.min(4, bond.level - 1));
  const attrs: Attributes = { str: 0, int: 0, con: 0, per: 0 };
  attrs[pet.primaryAttr] += PRIMARY_SCALE[pet.rarity][idx];
  if (pet.secondaryAttr) {
    attrs[pet.secondaryAttr] += SECONDARY_SCALE[pet.rarity][idx];
  }
  const bonusPct = pet.bonusType
    ? (HARD_CAP_BONUSES.has(pet.bonusType)
        ? HARDCAP_BONUS_SCALE[pet.rarity][idx]
        : STANDARD_BONUS_SCALE[pet.rarity][idx])
    : 0;
  const passive = pet.passiveId ? LEGENDARY_PASSIVES[pet.passiveId] ?? null : null;
  return {
    pet,
    level: bond.level,
    bond,
    attrs,
    bonusType: pet.bonusType,
    bonusPct,
    passive,
  };
}

export function computeStableBonuses(stable: StableState): {
  attrs: Attributes;
  deckBonuses: Partial<DeckBonusSummary>;
  activePet: PetComputedStats | null;
} {
  if (!stable.equippedPet || !stable.pets[stable.equippedPet]) {
    return {
      attrs: { str: 0, int: 0, con: 0, per: 0 },
      deckBonuses: {},
      activePet: null,
    };
  }
  const bondXp = stable.petBondXp?.[stable.equippedPet] ?? 0;
  const activePet = computePetStats(stable.equippedPet, bondXp);
  if (!activePet) {
    return {
      attrs: { str: 0, int: 0, con: 0, per: 0 },
      deckBonuses: {},
      activePet: null,
    };
  }
  const deckBonuses: Partial<DeckBonusSummary> = {};
  if (activePet.bonusType && activePet.bonusPct > 0) {
    deckBonuses[activePet.bonusType] = activePet.bonusPct;
  }
  return {
    attrs: activePet.attrs,
    deckBonuses,
    activePet,
  };
}

export function grantLocalBondXp(
  stable: StableState,
  rawAmount: number,
  todayStr: string,
  respectDailyCap = true
): { nextStable: StableState; gained: number; leveledUp: boolean; newLevel: number; petName?: string } {
  const petId = stable.equippedPet;
  if (!petId || !stable.pets[petId] || rawAmount <= 0) {
    return { nextStable: stable, gained: 0, leveledUp: false, newLevel: 1 };
  }
  const pet = getPetById(petId);
  if (!pet) return { nextStable: stable, gained: 0, leveledUp: false, newLevel: 1 };

  const currentDaily = stable.dailyBondDate === todayStr ? (stable.dailyBondXp ?? 0) : 0;
  const gained = respectDailyCap
    ? Math.max(0, Math.min(rawAmount, BOND_XP_DAILY_CAP - currentDaily))
    : rawAmount;
  if (gained <= 0) {
    const curLvl = computePetLevel(stable.petBondXp?.[petId] ?? 0, pet.rarity).level;
    return { nextStable: stable, gained: 0, leveledUp: false, newLevel: curLvl, petName: pet.name };
  }

  const oldXp = stable.petBondXp?.[petId] ?? 0;
  const oldLevel = computePetLevel(oldXp, pet.rarity).level;
  const newXp = oldXp + gained;
  const newLevel = computePetLevel(newXp, pet.rarity).level;

  return {
    nextStable: {
      ...stable,
      petBondXp: { ...(stable.petBondXp ?? {}), [petId]: newXp },
      dailyBondXp: respectDailyCap ? currentDaily + gained : currentDaily,
      dailyBondDate: todayStr,
    },
    gained,
    leveledUp: newLevel > oldLevel,
    newLevel,
    petName: pet.name,
  };
}

const SPECIAL_PET_FILENAMES: Record<string, string> = {
  'Gryphon-Gryphatrice': 'BackerOnly-Pet-Gryphatrice.gif',
  'Gryphatrice-Jubilant': 'Pet-Gryphatrice-Jubilant.gif',
};

export function getPetSpritePath(petId: string): string {
  const fileName = SPECIAL_PET_FILENAMES[petId] ?? `Pet-${petId}.png`;
  return LOCAL_SPRITES.has(fileName)
    ? `/sprites/${fileName}`
    : `${HABITICA_CDN}/${fileName}`;
}

export function formatPetName(petId: string): string {
  return PET_BY_ID.get(petId)?.name ?? petId;
}

export function pickRandomUnownedPet(
  ownedPets: Record<string, number | boolean>
): string | null {
  const unowned = ALL_PET_IDS.filter((id) => ownedPets[id] === undefined);
  if (unowned.length === 0) return null;
  return unowned[Math.floor(Math.random() * unowned.length)];
}

/**
 * Choque local (espelho exato da RPC hatch_egg com Pity 45/120 e 100% anti-duplicata).
 */
export function hatchPetsLocal(
  stable: StableState,
  count = 1
): {
  nextStable: StableState;
  hatched: PetCatalogEntry[];
  allOwned: boolean;
} {
  let eggs = stable.eggs;
  let potions = stable.potions;
  const pets = { ...stable.pets };
  let pityEpic = stable.pityEpic ?? 0;
  let pityLegendary = stable.pityLegendary ?? 0;
  let equippedPet = stable.equippedPet;
  const hatched: PetCatalogEntry[] = [];
  let allOwned = false;

  const safeCount = Math.max(1, Math.min(10, Math.floor(count)));

  for (let i = 0; i < safeCount; i++) {
    if (eggs <= 0 || potions <= 0) break;
    const unownedByRarity: Record<PetRarity, PetCatalogEntry[]> = {
      common: [],
      uncommon: [],
      rare: [],
      epic: [],
      legendary: [],
    };
    let totalUnowned = 0;
    for (const p of PET_CATALOG) {
      if (!pets[p.id]) {
        unownedByRarity[p.rarity].push(p);
        totalUnowned++;
      }
    }
    if (totalUnowned === 0) {
      allOwned = true;
      break;
    }

    let rolledRarity: PetRarity;
    if (pityLegendary >= PET_PITY_LEGENDARY_HARD - 1) {
      rolledRarity = 'legendary';
    } else {
      const legExtra =
        pityLegendary >= PET_PITY_LEGENDARY_SOFT - 1
          ? (pityLegendary - (PET_PITY_LEGENDARY_SOFT - 2)) * 3.0
          : 0;
      const wLeg = Math.min(100, PET_RARITY_WEIGHTS.legendary + legExtra);
      if (pityEpic >= PET_PITY_EPIC_THRESHOLD) {
        const wEpic = PET_RARITY_WEIGHTS.epic;
        const r = Math.random() * (wEpic + wLeg);
        rolledRarity = r < wLeg ? 'legendary' : 'epic';
      } else {
        const scale = (100 - wLeg) / (100 - PET_RARITY_WEIGHTS.legendary);
        const wCom = PET_RARITY_WEIGHTS.common * scale;
        const wUnc = PET_RARITY_WEIGHTS.uncommon * scale;
        const wRar = PET_RARITY_WEIGHTS.rare * scale;
        const wEpi = PET_RARITY_WEIGHTS.epic * scale;
        const r = Math.random() * 100;
        if (r < wLeg) rolledRarity = 'legendary';
        else if (r < wLeg + wEpi) rolledRarity = 'epic';
        else if (r < wLeg + wEpi + wRar) rolledRarity = 'rare';
        else if (r < wLeg + wEpi + wRar + wUnc) rolledRarity = 'uncommon';
        else rolledRarity = 'common';
      }
    }

    // Promoção automática se a raridade sorteada estiver 100% completa
    let targetIdx = PET_RARITY_ORDER.indexOf(rolledRarity);
    let pool = unownedByRarity[rolledRarity];
    if (pool.length === 0) {
      for (let up = targetIdx + 1; up < PET_RARITY_ORDER.length; up++) {
        if (unownedByRarity[PET_RARITY_ORDER[up]].length > 0) {
          pool = unownedByRarity[PET_RARITY_ORDER[up]];
          break;
        }
      }
      if (pool.length === 0) {
        for (let down = targetIdx - 1; down >= 0; down--) {
          if (unownedByRarity[PET_RARITY_ORDER[down]].length > 0) {
            pool = unownedByRarity[PET_RARITY_ORDER[down]];
            break;
          }
        }
      }
    }

    const picked = pool[Math.floor(Math.random() * pool.length)];
    eggs -= 1;
    potions -= 1;
    pets[picked.id] = 1;
    hatched.push(picked);

    if (!equippedPet) equippedPet = picked.id;

    if (picked.rarity === 'legendary') {
      pityLegendary = 0;
      pityEpic = 0;
    } else if (picked.rarity === 'epic') {
      pityEpic = 0;
      pityLegendary += 1;
    } else {
      pityEpic += 1;
      pityLegendary += 1;
    }
  }

  return {
    nextStable: {
      ...stable,
      eggs,
      potions,
      pets,
      equippedPet,
      pityEpic,
      pityLegendary,
    },
    hatched,
    allOwned,
  };
}

export function rollTaskDrop(
  per = 0,
  effortFactor = 1.5,
  dropChancePct = 0
):
  | { kind: 'egg'; label: string }
  | { kind: 'potion'; label: string }
  | null {
  const chance = computeEffortScaledDropChance(per, effortFactor, dropChancePct);
  if (Math.random() > chance) return null;

  return Math.random() < 0.5
    ? { kind: 'egg', label: 'Ovo' }
    : { kind: 'potion', label: 'Poção de Chocar' };
}

export const SPECIES_LABELS_PT: Record<string, string> = {
  Alligator: 'Jacaré',
  Alpaca: 'Alpaca',
  Armadillo: 'Tatu',
  Axolotl: 'Axolote',
  Badger: 'Texugo',
  Bear: 'Urso (Especial)',
  BearCub: 'Filhote de Urso',
  Beetle: 'Besouro',
  Bunny: 'Coelho',
  Butterfly: 'Borboleta',
  Cactus: 'Cacto',
  Cat: 'Gato',
  Chameleon: 'Camaleão',
  Cheetah: 'Guepardo',
  Cow: 'Vaca',
  Crab: 'Caranguejo',
  Cuttlefish: 'Siba',
  Deer: 'Cervo',
  Dog: 'Cachorro',
  Dolphin: 'Golfinho',
  Dragon: 'Dragão',
  Egg: 'Ovo',
  Falcon: 'Falcão',
  Ferret: 'Furão',
  FlyingPig: 'Porco Voador',
  Fox: 'Raposa',
  Frog: 'Sapo',
  Giraffe: 'Girafa',
  Gryphatrice: 'Grifaleão-Real',
  Gryphon: 'Grifo',
  GuineaPig: 'Porquinho-da-Índia',
  Hedgehog: 'Ouriço',
  Hippo: 'Hipopótamo',
  Hippogriff: 'Hipogrifo',
  Horse: 'Cavalo',
  Jackalope: 'Jackalope',
  JackOLantern: 'Abóbora (Halloween)',
  Kangaroo: 'Canguru',
  Lion: 'Leão (Especial)',
  LionCub: 'Filhote de Leão',
  MagicalBee: 'Abelha Mágica',
  Mammoth: 'Mamute',
  MantisShrimp: 'Camarão-Louva-a-Deus',
  Monkey: 'Macaco',
  Nudibranch: 'Nudibrânquio',
  Octopus: 'Polvo',
  Orca: 'Orca',
  Otter: 'Lontra',
  Owl: 'Coruja',
  PandaCub: 'Filhote de Panda',
  Parrot: 'Papagaio',
  Peacock: 'Pavão',
  Penguin: 'Pinguim',
  Phoenix: 'Fênix',
  Platypus: 'Ornitorrinco',
  Pterodactyl: 'Pterodáctilo',
  Raccoon: 'Guaxinim',
  Rat: 'Rato',
  Robot: 'Robô',
  Rock: 'Pedra',
  Rooster: 'Galo',
  Sabretooth: 'Tigre-Dentes-de-Sabre',
  SeaSerpent: 'Serpente Marinha',
  Seahorse: 'Cavalo-Marinho',
  Sheep: 'Ovelha',
  Slime: 'Slime',
  Sloth: 'Preguiça',
  Snail: 'Caracol',
  Snake: 'Cobra',
  Spider: 'Aranha',
  Squirrel: 'Esquilo',
  TRex: 'T-Rex',
  Tiger: 'Tigre (Especial)',
  TigerCub: 'Filhote de Tigre',
  Treeling: 'Broto de Árvore',
  Triceratops: 'Triceratops',
  Turkey: 'Peru',
  Turtle: 'Tartaruga',
  Unicorn: 'Unicórnio',
  Velociraptor: 'Velociraptor',
  Whale: 'Baleia',
  Wolf: 'Lobo',
  Yarn: 'Novelo de Lã',
};

export const POTION_LABELS_PT: Record<string, string> = {
  Alien: 'Alienígena',
  Amber: 'Âmbar',
  Aquatic: 'Aquático',
  Aurora: 'Aurora',
  AutumnLeaf: 'Folha de Outono',
  Balloon: 'Balão',
  Base: 'Base (Padrão)',
  BirchBark: 'Casca de Bétula',
  BlackPearl: 'Pérola Negra',
  Bronze: 'Bronze',
  Celestial: 'Celestial',
  Cerberus: 'Cérbero',
  CottonCandyBlue: 'Algodão-Doce Azul',
  CottonCandyPink: 'Algodão-Doce Rosa',
  Cryptid: 'Críptico',
  Cupid: 'Cupido',
  Desert: 'Deserto',
  Dessert: 'Sobremesa',
  Ember: 'Brasa',
  Fairy: 'Fada',
  Floral: 'Floral',
  Fluorite: 'Fluorita',
  Frost: 'Geada',
  Fungi: 'Fungo',
  Ghost: 'Fantasma',
  Gilded: 'Dourado Real',
  Gingerbread: 'Biscoito de Gengibre',
  Glass: 'Vidro',
  Glow: 'Brilhante',
  Golden: 'Dourado',
  Gryphatrice: 'Grifaleão',
  Holly: 'Azevinho',
  Hopeful: 'Esperança',
  Hydra: 'Hidra',
  IcySnow: 'Neve Gelada',
  Jade: 'Jade',
  Jubilant: 'Jubiloso',
  Koi: 'Carpa Koi',
  Moonglow: 'Brilho Lunar',
  MossyStone: 'Pedra com Musgo',
  Onyx: 'Ônix',
  Opal: 'Opala',
  Peppermint: 'Hortelã',
  PinkMarble: 'Mármore Rosa',
  Polar: 'Polar',
  PolkaDot: 'Bolinhas',
  Porcelain: 'Porcelana',
  Rainbow: 'Arco-Íris',
  Red: 'Escarlate (Vermelho)',
  RoseGold: 'Ouro Rosé',
  RoseQuartz: 'Quartzo Rosa',
  RoyalPurple: 'Roxo Real',
  Ruby: 'Rubi',
  SandSculpture: 'Escultura de Areia',
  Shade: 'Sombrio (Preto)',
  Shadow: 'Sombra',
  Shimmer: 'Cintilante',
  Silver: 'Prata',
  Skeleton: 'Esqueleto',
  SolarSystem: 'Sistema Solar',
  Spooky: 'Assustador',
  StainedGlass: 'Vitral',
  Sunset: 'Pôr do Sol',
  Sunshine: 'Raio de Sol',
  TeaShop: 'Casa de Chá',
  Thunderstorm: 'Tempestade',
  Turquoise: 'Turquesa',
  Vampire: 'Vampiro',
  Veggie: 'Vegetal',
  Veteran: 'Veterano',
  VirtualPet: 'Pet Virtual',
  Watery: 'Aquoso',
  White: 'Das Neves (Branco)',
  Windup: 'Corda (Mecânico)',
  Zombie: 'Zumbi',
};

export function getSpeciesLabelPt(species: string): string {
  return SPECIES_LABELS_PT[species] ?? species;
}

export function getPotionLabelPt(potion: string): string {
  return POTION_LABELS_PT[potion] ?? potion;
}

export const PET_SPECIES_LIST: string[] = Array.from(
  new Set(PET_CATALOG.map((p) => p.species))
).sort((a, b) => getSpeciesLabelPt(a).localeCompare(getSpeciesLabelPt(b), 'pt-BR'));

export const PET_POTIONS_LIST: string[] = Array.from(
  new Set(PET_CATALOG.map((p) => p.potion))
).sort((a, b) => getPotionLabelPt(a).localeCompare(getPotionLabelPt(b), 'pt-BR'));
