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

export type BossDefenseArchetype = 'armored' | 'arcane' | 'balanced' | 'colossus';

export type SkillKind = 'damage' | 'heal' | 'gold' | 'buff' | 'stance';

export interface SkillDamageProfile {
  physical?: number;
  magic?: number;
  trueDmg?: number;
}

export type PartySkillEffect =
  | 'heal_all'
  | 'mana_all'
  | 'buff_con'
  | 'buff_str'
  | 'buff_per'
  | 'buff_str_con'
  | 'buff_con_per'
  | 'buff_per_str'
  | 'boss_vulnerable'
  | 'boss_weaken'
  | 'armor_shred'
  | 'mr_shred'
  | 'hybrid_shred'
  | 'boss_paralyze'
  | 'boss_blind';

export interface ClassSkill {
  id: string;
  name: string;
  description: string;
  mpCost: number;
  kind: SkillKind;
  damageProfile?: SkillDamageProfile;
  isGroup?: boolean;
  partyEffect?: PartySkillEffect;
  dailyLimit?: number;
  goldCostScale?: boolean;
  usesEffortCharges?: number;
}

export interface BossDefinition {
  id: string;
  name: string;
  questTitle: string;
  lore: string;
  category: BossCategory;
  defenseArchetype?: BossDefenseArchetype;
  physicalArmor?: number;
  magicResist?: number;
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
      damageProfile: { physical: 1.0 },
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
      damageProfile: { physical: 1.0 },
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
      damageProfile: { physical: 1.0 },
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
      damageProfile: { physical: 1.0 },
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
      damageProfile: { physical: 1.0 },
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
      damageProfile: { magic: 1.0 },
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

  // ===========================================================================
  // TIER 2 — RAMO ESPADACHIM (warrior)
  // ===========================================================================
  berserker: [
    {
      id: 'brutal_cleave',
      name: 'Machadada Brutal',
      description: 'Golpe físico pesado (STR + nível), amplificado por Fúria Acumulada.',
      mpCost: 20,
      kind: 'damage',
      damageProfile: { physical: 1.0 },
    },
    {
      id: 'advanced_training_fury',
      name: 'Fúria do Treino Avançada',
      description: 'Próximo Treino Físico ganha Crítico Garantido (1.90x), +35% dano, ignora Exaustão e gera +1 Carga de Esforço.',
      mpCost: 18,
      kind: 'stance',
    },
    {
      id: 'rend_flesh',
      name: 'Fender a Carne',
      description: 'Golpe de execução. Com 2 Cargas de Esforço, converte 40% em Dano Verdadeiro (ignora ARM).',
      mpCost: 24,
      kind: 'damage',
      damageProfile: { physical: 0.6, trueDmg: 0.4 },
      usesEffortCharges: 2,
    },
    {
      id: 'carnage_howl',
      name: 'Uivo da Carnificina',
      description: 'Aumenta a STR de toda a KTZ (teto +25) e concede +5% Crítico ao grupo até o Boss cair + Assistência e Ouro.',
      mpCost: 24,
      kind: 'buff',
      isGroup: true,
      partyEffect: 'buff_str',
    },
  ],
  knight: [
    {
      id: 'steel_charge',
      name: 'Investida de Aço',
      description: 'Golpe físico (STR + CON + nível) com -40% de contra-ataque recebido.',
      mpCost: 18,
      kind: 'damage',
      damageProfile: { physical: 1.0 },
    },
    {
      id: 'iron_discipline',
      name: 'Disciplina de Ferro',
      description: 'Próximo Treino Físico ganha Crítico Garantido (1.90x) +20% dano e ativa 2 cargas defensivas (-40% STA).',
      mpCost: 18,
      kind: 'stance',
    },
    {
      id: 'shatter_armor',
      name: 'Estilhaçar Armadura',
      description: 'Causa dano físico e aplica Quebra de Armadura (-35% ARM) + Vulnerável (+20% dano KTZ) + alta Assistência.',
      mpCost: 22,
      kind: 'damage',
      damageProfile: { physical: 1.0 },
      isGroup: true,
      partyEffect: 'armor_shred',
    },
    {
      id: 'war_banner',
      name: 'Estandarte de Guerra',
      description: 'Buff duplo de STR (+6..+9) e CON (+6..+9) para toda a KTZ até o Boss cair + alta Assistência e Ouro.',
      mpCost: 24,
      kind: 'buff',
      isGroup: true,
      partyEffect: 'buff_str_con',
    },
  ],
  arcane_blade: [
    {
      id: 'runic_slash',
      name: 'Corte Rúnico',
      description: 'Golpe misto (70% Físico / 30% Mágico, STR + INT) com -10% de contra-ataque.',
      mpCost: 18,
      kind: 'damage',
      damageProfile: { physical: 0.7, magic: 0.3 },
    },
    {
      id: 'blade_of_discipline',
      name: 'Lâmina da Disciplina',
      description: 'Treino ganha Crítico (1.90x) +25% dano; Estudo válido ganha +30% dano. Ignora Exaustão e ativa Ressonância.',
      mpCost: 18,
      kind: 'stance',
    },
    {
      id: 'rupture_seal',
      name: 'Selo de Ruptura',
      description: 'Golpe misto (70% Fís / 30% Mág) que aplica Quebra de RM (-35% RM) + Assistência (+15% dano se Ressonância ativa).',
      mpCost: 22,
      kind: 'damage',
      damageProfile: { physical: 0.7, magic: 0.3 },
      isGroup: true,
      partyEffect: 'mr_shred',
    },
    {
      id: 'song_of_blades',
      name: 'Cântico das Lâminas',
      description: 'Concede STR (+6..+9) e +10% Poder de Skills para toda a KTZ até o Boss cair + Assistência e Ouro.',
      mpCost: 24,
      kind: 'buff',
      isGroup: true,
      partyEffect: 'buff_str',
    },
  ],

  // ===========================================================================
  // TIER 2 — RAMO ESCUDEIRO (healer)
  // ===========================================================================
  guardian: [
    {
      id: 'bulwark_impact',
      name: 'Impacto da Muralha',
      description: 'Golpe físico (CON + STR + nível) com -60% de contra-ataque recebido e Assistência extra.',
      mpCost: 16,
      kind: 'damage',
      damageProfile: { physical: 1.0 },
    },
    {
      id: 'unyielding_aegis',
      name: 'Égide Inabalável',
      description: '3 cargas de -60% perda de STA, alta Assistência por ação e recupera +8 STA própria por ação.',
      mpCost: 16,
      kind: 'stance',
    },
    {
      id: 'iron_refuge',
      name: 'Refúgio de Ferro',
      description: 'Cura Estamina de toda a KTZ e concede 1 carga leve de proteção (-25% perda de STA) aos aliados.',
      mpCost: 20,
      kind: 'heal',
      isGroup: true,
      partyEffect: 'heal_all',
      dailyLimit: 2,
    },
    {
      id: 'ktz_fortress',
      name: 'Fortaleza da KTZ',
      description: 'Forte buff de CON para toda a KTZ até o Boss cair (teto +25) + alta Assistência e Ouro.',
      mpCost: 24,
      kind: 'buff',
      isGroup: true,
      partyEffect: 'buff_con',
    },
  ],
  oracle: [
    {
      id: 'luminous_judgment',
      name: 'Julgamento Luminoso',
      description: 'Disparo sagrado 100% Mágico (CON + INT) com -45% de contra-ataque — atravessa ARM alta.',
      mpCost: 16,
      kind: 'damage',
      damageProfile: { magic: 1.0 },
    },
    {
      id: 'light_meditation',
      name: 'Meditação da Luz',
      description: 'Prepara próximo Estudo válido (-50% perda STA, +20% dano ao Boss) e ao concluir cura +15 STA na KTZ.',
      mpCost: 18,
      kind: 'stance',
    },
    {
      id: 'restoring_light',
      name: 'Luz Restauradora',
      description: 'A maior cura em grupo (CON + INT) com +20 STA extras em aliados Exaustos + alta Assistência.',
      mpCost: 20,
      kind: 'heal',
      isGroup: true,
      partyEffect: 'heal_all',
      dailyLimit: 2,
    },
    {
      id: 'guild_sanctuary',
      name: 'Santuário da Guilda',
      description: 'Aumenta CON (+6..+9) de toda a KTZ e restaura +8 MP nos aliados (sujeito ao teto +24 MP/dia).',
      mpCost: 24,
      kind: 'buff',
      isGroup: true,
      partyEffect: 'buff_con',
      dailyLimit: 2,
    },
  ],
  templar: [
    {
      id: 'verdict_hammer',
      name: 'Martelo do Veredito',
      description: 'Golpe sagrado misto (60% Físico / 40% Mágico, CON + STR) com -45% de contra-ataque.',
      mpCost: 18,
      kind: 'damage',
      damageProfile: { physical: 0.6, magic: 0.4 },
    },
    {
      id: 'anvil_vow',
      name: 'Voto da Bigorna',
      description: 'Próximo Treino Físico ganha Crítico Garantido (1.75x) +25% dano e ativa 2 cargas defensivas (-50% STA).',
      mpCost: 18,
      kind: 'stance',
    },
    {
      id: 'redemption_flame',
      name: 'Chama da Redenção',
      description: 'Cura Estamina de toda a KTZ + bônus de resgate (+15 STA) em aliados com <30% STA + Assistência.',
      mpCost: 22,
      kind: 'heal',
      isGroup: true,
      partyEffect: 'heal_all',
      dailyLimit: 2,
    },
    {
      id: 'templar_oath',
      name: 'Juramento Templário',
      description: 'Concede CON (+6..+9) + Aura Sagrada (-15% perda de STA coletiva até o Boss cair) + Assistência.',
      mpCost: 24,
      kind: 'buff',
      isGroup: true,
      partyEffect: 'buff_con',
    },
  ],
  herald: [
    {
      id: 'impact_chord',
      name: 'Acorde de Impacto',
      description: 'Golpe sonoro misto (60% Físico / 40% Mágico, CON + PER) com -45% de contra-ataque.',
      mpCost: 16,
      kind: 'damage',
      damageProfile: { physical: 0.6, magic: 0.4 },
    },
    {
      id: 'discipline_march',
      name: 'Marcha da Disciplina',
      description: '3 cargas de -45% perda de STA, +15% Ouro e Assistência por ação nas próximas 3 atividades.',
      mpCost: 16,
      kind: 'stance',
    },
    {
      id: 'rallying_hymn',
      name: 'Hino de Alento',
      description: 'Cura Estamina de toda a KTZ + concede Ouro bônus (PER) e chance extra de Drop + alta Assistência.',
      mpCost: 20,
      kind: 'heal',
      isGroup: true,
      partyEffect: 'heal_all',
      dailyLimit: 2,
    },
    {
      id: 'victory_symphony',
      name: 'Sinfonia da Vitória',
      description: 'Buff duplo de CON (+6..+9) + PER (+6..+9) e aplica Vulnerável (+20% dano KTZ) + Assistência e Ouro.',
      mpCost: 24,
      kind: 'buff',
      isGroup: true,
      partyEffect: 'buff_con_per',
    },
  ],

  // ===========================================================================
  // TIER 2 — RAMO BATEDOR (rogue)
  // ===========================================================================
  assassin: [
    {
      id: 'shadow_cut',
      name: 'Corte Sombrio',
      description: 'Golpe letal (100% Físico, PER + STR) com 60% de chance de Esquiva do contra-ataque.',
      mpCost: 16,
      kind: 'damage',
      damageProfile: { physical: 1.0 },
    },
    {
      id: 'cloak_of_shadows',
      name: 'Manto das Sombras',
      description: '3 cargas: +25% Crítico, -50% perda STA, +15% Ouro e atividades válidas geram +1 Carga de Esforço.',
      mpCost: 16,
      kind: 'stance',
    },
    {
      id: 'poisoned_blade',
      name: 'Lâmina Envenenada',
      description: 'Aplica Precisão Reduzida (25% erro) + Ouro. Com 2 Cargas de Esforço, converte 50% em Dano Verdadeiro.',
      mpCost: 20,
      kind: 'damage',
      damageProfile: { physical: 0.5, trueDmg: 0.5 },
      isGroup: true,
      partyEffect: 'boss_blind',
      dailyLimit: 2,
      usesEffortCharges: 2,
    },
    {
      id: 'shadow_signal',
      name: 'Sinal das Sombras',
      description: 'Aumenta PER de toda a KTZ (teto +25) e concede +10% Esquiva coletiva até o Boss cair + Assistência.',
      mpCost: 24,
      kind: 'buff',
      isGroup: true,
      partyEffect: 'buff_per',
    },
  ],
  ranger: [
    {
      id: 'piercing_shot',
      name: 'Disparo Perfurante',
      description: 'Disparo (100% Físico, PER + STR) com -30% contra-ataque e penetração inata de 25% da ARM.',
      mpCost: 16,
      kind: 'damage',
      damageProfile: { physical: 1.0 },
    },
    {
      id: 'hunters_focus',
      name: 'Foco do Caçador',
      description: '2 cargas para atividades válidas: +25% Crítico, +20% dano ao Boss, -40% perda STA e +15% Ouro.',
      mpCost: 18,
      kind: 'stance',
    },
    {
      id: 'shieldbreaker_arrow',
      name: 'Flecha Quebra-Escudo',
      description: 'Disparo tático que aplica Quebra de Armadura (-35% ARM) + Ouro moderado + alta Assistência.',
      mpCost: 22,
      kind: 'damage',
      damageProfile: { physical: 1.0 },
      isGroup: true,
      partyEffect: 'armor_shred',
    },
    {
      id: 'target_locked',
      name: 'Alvo na Mira',
      description: 'Buff duplo de PER (+6..+9) + STR (+6..+9) e aplica Vulnerável (+20% dano KTZ) + Assistência e Ouro.',
      mpCost: 24,
      kind: 'buff',
      isGroup: true,
      partyEffect: 'buff_per_str',
    },
  ],
  treasure_hunter: [
    {
      id: 'mamonite_strike',
      name: 'Golpe Mamonita',
      description: 'Gasta Ouro escalonado (30 + floor(lv*0.6) GP, máx. 60 GP) para impacto físico massivo (1.38x) e 38% Esquiva.',
      mpCost: 18,
      kind: 'damage',
      damageProfile: { physical: 1.0 },
      dailyLimit: 3,
      goldCostScale: true,
    },
    {
      id: 'smugglers_route',
      name: 'Rota do Contrabando',
      description: '3 cargas nas próximas atividades: +30% Ouro extra, +15% Crítico e -40% perda de STA.',
      mpCost: 16,
      kind: 'stance',
    },
    {
      id: 'legendary_loot',
      name: 'Saque Lendário',
      description: 'O maior saque do jogo (até 90 GP), alta chance de Ovo/Poção, 25% chance de Fragmentos de Forja + Assistência.',
      mpCost: 18,
      kind: 'gold',
      dailyLimit: 2,
    },
    {
      id: 'shared_treasure',
      name: 'Tesouro Compartilhado',
      description: 'Aumenta PER de toda a KTZ (teto +25) e concede +15% Ouro bônus para a guilda contra o Boss atual.',
      mpCost: 24,
      kind: 'buff',
      isGroup: true,
      partyEffect: 'buff_per',
    },
  ],

  // ===========================================================================
  // TIER 2 — RAMO NOVIÇO ARCANO (wizard)
  // ===========================================================================
  arcane_conjuror: [
    {
      id: 'arcane_lance',
      name: 'Lança Arcana',
      description: 'Golpe 100% Mágico de maior scaling do Tier 2 (INT + Poder Irrestrito) com -10% de contra-ataque.',
      mpCost: 18,
      kind: 'damage',
      damageProfile: { magic: 1.0 },
    },
    {
      id: 'supreme_overcharge',
      name: 'Sobrecarga Suprema',
      description: 'Potencializa próximo Estudo válido (+45%..+60% dano) e ignora Exaustão — ou +45% no próximo golpe mágico.',
      mpCost: 20,
      kind: 'stance',
    },
    {
      id: 'ethereal_collapse',
      name: 'Colapso Etéreo',
      description: 'Explosão que aplica Quebra de RM (-35% RM). Com 2 Cargas de Esforço, converte 40% em Dano Verdadeiro.',
      mpCost: 24,
      kind: 'damage',
      damageProfile: { magic: 0.6, trueDmg: 0.4 },
      isGroup: true,
      partyEffect: 'mr_shred',
      dailyLimit: 2,
      usesEffortCharges: 2,
    },
    {
      id: 'power_trance',
      name: 'Transe de Poder',
      description: 'Ativa Transe Arcano pessoal (+15% dano mágico aditivo e +10% Crítico nas próximas 3 ações ofensivas).',
      mpCost: 22,
      kind: 'stance',
    },
  ],
  elementalist: [
    {
      id: 'elemental_storm',
      name: 'Tempestade Elemental',
      description: 'Disparo 100% Mágico (INT) com -15% contra-ataque e +10% dano extra contra Bosses sob controle.',
      mpCost: 18,
      kind: 'damage',
      damageProfile: { magic: 1.0 },
    },
    {
      id: 'elemental_attunement',
      name: 'Sintonia Elemental',
      description: 'Prepara próximo Estudo válido (+30% dano, ignora Exaustão) e ao concluir aplica Precisão Reduzida (30% erro).',
      mpCost: 18,
      kind: 'stance',
    },
    {
      id: 'thunder_chains',
      name: 'Correntes de Trovão',
      description: 'Aplica Paralisado (anula 3 contra-ataques, respeitando imunidade global) + restaura +10 MP nos aliados.',
      mpCost: 24,
      kind: 'buff',
      isGroup: true,
      partyEffect: 'boss_paralyze',
      dailyLimit: 2,
    },
    {
      id: 'frost_plague',
      name: 'Praga Gélida',
      description: 'Aplica Enfraquecido (-25% ataque do Boss) + Quebra de RM (-35% RM) até o Boss cair + alta Assistência.',
      mpCost: 22,
      kind: 'buff',
      isGroup: true,
      partyEffect: 'mr_shred',
    },
  ],
  war_mage: [
    {
      id: 'arcane_thunder_strike',
      name: 'Golpe do Trovão Arcano',
      description: 'Golpe marcial encantado (30% Físico / 70% Mágico, INT + STR) com -25% de contra-ataque.',
      mpCost: 18,
      kind: 'damage',
      damageProfile: { physical: 0.3, magic: 0.7 },
    },
    {
      id: 'battle_enchantment',
      name: 'Encantamento de Batalha',
      description: 'Ativa 3 cargas de Égide Arcana (-40% perda STA) e +25% dano no próximo Estudo ou Treino válido.',
      mpCost: 18,
      kind: 'stance',
    },
    {
      id: 'war_siphon',
      name: 'Sifão de Guerra',
      description: 'Ataque misto (30% Físico / 70% Mágico) que recupera +12% da própria Estamina máxima ao acertar.',
      mpCost: 22,
      kind: 'damage',
      damageProfile: { physical: 0.3, magic: 0.7 },
      dailyLimit: 2,
    },
    {
      id: 'battle_rupture',
      name: 'Ruptura de Batalha',
      description: 'Aplica Quebra Híbrida (-20% ARM e -20% RM simultâneos no Boss) até o Boss cair + Assistência e Ouro.',
      mpCost: 22,
      kind: 'buff',
      isGroup: true,
      partyEffect: 'hybrid_shred',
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

export function computeBossDefenses(
  archetype: BossDefenseArchetype = 'balanced',
  bossStage = 1
): { physicalArmor: number; magicResist: number } {
  const safeStage = Math.max(1, bossStage);
  const stageInCycle = ((safeStage - 1) % 101) + 1;
  const cycle = Math.floor((safeStage - 1) / 101);
  const cycleMult = 1 + cycle * 0.1;

  let baseArm = 35;
  let baseRm = 35;
  switch (archetype) {
    case 'armored':
      baseArm = Math.round(40 + stageInCycle * 1.5);
      baseRm = Math.round(15 + stageInCycle * 0.5);
      break;
    case 'arcane':
      baseArm = Math.round(15 + stageInCycle * 0.5);
      baseRm = Math.round(40 + stageInCycle * 1.5);
      break;
    case 'colossus':
      baseArm = Math.round(40 + stageInCycle * 1.4);
      baseRm = Math.round(40 + stageInCycle * 1.4);
      break;
    case 'balanced':
    default:
      baseArm = Math.round(35 + stageInCycle * 1.3);
      baseRm = Math.round(35 + stageInCycle * 1.3);
      break;
  }

  return {
    physicalArmor: Math.min(180, Math.max(0, Math.round(baseArm * cycleMult))),
    magicResist: Math.min(180, Math.max(0, Math.round(baseRm * cycleMult))),
  };
}

export function getBossAtIndexAndCycle(
  idx: number,
  cycle: number,
  activeMembers = 5
): BossDefinition {
  const safeIdx = ((idx % BOSS_CATALOG.length) + BOSS_CATALOG.length) % BOSS_CATALOG.length;
  const safeCycle = Math.max(0, cycle);
  const base = BOSS_CATALOG[safeIdx];
  const stage = safeCycle * BOSS_CATALOG.length + safeIdx + 1;
  const activeMult = Math.max(1.0, Math.max(1, activeMembers) / 5.0);
  const archetype: BossDefenseArchetype = base.defenseArchetype ?? 'balanced';
  const defenses = computeBossDefenses(archetype, stage);

  return {
    ...base,
    defenseArchetype: archetype,
    physicalArmor: defenses.physicalArmor,
    magicResist: defenses.magicResist,
    name: safeCycle > 0 ? `${base.name} (Ciclo ${safeCycle + 1})` : base.name,
    maxHp: Math.round(((5000 + stage * 320) * (1 + 0.55 * safeCycle) * activeMult) / 100) * 100,
    attack: Math.round((base.attack + Math.floor(safeIdx * 0.18)) * (1 + safeCycle * 0.25)),
    rewardGold: Math.round((220 + stage * 4) * (1 + safeCycle * 0.35)),
    rewardXp: Math.round((320 + stage * 5) * (1 + safeCycle * 0.3)),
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
  fragments: number;
  bondXp: number;
  staRestorePct: number;
  mpRestoreBase: number;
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
  fragments: number;
  bondXp: number;
  staRestorePct: number;
  mpRestoreBase: number;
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
  fragments: number;
  bondXp: number;
  staRestorePct: number;
  mpRestoreBase: number;
  equipMode: 'none' | 'support' | 'frontline' | 'vanguard' | 'mvp';
}

const BOSS_CONTRIBUTION_TIERS: TierSpec[] = [
  {
    tierId: 'absent',
    label: 'Ausente',
    shortLabel: 'Ausente',
    badge: '😴 Ausente',
    requirementLabel: 'Sem hábito no ciclo',
    minPct: 0,
    xpMult: 0,
    goldMult: 0,
    drops: 0,
    fragments: 0,
    bondXp: 0,
    staRestorePct: 0,
    mpRestoreBase: 0,
    equipMode: 'none',
  },
  {
    tierId: 'support',
    label: 'Apoio',
    shortLabel: 'Apoio',
    badge: '🥉 Apoio',
    requirementLabel: '> 0% – 4,9%',
    minPct: 0.1,
    xpMult: 0.85,
    goldMult: 0.75,
    drops: 1,
    fragments: 15,
    bondXp: 40,
    staRestorePct: 30,
    mpRestoreBase: 10,
    equipMode: 'support',
  },
  {
    tierId: 'frontline',
    label: 'Linha de Frente',
    shortLabel: 'Frente',
    badge: '🥈 Linha de Frente',
    requirementLabel: '5% – 11,9%',
    minPct: 5,
    xpMult: 1.1,
    goldMult: 1.1,
    drops: 2,
    fragments: 35,
    bondXp: 80,
    staRestorePct: 35,
    mpRestoreBase: 12,
    equipMode: 'frontline',
  },
  {
    tierId: 'vanguard',
    label: 'Vanguarda',
    shortLabel: 'Vanguarda',
    badge: '🥇 Vanguarda',
    requirementLabel: '12%+',
    minPct: 12,
    xpMult: 1.35,
    goldMult: 1.45,
    drops: 3,
    fragments: 60,
    bondXp: 140,
    staRestorePct: 45,
    mpRestoreBase: 16,
    equipMode: 'vanguard',
  },
  {
    tierId: 'mvp',
    label: 'MVP do Boss',
    shortLabel: 'MVP',
    badge: '👑 MVP',
    requirementLabel: 'Top 1 da luta',
    minPct: 0,
    xpMult: 1.65,
    goldMult: 1.85,
    drops: 4,
    fragments: 100,
    bondXp: 220,
    staRestorePct: 60,
    mpRestoreBase: 20,
    equipMode: 'mvp',
  },
];

function computePlayerXpLevelScale(playerLevel: number): number {
  return 1 + Math.min(3.5, Math.max(0, playerLevel - 1) * 0.055);
}

function getTierEquipPreview(
  equipMode: TierSpec['equipMode']
): { chancePct: number; raritySummary: string } {
  if (equipMode === 'none') {
    return { chancePct: 0, raritySummary: 'Sem drop' };
  }
  if (equipMode === 'mvp') {
    return { chancePct: 100, raritySummary: 'Épico 55% / Lend. 45%' };
  }
  if (equipMode === 'vanguard') {
    return { chancePct: 100, raritySummary: 'Épico 75% / Lend. 25%' };
  }
  if (equipMode === 'frontline') {
    return { chancePct: 100, raritySummary: 'Raro 55% / Épico 40% / Lend. 5%' };
  }
  return { chancePct: 65, raritySummary: 'Raro 70% / Épico 30%' };
}

/**
 * Retorna todas as 5 faixas de contribuição calculadas para o Boss atual.
 */
export function getBossContributionTiers(
  bossMaxHp: number,
  baseXp: number,
  baseGold: number,
  _bossStage = 1,
  playerLevel = 1
): BossContributionTierSummary[] {
  const safeMaxHp = Math.max(1, bossMaxHp);
  const scaledBaseXp = Math.max(1, Math.round(baseXp * computePlayerXpLevelScale(playerLevel)));
  return BOSS_CONTRIBUTION_TIERS.map((spec) => {
    const equip = getTierEquipPreview(spec.equipMode);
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
      xp: spec.xpMult <= 0 ? 0 : Math.max(1, Math.round(scaledBaseXp * spec.xpMult)),
      gold: spec.goldMult <= 0 ? 0 : Math.max(1, Math.round(baseGold * spec.goldMult)),
      drops: spec.drops,
      fragments: spec.fragments,
      bondXp: spec.bondXp,
      staRestorePct: spec.staRestorePct,
      mpRestoreBase: spec.mpRestoreBase,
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
  bossStage = 1,
  playerLevel = 1,
  isTopMvp = false,
  top1Points = 0
): { nextTier: BossContributionTierSummary | null; pointsRemaining: number; totalContribution: number } {
  const safeMaxHp = Math.max(1, bossMaxHp);
  const safeDmg = Math.max(0, playerDamage);
  const cappedAssist = Math.min(Math.max(0, playerAssist), Math.round(safeMaxHp * 0.5));
  const totalContribution = safeDmg + cappedAssist;
  const current = getBossContributionReward(
    safeDmg,
    safeMaxHp,
    baseXp,
    baseGold,
    cappedAssist,
    playerLevel,
    isTopMvp
  );
  const tiers = getBossContributionTiers(safeMaxHp, baseXp, baseGold, bossStage, playerLevel);
  const idx = tiers.findIndex((t) => t.tierId === current.tierId);
  if (idx < 0 || idx >= tiers.length - 1) {
    return { nextTier: null, pointsRemaining: 0, totalContribution };
  }
  const nextTier = tiers[idx + 1];
  const pointsRemaining =
    nextTier.tierId === 'mvp'
      ? Math.max(1, top1Points - totalContribution + 1)
      : Math.max(1, nextTier.minPoints - totalContribution);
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
  playerAssist = 0,
  playerLevel = 1,
  isTopMvp = false
): BossContributionReward {
  const safeMaxHp = Math.max(1, bossMaxHp);
  const safeDmg = Math.max(0, playerDamage);
  const cappedAssist = Math.min(Math.max(0, playerAssist), Math.round(safeMaxHp * 0.5));
  const totalContribution = safeDmg + cappedAssist;
  const damagePct = Math.min(100, Math.round((totalContribution / safeMaxHp) * 1000) / 10);
  const scaledBaseXp = Math.max(1, Math.round(baseXp * computePlayerXpLevelScale(playerLevel)));

  let specIndex = 4;
  if (totalContribution <= 0) specIndex = 0;
  else if (isTopMvp) specIndex = 4;
  else if (damagePct >= 12) specIndex = 3;
  else if (damagePct >= 5) specIndex = 2;
  else specIndex = 1;

  const spec = BOSS_CONTRIBUTION_TIERS[specIndex];
  return {
    tierId: spec.tierId,
    label: spec.label,
    badge: spec.badge,
    damagePct: totalContribution <= 0 ? 0 : damagePct,
    xp: spec.xpMult <= 0 ? 0 : Math.max(1, Math.round(scaledBaseXp * spec.xpMult)),
    gold: spec.goldMult <= 0 ? 0 : Math.max(1, Math.round(baseGold * spec.goldMult)),
    drops: spec.drops,
    fragments: spec.fragments,
    bondXp: spec.bondXp,
    staRestorePct: spec.staRestorePct,
    mpRestoreBase: spec.mpRestoreBase,
    equipMode: spec.equipMode,
  };
}
