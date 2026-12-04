import type { PlayableHeroClass } from './items';

export type ClassTier = 0 | 1 | 2 | 3;

export type ClassFamily = 'apprentice' | 'healer' | 'warrior' | 'rogue' | 'wizard';

export interface StatusEffect {
  id: string;
  stacks?: number;
  value?: number;
  source?: string;
  expiresOn?: 'boss_change' | 'daily_reset' | 'consumed';
}

export interface ClassTrialObjective {
  id: string;
  label: string;
  target: number;
  unit?: 'count' | 'minutes' | 'gold';
}

export interface ClassTrialDefinition {
  name: string;
  description: string;
  objectives: ClassTrialObjective[];
}

export interface ClassDefinition {
  id: PlayableHeroClass;
  label: string;
  subtitle: string;
  primaryAttr: string;
  tier: ClassTier;
  family: ClassFamily;
  gearFamilies: ClassFamily[];
  isHybrid?: boolean;
  parentClassId: PlayableHeroClass | null;
  unlockLevel: number;
  isSelectable: boolean;
  badgeClass: string;
  passiveName: string;
  passiveDescription: string;
  specPassiveName?: string;
  specPassiveDescription?: string;
  trial?: ClassTrialDefinition;
}

export const CLASS_UNLOCK_LEVEL = 5;
export const TIER2_UNLOCK_LEVEL = 15;
export const REBIRTH_MIN_LEVEL = 50;

export const CLASS_CATALOG: Record<PlayableHeroClass, ClassDefinition> = {
  apprentice: {
    id: 'apprentice',
    label: 'Aprendiz',
    subtitle: 'Classe Inicial',
    primaryAttr: 'Geral',
    tier: 0,
    family: 'apprentice',
    gearFamilies: [],
    parentClassId: null,
    unlockLevel: 1,
    isSelectable: false,
    badgeClass: 'bg-slate-500/20 text-slate-200 border-slate-400/40',
    passiveName: 'Iniciante Versátil',
    passiveDescription: 'Alcance o Nível 5 para escolher uma das 4 classes base.',
  },

  // ===========================================================================
  // TIER 1 (Nível 5)
  // ===========================================================================
  healer: {
    id: 'healer',
    label: 'Escudeiro',
    subtitle: 'Tank & Suporte',
    primaryAttr: 'CON',
    tier: 1,
    family: 'healer',
    gearFamilies: ['healer'],
    parentClassId: 'apprentice',
    unlockLevel: CLASS_UNLOCK_LEVEL,
    isSelectable: true,
    badgeClass: 'bg-emerald-500/20 text-emerald-300 border-emerald-500/40',
    passiveName: 'Vontade Inabalável',
    passiveDescription: '-15% perda de Estamina em todas as ações e +15% eficácia em curas.',
  },
  warrior: {
    id: 'warrior',
    label: 'Espadachim',
    subtitle: 'Lutador / Dano Bruto',
    primaryAttr: 'STR',
    tier: 1,
    family: 'warrior',
    gearFamilies: ['warrior'],
    parentClassId: 'apprentice',
    unlockLevel: CLASS_UNLOCK_LEVEL,
    isSelectable: true,
    badgeClass: 'bg-rose-500/20 text-rose-300 border-rose-500/40',
    passiveName: 'Fúria do Combate',
    passiveDescription: '+5% dano ao Boss em atividades e +15% dano extra em acertos Críticos.',
  },
  rogue: {
    id: 'rogue',
    label: 'Batedor',
    subtitle: 'Agilidade & Saque',
    primaryAttr: 'PER',
    tier: 1,
    family: 'rogue',
    gearFamilies: ['rogue'],
    parentClassId: 'apprentice',
    unlockLevel: CLASS_UNLOCK_LEVEL,
    isSelectable: true,
    badgeClass: 'bg-amber-500/20 text-amber-300 border-amber-500/40',
    passiveName: 'Instinto de Caça',
    passiveDescription: '+10% Ouro em Estudos/Treinos e +5% chance de Crítico em todas as ações.',
  },
  wizard: {
    id: 'wizard',
    label: 'Noviço Arcano',
    subtitle: 'Magia & Mana',
    primaryAttr: 'INT',
    tier: 1,
    family: 'wizard',
    gearFamilies: ['wizard'],
    parentClassId: 'apprentice',
    unlockLevel: CLASS_UNLOCK_LEVEL,
    isSelectable: true,
    badgeClass: 'bg-sky-500/20 text-sky-300 border-sky-500/40',
    passiveName: 'Mente Disciplinada',
    passiveDescription: '+12% Poder em todas as Skills e +4 MP bônus ao subir de nível ou derrotar Boss.',
  },

  // ===========================================================================
  // TIER 2 — RAMO ESPADACHIM (warrior)
  // ===========================================================================
  berserker: {
    id: 'berserker',
    label: 'Berserker',
    subtitle: 'Fúria Pura & Dano Verdadeiro',
    primaryAttr: 'STR',
    tier: 2,
    family: 'warrior',
    gearFamilies: ['warrior'],
    isHybrid: false,
    parentClassId: 'warrior',
    unlockLevel: TIER2_UNLOCK_LEVEL,
    isSelectable: true,
    badgeClass: 'bg-red-500/25 text-red-200 border-red-400/50',
    passiveName: 'Fúria do Combate',
    passiveDescription: '+5% dano ao Boss em atividades e +15% dano extra em acertos Críticos.',
    specPassiveName: 'Fúria Acumulada',
    specPassiveDescription:
      'Ganha +1 carga de Fúria (máx. 3) ao sofrer contra-ataque (STA > 0) ou concluir Treino Físico válido. Cada carga dá +5% dano ao Boss (até +15%).',
    trial: {
      name: 'Prova do Frenesi',
      description: 'Domine a fúria do combate físico e prove sua força contra os Bosses.',
      objectives: [
        { id: 'workouts', label: 'Registrar Treinos Físicos válidos', target: 3 },
        { id: 'warrior_dps_skills', label: 'Conjurar Corte Pesado ou Fúria do Treino', target: 5 },
      ],
    },
  },
  knight: {
    id: 'knight',
    label: 'Cavaleiro',
    subtitle: 'Vanguarda & Quebra de Armadura',
    primaryAttr: 'STR + CON',
    tier: 2,
    family: 'warrior',
    gearFamilies: ['warrior', 'healer'],
    isHybrid: true,
    parentClassId: 'warrior',
    unlockLevel: TIER2_UNLOCK_LEVEL,
    isSelectable: true,
    badgeClass: 'bg-orange-500/20 text-orange-200 border-orange-400/50',
    passiveName: 'Fúria do Combate',
    passiveDescription: '+5% dano ao Boss em atividades e +15% dano extra em acertos Críticos.',
    specPassiveName: 'Vanguarda de Aço',
    specPassiveDescription:
      '-10% perda de Estamina em todas as ações e +20% de Assistência extra em habilidades de grupo/debuff.',
    trial: {
      name: 'Juramento da Vanguarda',
      description: 'Mostre constância diária e lidere o clã com habilidades coletivas.',
      objectives: [
        { id: 'checkins', label: 'Realizar Check-ins Diários', target: 4 },
        { id: 'warrior_group_skills', label: 'Conjurar Quebra-Guarda ou Grito de Guerra', target: 4 },
      ],
    },
  },
  arcane_blade: {
    id: 'arcane_blade',
    label: 'Espada Arcana',
    subtitle: 'Lâmina Mista (70% Fís / 30% Mág)',
    primaryAttr: 'STR + INT',
    tier: 2,
    family: 'warrior',
    gearFamilies: ['warrior', 'wizard'],
    isHybrid: true,
    parentClassId: 'warrior',
    unlockLevel: TIER2_UNLOCK_LEVEL,
    isSelectable: true,
    badgeClass: 'bg-fuchsia-500/20 text-fuchsia-200 border-fuchsia-400/50',
    passiveName: 'Fúria do Combate',
    passiveDescription: '+5% dano ao Boss em atividades e +15% dano extra em acertos Críticos.',
    specPassiveName: 'Ressonância Rúnica',
    specPassiveDescription:
      'Estudo válido (≥30m/25q) carrega +12% dano no próximo Treino/Skill; Treino válido carrega +12% dano no próximo Estudo/Skill (máx. 2x/dia).',
    trial: {
      name: 'Selo de Corpo e Mente',
      description: 'Equilibre corpo e intelecto para canalizar poder arcano na lâmina.',
      objectives: [
        { id: 'workouts', label: 'Registrar Treinos Físicos válidos', target: 2 },
        { id: 'study_minutes', label: 'Acumular minutos de Estudo (ou questões eq.)', target: 180, unit: 'minutes' },
        { id: 'warrior_skills', label: 'Conjurar habilidades de Espadachim', target: 4 },
      ],
    },
  },

  // ===========================================================================
  // TIER 2 — RAMO ESCUDEIRO (healer)
  // ===========================================================================
  guardian: {
    id: 'guardian',
    label: 'Guardião',
    subtitle: 'Fortaleza Pura & Espinhos',
    primaryAttr: 'CON',
    tier: 2,
    family: 'healer',
    gearFamilies: ['healer'],
    isHybrid: false,
    parentClassId: 'healer',
    unlockLevel: TIER2_UNLOCK_LEVEL,
    isSelectable: true,
    badgeClass: 'bg-emerald-600/25 text-emerald-200 border-emerald-400/50',
    passiveName: 'Vontade Inabalável',
    passiveDescription: '-15% perda de Estamina em todas as ações e +15% eficácia em curas.',
    specPassiveName: 'Escudo de Espinhos',
    specPassiveDescription:
      '-10% adicionais na perda de Estamina e devolve parte da própria resistência como Contra-Golpe/Assistência ao ser contra-atacado.',
    trial: {
      name: 'Juramento da Muralha',
      description: 'Mantenha a constância e proteja sua própria linha sob o Voto do Guardião.',
      objectives: [
        { id: 'checkins', label: 'Realizar Check-ins Diários', target: 5 },
        { id: 'guarded_actions', label: 'Concluir ações sob Voto do Guardião', target: 3 },
      ],
    },
  },
  oracle: {
    id: 'oracle',
    label: 'Oráculo',
    subtitle: 'Cura Suprema & Luz Sagrada',
    primaryAttr: 'CON + INT',
    tier: 2,
    family: 'healer',
    gearFamilies: ['healer', 'wizard'],
    isHybrid: true,
    parentClassId: 'healer',
    unlockLevel: TIER2_UNLOCK_LEVEL,
    isSelectable: true,
    badgeClass: 'bg-teal-500/20 text-teal-200 border-teal-400/50',
    passiveName: 'Vontade Inabalável',
    passiveDescription: '-15% perda de Estamina em todas as ações e +15% eficácia em curas.',
    specPassiveName: 'Bênção Restauradora',
    specPassiveDescription:
      '+20 STA extras ao resgatar aliados Exaustos e restaura +10% da própria STA máx. ao concluir Estudo válido (máx. 2x/dia).',
    trial: {
      name: 'Vigília da Sabedoria',
      description: 'Dedique-se ao estudo e apoie o clã com suas habilidades de Escudeiro.',
      objectives: [
        { id: 'study_minutes', label: 'Acumular minutos de Estudo (ou questões eq.)', target: 240, unit: 'minutes' },
        { id: 'healer_skills', label: 'Conjurar habilidades de Escudeiro', target: 4 },
      ],
    },
  },
  templar: {
    id: 'templar',
    label: 'Templário',
    subtitle: 'Paladino Misto (60% Fís / 40% Mág)',
    primaryAttr: 'CON + STR',
    tier: 2,
    family: 'healer',
    gearFamilies: ['healer', 'warrior'],
    isHybrid: true,
    parentClassId: 'healer',
    unlockLevel: TIER2_UNLOCK_LEVEL,
    isSelectable: true,
    badgeClass: 'bg-lime-500/20 text-lime-200 border-lime-400/50',
    passiveName: 'Vontade Inabalável',
    passiveDescription: '-15% perda de Estamina em todas as ações e +15% eficácia em curas.',
    specPassiveName: 'Martelo da Justiça',
    specPassiveDescription:
      'Após concluir Treino Físico válido, ganha 1 Carga de Retaliação (+20% dano e -25% contra-ataque na próxima skill ofensiva; máx. 2x/dia).',
    trial: {
      name: 'Prova da Bigorna',
      description: 'Forje sua fé no treino físico e no impacto do escudo.',
      objectives: [
        { id: 'workouts', label: 'Registrar Treinos Físicos válidos', target: 2 },
        { id: 'shield_bash_casts', label: 'Conjurar Golpe de Escudo contra Bosses', target: 4 },
      ],
    },
  },
  herald: {
    id: 'herald',
    label: 'Arauto',
    subtitle: 'Auras Coletivas & Vulnerável',
    primaryAttr: 'CON + PER',
    tier: 2,
    family: 'healer',
    gearFamilies: ['healer', 'rogue'],
    isHybrid: true,
    parentClassId: 'healer',
    unlockLevel: TIER2_UNLOCK_LEVEL,
    isSelectable: true,
    badgeClass: 'bg-yellow-500/20 text-yellow-200 border-yellow-400/50',
    passiveName: 'Vontade Inabalável',
    passiveDescription: '-15% perda de Estamina em todas as ações e +15% eficácia em curas.',
    specPassiveName: 'Moral da KTZ',
    specPassiveDescription:
      '+10% Ouro em atividades reais, +20% Assistência extra em skills de grupo e -10% perda de STA na próxima ação.',
    trial: {
      name: 'Marcha da Guilda',
      description: 'Una constância, treino físico e liderança coletiva.',
      objectives: [
        { id: 'checkins', label: 'Realizar Check-ins Diários', target: 4 },
        { id: 'workouts', label: 'Registrar Treinos Físicos válidos', target: 2 },
        { id: 'guild_bastion_casts', label: 'Conjurar Bastião da Guilda', target: 3 },
      ],
    },
  },

  // ===========================================================================
  // TIER 2 — RAMO BATEDOR (rogue)
  // ===========================================================================
  assassin: {
    id: 'assassin',
    label: 'Assassino',
    subtitle: 'Esquiva Letal & Dano Verdadeiro',
    primaryAttr: 'PER',
    tier: 2,
    family: 'rogue',
    gearFamilies: ['rogue'],
    isHybrid: false,
    parentClassId: 'rogue',
    unlockLevel: TIER2_UNLOCK_LEVEL,
    isSelectable: true,
    badgeClass: 'bg-purple-500/25 text-purple-200 border-purple-400/50',
    passiveName: 'Instinto de Caça',
    passiveDescription: '+10% Ouro em Estudos/Treinos e +5% chance de Crítico em todas as ações.',
    specPassiveName: 'Passo Fantasma',
    specPassiveDescription:
      '+15% chance natural de Esquiva contra qualquer contra-ataque e +15% dano na próxima ação ofensiva após esquivar.',
    trial: {
      name: 'Teste das Sombras',
      description: 'Prove agilidade em treino e domínio das sombras em batalha.',
      objectives: [
        { id: 'workouts', label: 'Registrar Treinos Físicos válidos', target: 2 },
        { id: 'agile_dash_casts', label: 'Conjurar Investida Ágil', target: 4 },
        { id: 'shadow_actions', label: 'Concluir ações sob Passos Sombrios', target: 3 },
      ],
    },
  },
  ranger: {
    id: 'ranger',
    label: 'Atirador',
    subtitle: 'Penetração de ARM & Vulnerável',
    primaryAttr: 'PER + STR',
    tier: 2,
    family: 'rogue',
    gearFamilies: ['rogue', 'warrior'],
    isHybrid: true,
    parentClassId: 'rogue',
    unlockLevel: TIER2_UNLOCK_LEVEL,
    isSelectable: true,
    badgeClass: 'bg-amber-600/25 text-amber-200 border-amber-400/50',
    passiveName: 'Instinto de Caça',
    passiveDescription: '+10% Ouro em Estudos/Treinos e +5% chance de Crítico em todas as ações.',
    specPassiveName: 'Mira Letal',
    specPassiveDescription:
      '+15% dano adicional em skills contra Bosses sob Vulnerável ou Armadura Quebrada e +10% Crítico em skills ofensivas.',
    trial: {
      name: 'Olho do Falcão',
      description: 'Combine foco de estudo, condicionamento físico e marcação de alvo.',
      objectives: [
        { id: 'workouts', label: 'Registrar Treinos Físicos válidos', target: 2 },
        { id: 'study_minutes', label: 'Acumular minutos de Estudo (ou questões eq.)', target: 180, unit: 'minutes' },
        { id: 'mark_prey_casts', label: 'Conjurar Marcar Presa', target: 3 },
      ],
    },
  },
  treasure_hunter: {
    id: 'treasure_hunter',
    label: 'Caçador de Tesouros',
    subtitle: 'Fortuna & Golpe Mamonita',
    primaryAttr: 'PER',
    tier: 2,
    family: 'rogue',
    gearFamilies: ['rogue'],
    isHybrid: false,
    parentClassId: 'rogue',
    unlockLevel: TIER2_UNLOCK_LEVEL,
    isSelectable: true,
    badgeClass: 'bg-yellow-600/25 text-yellow-200 border-yellow-400/60',
    passiveName: 'Instinto de Caça',
    passiveDescription: '+10% Ouro em Estudos/Treinos e +5% chance de Crítico em todas as ações.',
    specPassiveName: 'Fortuna em Combate',
    specPassiveDescription:
      '+10% Ouro extra em Estudos/Treinos (+20% total), +10% Fragmentos ao desfragmentar e habilita Ouro como munição no Golpe Mamonita.',
    trial: {
      name: 'Contrato de Ouro',
      description: 'Acumule riquezas e domine a arte do saque oportunista.',
      objectives: [
        { id: 'checkins', label: 'Realizar Check-ins Diários', target: 4 },
        { id: 'pilfer_casts', label: 'Conjurar Saque Oportunista', target: 4 },
        { id: 'gold_earned', label: 'Acumular Ouro durante a provação', target: 250, unit: 'gold' },
      ],
    },
  },

  // ===========================================================================
  // TIER 2 — RAMO NOVIÇO ARCANO (wizard)
  // ===========================================================================
  arcane_conjuror: {
    id: 'arcane_conjuror',
    label: 'Conjurador Arcano',
    subtitle: 'Burst Mágico & Dano Verdadeiro',
    primaryAttr: 'INT',
    tier: 2,
    family: 'wizard',
    gearFamilies: ['wizard'],
    isHybrid: false,
    parentClassId: 'wizard',
    unlockLevel: TIER2_UNLOCK_LEVEL,
    isSelectable: true,
    badgeClass: 'bg-sky-600/25 text-sky-200 border-sky-400/50',
    passiveName: 'Mente Disciplinada',
    passiveDescription: '+12% Poder em todas as Skills e +4 MP bônus ao subir de nível ou derrotar Boss.',
    specPassiveName: 'Poder Irrestrito',
    specPassiveDescription:
      '+10% dano adicional em skills ofensivas (aditivo com Transe de Poder) e gera Cargas de Esforço Arcano em Estudos válidos (máx. 2/dia).',
    trial: {
      name: 'Provação da Chama Pura',
      description: 'Aprofunde seus estudos e canalize a Sobrecarga Arcana.',
      objectives: [
        { id: 'study_minutes', label: 'Acumular minutos de Estudo (ou questões eq.)', target: 300, unit: 'minutes' },
        { id: 'overcharged_studies', label: 'Concluir Estudos sob Sobrecarga Arcana', target: 3 },
      ],
    },
  },
  elementalist: {
    id: 'elementalist',
    label: 'Elementalista',
    subtitle: 'Controle Elemental & Quebra de RM',
    primaryAttr: 'INT',
    tier: 2,
    family: 'wizard',
    gearFamilies: ['wizard'],
    isHybrid: false,
    parentClassId: 'wizard',
    unlockLevel: TIER2_UNLOCK_LEVEL,
    isSelectable: true,
    badgeClass: 'bg-cyan-500/20 text-cyan-200 border-cyan-400/50',
    passiveName: 'Mente Disciplinada',
    passiveDescription: '+12% Poder em todas as Skills e +4 MP bônus ao subir de nível ou derrotar Boss.',
    specPassiveName: 'Domínio Elemental',
    specPassiveDescription:
      '+20% Assistência extra em debuffs/controle; contra Bosses sob controle elemental, sofre -15% perda de STA e causa +10% dano mágico.',
    trial: {
      name: 'Harmonia dos Elementos',
      description: 'Estude com constância e domine o fluxo arcano pelo clã.',
      objectives: [
        { id: 'study_minutes', label: 'Acumular minutos de Estudo (ou questões eq.)', target: 240, unit: 'minutes' },
        { id: 'wizard_skills', label: 'Conjurar habilidades de Noviço Arcano', target: 4 },
      ],
    },
  },
  war_mage: {
    id: 'war_mage',
    label: 'Mago de Guerra',
    subtitle: 'Bruiser Misto (30% Fís / 70% Mág)',
    primaryAttr: 'INT + STR',
    tier: 2,
    family: 'wizard',
    gearFamilies: ['wizard', 'warrior'],
    isHybrid: true,
    parentClassId: 'wizard',
    unlockLevel: TIER2_UNLOCK_LEVEL,
    isSelectable: true,
    badgeClass: 'bg-indigo-500/25 text-indigo-200 border-indigo-400/50',
    passiveName: 'Mente Disciplinada',
    passiveDescription: '+12% Poder em todas as Skills e +4 MP bônus ao subir de nível ou derrotar Boss.',
    specPassiveName: 'Armadura de Mana',
    specPassiveDescription:
      '-12% perda de Estamina em todas as ações e ganha 1 Carga de Foco Bélico (+15% dano na próxima skill) ao concluir Estudo ou Treino válido (máx. 2x/dia).',
    trial: {
      name: 'Forja da Mente e do Aço',
      description: 'Una estudo intenso, treino físico e conjuração arcana em combate.',
      objectives: [
        { id: 'study_minutes', label: 'Acumular minutos de Estudo (ou questões eq.)', target: 240, unit: 'minutes' },
        { id: 'workouts', label: 'Registrar Treinos Físicos válidos', target: 2 },
        { id: 'wizard_skills', label: 'Conjurar habilidades de Noviço Arcano', target: 4 },
      ],
    },
  },
};

export function getClassDefinition(heroClass?: string | null): ClassDefinition {
  if (heroClass && heroClass in CLASS_CATALOG) {
    return CLASS_CATALOG[heroClass as PlayableHeroClass];
  }
  return CLASS_CATALOG.apprentice;
}

export function getClassFamily(heroClass?: string | null): ClassFamily {
  return getClassDefinition(heroClass).family;
}

export function getClassGearFamilies(heroClass?: string | null): ClassFamily[] {
  return getClassDefinition(heroClass).gearFamilies;
}

export function getClassUnlockLevel(heroClass?: string | null): number {
  return getClassDefinition(heroClass).unlockLevel;
}

export function getAvailableEvolutions(
  currentClass: PlayableHeroClass,
  level: number
): ClassDefinition[] {
  return Object.values(CLASS_CATALOG).filter(
    (def) =>
      def.isSelectable &&
      def.parentClassId === currentClass &&
      level >= def.unlockLevel
  );
}

export function getEvolutionBranches(currentClass: PlayableHeroClass): ClassDefinition[] {
  return Object.values(CLASS_CATALOG).filter(
    (def) => def.isSelectable && def.parentClassId === currentClass
  );
}
