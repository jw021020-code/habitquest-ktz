import type { PlayableHeroClass } from './items';
import { CLASS_CATALOG, CLASS_UNLOCK_LEVEL } from './classes';
import bossesCatalogRaw from './bosses-catalog.json';

export { CLASS_UNLOCK_LEVEL };

export type BossCategory =
  | 'unlockable'
  | 'pet'
  | 'hatchingPotion'
  | 'timeTravelers'
  | 'gold'
  | 'world';

export type SkillKind = 'damage' | 'heal' | 'gold' | 'buff' | 'stance';

export type PartySkillEffect =
  | 'heal_all'
  | 'mana_all'
  | 'buff_con'
  | 'buff_str'
  | 'buff_per'
  | 'boss_vulnerable'
  | 'boss_weaken';

export interface ClassSkill {
  id: string;
  name: string;
  description: string;
  mpCost: number;
  kind: SkillKind;
  isGroup?: boolean;
  partyEffect?: PartySkillEffect;
  dailyLimit?: number;
}

export interface BossDefinition {
  id: string;
  name: string;
  questTitle: string;
  lore: string;
  category: BossCategory;
  sprite: string;
  maxHp: number;
  attack: number;
  rewardGold: number;
  rewardXp: number;
  dropCount: number;
}

export const CLASS_INFO: Record<
  PlayableHeroClass,
  { label: string; subtitle: string; primaryAttr: string; badgeClass: string }
> = Object.fromEntries(
  Object.entries(CLASS_CATALOG).map(([key, def]) => [
    key,
    {
      label: def.label,
      subtitle: def.subtitle,
      primaryAttr: def.primaryAttr,
      badgeClass: def.badgeClass,
    },
  ])
) as Record<
  PlayableHeroClass,
  { label: string; subtitle: string; primaryAttr: string; badgeClass: string }
>;

export const CLASS_SKILLS: Record<PlayableHeroClass, ClassSkill[]> = {
  apprentice: [
    {
      id: 'improvised_strike',
      name: 'Golpe Improvisado',
      description: 'Golpe básico no Boss (STR/INT + nível), com -10% no contra-ataque.',
      mpCost: 14,
      kind: 'damage',
    },
    {
      id: 'quick_breath',
      name: 'Fôlego Rápido',
      description: 'Recupera Estamina imediata (CON + Poder de Skill).',
      mpCost: 14,
      kind: 'heal',
    },
  ],
  healer: [
    {
      id: 'shield_bash',
      name: 'Golpe de Escudo',
      description: 'Causa dano no Boss (CON + STR + nível) e reduz em 50% o contra-ataque.',
      mpCost: 16,
      kind: 'damage',
    },
    {
      id: 'guild_wall',
      name: 'Muralha da Guilda',
      description: 'Cura Estamina sua e de toda a KTZ + gera Assistência e Ouro.',
      mpCost: 20,
      kind: 'heal',
      isGroup: true,
      partyEffect: 'heal_all',
      dailyLimit: 2,
    },
    {
      id: 'defensive_stance',
      name: 'Voto do Guardião',
      description: '3 cargas: -50% perda de Estamina nas próximas 3 ações e gera Assistência por ação.',
      mpCost: 16,
      kind: 'stance',
    },
    {
      id: 'guild_bastion',
      name: 'Bastião da Guilda',
      description: 'Aumenta a CON de toda a KTZ até o Boss cair + gera Assistência e Ouro.',
      mpCost: 24,
      kind: 'buff',
      isGroup: true,
      partyEffect: 'buff_con',
    },
  ],
  warrior: [
    {
      id: 'heavy_slash',
      name: 'Corte Pesado',
      description: 'Golpe bruto de alto impacto no Boss (STR + CON + nível).',
      mpCost: 20,
      kind: 'damage',
    },
    {
      id: 'sure_strike',
      name: 'Fúria do Treino',
      description: 'Próximo ataque tem Crítico Garantido (ignora Exaustão) e +25% dano extra em Treino Físico.',
      mpCost: 18,
      kind: 'stance',
    },
    {
      id: 'guard_break',
      name: 'Quebra-Guarda',
      description: 'Causa dano no Boss e aplica Vulnerável (+20% dano de toda a KTZ) + Assistência e Ouro.',
      mpCost: 22,
      kind: 'damage',
      isGroup: true,
      partyEffect: 'boss_vulnerable',
    },
    {
      id: 'war_cry',
      name: 'Grito de Guerra',
      description: 'Aumenta a STR de toda a KTZ até o Boss cair + gera Assistência e Ouro.',
      mpCost: 24,
      kind: 'buff',
      isGroup: true,
      partyEffect: 'buff_str',
    },
  ],
  rogue: [
    {
      id: 'agile_dash',
      name: 'Investida Ágil',
      description: 'Golpe veloz no Boss (PER + STR + nível) com 50% de chance de esquivar o contra-ataque.',
      mpCost: 16,
      kind: 'damage',
    },
    {
      id: 'opportunist_loot',
      name: 'Saque Oportunista',
      description: 'Garante Ouro imediato (PER + nível), chance de Ovo/Poção e Assistência.',
      mpCost: 18,
      kind: 'gold',
      dailyLimit: 2,
    },
    {
      id: 'shadow_steps',
      name: 'Passos Sombrios',
      description: '3 cargas: +20% Crítico, -40% perda de Estamina e +15% Ouro nas próximas 3 ações.',
      mpCost: 16,
      kind: 'stance',
    },
    {
      id: 'mark_prey',
      name: 'Marcar Presa',
      description: 'Aumenta a PER de toda a KTZ até o Boss cair + gera Assistência e Ouro.',
      mpCost: 24,
      kind: 'buff',
      isGroup: true,
      partyEffect: 'buff_per',
    },
  ],
  wizard: [
    {
      id: 'arcane_bolt',
      name: 'Raio Arcano',
      description: 'Disparo arcano no Boss (INT + PER + nível) com -10% no contra-ataque.',
      mpCost: 18,
      kind: 'damage',
    },
    {
      id: 'arcane_overcharge',
      name: 'Sobrecarga Arcana',
      description: 'Prepara o próximo Estudo (ou Raio Arcano) com bônus massivo de dano ao Boss e ignora Exaustão.',
      mpCost: 20,
      kind: 'stance',
    },
    {
      id: 'ethereal_wave',
      name: 'Onda Etérea',
      description: 'Restaura MP dos aliados da KTZ (não afeta a si mesmo) + gera Assistência e Ouro.',
      mpCost: 24,
      kind: 'heal',
      isGroup: true,
      partyEffect: 'mana_all',
      dailyLimit: 2,
    },
    {
      id: 'curse_weakness',
      name: 'Maldição da Fraqueza',
      description: 'Enfraquece o Boss (-25% ataque contra toda a KTZ) + gera Assistência e Ouro.',
      mpCost: 20,
      kind: 'buff',
      isGroup: true,
      partyEffect: 'boss_weaken',
    },
  ],
};

const SKILL_BY_ID = new Map<string, { classId: PlayableHeroClass; skill: ClassSkill }>(
  (Object.entries(CLASS_SKILLS) as [PlayableHeroClass, ClassSkill[]][]).flatMap(
    ([classId, skills]) => skills.map((skill) => [skill.id, { classId, skill }])
  )
);

export function getSkillById(
  skillId?: string
): { classId: PlayableHeroClass; skill: ClassSkill } | undefined {
  if (!skillId) return undefined;
  return SKILL_BY_ID.get(skillId);
}

export const BOSS_CATALOG: BossDefinition[] = bossesCatalogRaw as BossDefinition[];

const BOSS_BY_ID = new Map<string, BossDefinition>(
  BOSS_CATALOG.map((b) => [b.id, b])
);

export function getBossById(id?: string): BossDefinition | undefined {
  if (!id) return undefined;
  return BOSS_BY_ID.get(id);
}

export function getBossAtIndexAndCycle(idx: number, cycle: number): BossDefinition {
  const safeIdx = ((idx % BOSS_CATALOG.length) + BOSS_CATALOG.length) % BOSS_CATALOG.length;
  const safeCycle = Math.max(0, cycle);
  const base = BOSS_CATALOG[safeIdx];
  const guildHpMult = base.maxHp >= 10000 ? 3.0 : 5.5 + safeIdx * 0.18;
  const cycleHpMult = 1 + safeCycle * 0.6;

  return {
    ...base,
    name: safeCycle > 0 ? `${base.name} (Ciclo ${safeCycle + 1})` : base.name,
    maxHp: Math.round((base.maxHp * guildHpMult * cycleHpMult) / 50) * 50,
    attack: Math.round((base.attack + Math.floor(safeIdx * 0.18)) * (1 + safeCycle * 0.25)),
    rewardGold: Math.round(base.rewardGold * 2.5 * (1 + safeCycle * 0.4)),
    rewardXp: Math.round(base.rewardXp * 1.5 * (1 + safeCycle * 0.35)),
    dropCount: Math.max(2, base.dropCount + 1),
  };
}

/**
 * Retorna o Boss progressivo para o estágio atual (1..101 no Ciclo 1, depois Ciclo 2, etc.).
 */
export function getProgressiveBoss(stage: number): BossDefinition {
  const safeStage = Math.max(1, stage);
  const idx = (safeStage - 1) % BOSS_CATALOG.length;
  const cycle = Math.floor((safeStage - 1) / BOSS_CATALOG.length);
  return getBossAtIndexAndCycle(idx, cycle);
}

export type BossContributionTierId = 'absent' | 'support' | 'frontline' | 'vanguard' | 'mvp';

export interface BossContributionReward {
  tierId: BossContributionTierId;
  label: string;
  badge: string;
  damagePct: number;
  xp: number;
  gold: number;
  drops: number;
  equipMode: 'none' | 'support' | 'frontline' | 'vanguard' | 'mvp';
}

export interface BossContributionTierSummary {
  tierId: BossContributionTierId;
  label: string;
  shortLabel: string;
  badge: string;
  requirementLabel: string;
  minPct: number;
  minPoints: number;
  xp: number;
  gold: number;
  drops: number;
  equipDropChancePct: number;
  equipRaritySummary: string;
  equipMode: 'none' | 'support' | 'frontline' | 'vanguard' | 'mvp';
}

interface TierSpec {
  tierId: BossContributionTierId;
  label: string;
  shortLabel: string;
  badge: string;
  requirementLabel: string;
  minPct: number;
  xpMult: number;
  goldMult: number;
  drops: number;
  equipMode: 'none' | 'support' | 'frontline' | 'vanguard' | 'mvp';
}

const BOSS_CONTRIBUTION_TIERS: TierSpec[] = [
  {
    tierId: 'absent',
    label: 'Ausente',
    shortLabel: 'Ausente',
    badge: '😴 Ausente',
    requirementLabel: '0%',
    minPct: 0,
    xpMult: 0.5,
    goldMult: 0,
    drops: 0,
    equipMode: 'none',
  },
  {
    tierId: 'support',
    label: 'Apoio',
    shortLabel: 'Apoio',
    badge: '🥉 Apoio',
    requirementLabel: '> 0% – 9,9%',
    minPct: 0.1,
    xpMult: 1.0,
    goldMult: 0.75,
    drops: 1,
    equipMode: 'support',
  },
  {
    tierId: 'frontline',
    label: 'Linha de Frente',
    shortLabel: 'Frente',
    badge: '🥈 Linha de Frente',
    requirementLabel: '10% – 24,9%',
    minPct: 10,
    xpMult: 1.15,
    goldMult: 1.1,
    drops: 2,
    equipMode: 'frontline',
  },
  {
    tierId: 'vanguard',
    label: 'Vanguarda',
    shortLabel: 'Vanguarda',
    badge: '🥇 Vanguarda',
    requirementLabel: '25% – 39,9%',
    minPct: 25,
    xpMult: 1.3,
    goldMult: 1.4,
    drops: 3,
    equipMode: 'vanguard',
  },
  {
    tierId: 'mvp',
    label: 'MVP do Boss',
    shortLabel: 'MVP',
    badge: '👑 MVP',
    requirementLabel: '40%+',
    minPct: 40,
    xpMult: 1.5,
    goldMult: 1.75,
    drops: 3,
    equipMode: 'mvp',
  },
];

function getTierEquipPreview(
  equipMode: TierSpec['equipMode'],
  bossStage: number
): { chancePct: number; raritySummary: string } {
  if (equipMode === 'none') {
    return { chancePct: 0, raritySummary: 'Sem drop' };
  }
  const baseChance = bossStage >= 61 ? 1.0 : bossStage >= 26 ? 0.75 : 0.55;
  const chanceMult =
    equipMode === 'support' ? 0.6 : equipMode === 'vanguard' ? 1.3 : equipMode === 'mvp' ? 2.0 : 1.0;
  const finalChance = equipMode === 'mvp' ? 1.0 : Math.min(1.0, baseChance * chanceMult);
  const chancePct = Math.round(finalChance * 100);

  if (equipMode === 'mvp') {
    return { chancePct, raritySummary: bossStage >= 26 ? 'Épico / Lendário+' : 'Épico / Lendário' };
  }
  if (equipMode === 'vanguard') {
    return { chancePct, raritySummary: bossStage >= 26 ? 'Raro / Épico+' : 'Raro / Épico' };
  }
  return {
    chancePct,
    raritySummary: bossStage >= 61 ? 'Raro / Épico+' : bossStage >= 26 ? 'Raro / Épico' : 'Raro / Épico',
  };
}

/**
 * Retorna todas as 5 faixas de contribuição calculadas para o Boss atual.
 */
export function getBossContributionTiers(
  bossMaxHp: number,
  baseXp: number,
  baseGold: number,
  bossStage = 1
): BossContributionTierSummary[] {
  const safeMaxHp = Math.max(1, bossMaxHp);
  return BOSS_CONTRIBUTION_TIERS.map((spec) => {
    const equip = getTierEquipPreview(spec.equipMode, bossStage);
    const minPoints =
      spec.tierId === 'absent'
        ? 0
        : spec.tierId === 'support'
          ? 1
          : Math.ceil((spec.minPct / 100) * safeMaxHp);
    return {
      tierId: spec.tierId,
      label: spec.label,
      shortLabel: spec.shortLabel,
      badge: spec.badge,
      requirementLabel: spec.requirementLabel,
      minPct: spec.minPct,
      minPoints,
      xp: Math.max(1, Math.round(baseXp * spec.xpMult)),
      gold: spec.goldMult <= 0 ? 0 : Math.max(1, Math.round(baseGold * spec.goldMult)),
      drops: spec.drops,
      equipDropChancePct: equip.chancePct,
      equipRaritySummary: equip.raritySummary,
      equipMode: spec.equipMode,
    };
  });
}

/**
 * Calcula quanto falta para alcançar a próxima faixa de contribuição do Boss.
 */
export function getNextBossContributionTier(
  playerDamage: number,
  bossMaxHp: number,
  baseXp: number,
  baseGold: number,
  playerAssist = 0,
  bossStage = 1
): { nextTier: BossContributionTierSummary | null; pointsRemaining: number; totalContribution: number } {
  const safeMaxHp = Math.max(1, bossMaxHp);
  const safeDmg = Math.max(0, playerDamage);
  const cappedAssist = Math.min(Math.max(0, playerAssist), Math.round(safeMaxHp * 0.5));
  const totalContribution = safeDmg + cappedAssist;
  const current = getBossContributionReward(safeDmg, safeMaxHp, baseXp, baseGold, cappedAssist);
  const tiers = getBossContributionTiers(safeMaxHp, baseXp, baseGold, bossStage);
  const idx = tiers.findIndex((t) => t.tierId === current.tierId);
  if (idx < 0 || idx >= tiers.length - 1) {
    return { nextTier: null, pointsRemaining: 0, totalContribution };
  }
  const nextTier = tiers[idx + 1];
  const pointsRemaining = Math.max(1, nextTier.minPoints - totalContribution);
  return { nextTier, pointsRemaining, totalContribution };
}

/**
 * Calcula a recompensa individual de um Boss derrotado conforme o % de contribuição
 * (Dano Direto + Pontos de Assistência até o teto de 50% do HP do Boss).
 */
export function getBossContributionReward(
  playerDamage: number,
  bossMaxHp: number,
  baseXp: number,
  baseGold: number,
  playerAssist = 0
): BossContributionReward {
  const safeMaxHp = Math.max(1, bossMaxHp);
  const safeDmg = Math.max(0, playerDamage);
  const cappedAssist = Math.min(Math.max(0, playerAssist), Math.round(safeMaxHp * 0.5));
  const totalContribution = safeDmg + cappedAssist;
  const damagePct = Math.min(100, Math.round((totalContribution / safeMaxHp) * 1000) / 10);

  let specIndex = 4;
  if (totalContribution <= 0) specIndex = 0;
  else if (damagePct < 10) specIndex = 1;
  else if (damagePct < 25) specIndex = 2;
  else if (damagePct < 40) specIndex = 3;

  const spec = BOSS_CONTRIBUTION_TIERS[specIndex];
  return {
    tierId: spec.tierId,
    label: spec.label,
    badge: spec.badge,
    damagePct: totalContribution <= 0 ? 0 : damagePct,
    xp: Math.max(1, Math.round(baseXp * spec.xpMult)),
    gold: spec.goldMult <= 0 ? 0 : Math.max(1, Math.round(baseGold * spec.goldMult)),
    drops: spec.drops,
    equipMode: spec.equipMode,
  };
}
