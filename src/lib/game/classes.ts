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

export interface ClassDefinition {
  id: PlayableHeroClass;
  label: string;
  subtitle: string;
  primaryAttr: string;
  tier: ClassTier;
  family: ClassFamily;
  parentClassId: PlayableHeroClass | null;
  unlockLevel: number;
  isSelectable: boolean;
  badgeClass: string;
  passiveName: string;
  passiveDescription: string;
}

export const CLASS_UNLOCK_LEVEL = 5;
export const REBIRTH_MIN_LEVEL = 50;

export const CLASS_CATALOG: Record<PlayableHeroClass, ClassDefinition> = {
  apprentice: {
    id: 'apprentice',
    label: 'Aprendiz',
    subtitle: 'Classe Inicial',
    primaryAttr: 'Geral',
    tier: 0,
    family: 'apprentice',
    parentClassId: null,
    unlockLevel: 1,
    isSelectable: false,
    badgeClass: 'bg-slate-500/20 text-slate-200 border-slate-400/40',
    passiveName: 'Iniciante Versátil',
    passiveDescription: 'Alcance o Nível 5 para escolher uma das 4 classes base.',
  },
  healer: {
    id: 'healer',
    label: 'Escudeiro',
    subtitle: 'Tank & Suporte',
    primaryAttr: 'CON',
    tier: 1,
    family: 'healer',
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
    parentClassId: 'apprentice',
    unlockLevel: CLASS_UNLOCK_LEVEL,
    isSelectable: true,
    badgeClass: 'bg-sky-500/20 text-sky-300 border-sky-500/40',
    passiveName: 'Mente Disciplinada',
    passiveDescription: '+12% Poder em todas as Skills e +5 MP bônus ao subir de nível ou derrotar Boss.',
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
