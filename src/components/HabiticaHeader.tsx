'use client';

import React from 'react';
import {
  AlertTriangle,
  CalendarCheck,
  CheckSquare,
  Coins,
  Compass,
  Disc3,
  Hammer,
  Heart,
  Palette,
  PawPrint,
  ScrollText,
  Shield,
  ShoppingBag,
  Sparkles,
  Store,
  Sword,
  Trophy,
  User,
  Users,
  Zap,
} from 'lucide-react';
import {
  BossCombatModifiers,
  computeBossRawThreat,
  getBossStatusValue,
  hasBossStatus,
  PlayerStats,
} from '@/lib/game/formulas';
import { Attributes, CharacterAppearance, EquippedGear, HeroClass } from '@/lib/game/items';
import { ALL_PET_IDS, getDisplayedPetId, normalizeStableState } from '@/lib/game/pets';
import { CLASS_INFO } from '@/lib/game/skills';
import { RemoteProfile } from '@/lib/supabase/data';
import { CharacterAvatar } from './CharacterAvatar';

export type ActiveSection = 'registro' | 'quests' | 'roleta' | 'universos' | 'inventario' | 'loja' | 'ktz';
export type InventorySubTab = 'equipment' | 'stable' | 'forge' | 'appearance';
export type ShopSubTab = HeroClass | 'all';

interface HabiticaHeaderProps {
  heroName: string;
  userEmail: string | null;
  stats: PlayerStats;
  unallocatedPoints: number;
  appearance: CharacterAppearance;
  equipped: EquippedGear;
  costume?: EquippedGear;
  useCostume?: boolean;
  petId?: string;
  ownedEquipmentCount: number;
  ownedPetsCount: number;
  totalAttributes: Attributes;
  bossStage: number;
  bossName: string;
  bossSprite: string;
  bossHp: number;
  bossMaxHp: number;
  bossAttack: number;
  bossMods?: BossCombatModifiers;
  remoteMembers: RemoteProfile[];
  activeSection: ActiveSection;
  invTab: InventorySubTab;
  shopFilter: ShopSubTab;
  readyQuestsCount?: number;
  rouletteTokens?: number;
  rouletteUnlocked?: boolean;
  readyUniverseCards?: number;
  canClaimCheckIn?: boolean;
  checkInStreak?: number;
  catchUpPercent?: number;
  guildReferenceLevel?: number;
  supabaseReady: boolean;
  onSelectSection: (section: ActiveSection) => void;
  onSelectInvTab: (tab: InventorySubTab) => void;
  onSelectShopFilter: (filter: ShopSubTab) => void;
  onOpenStats: () => void;
  onOpenCheckIn: () => void;
  onInspectMember?: (member: RemoteProfile) => void;
  onOpenAuth: () => void;
}

const SHOP_SUBTABS: { id: ShopSubTab; label: string }[] = [
  { id: 'all', label: 'Mercado Geral' },
  { id: 'healer', label: 'Escudeiro' },
  { id: 'warrior', label: 'Espadachim' },
  { id: 'rogue', label: 'Batedor' },
  { id: 'wizard', label: 'Noviço Arcano' },
  { id: 'cosmetic', label: 'Cosméticos' },
];

export function HabiticaHeader({
  heroName,
  userEmail,
  stats,
  unallocatedPoints,
  appearance,
  equipped,
  costume,
  useCostume,
  petId,
  ownedEquipmentCount,
  ownedPetsCount,
  totalAttributes,
  bossStage,
  bossName,
  bossSprite,
  bossHp,
  bossMaxHp,
  bossAttack,
  bossMods,
  remoteMembers,
  activeSection,
  invTab,
  shopFilter,
  readyQuestsCount = 0,
  rouletteTokens = 0,
  rouletteUnlocked = false,
  readyUniverseCards = 0,
  canClaimCheckIn = false,
  checkInStreak = 0,
  catchUpPercent = 0,
  guildReferenceLevel = 1,
  supabaseReady,
  onSelectSection,
  onSelectInvTab,
  onSelectShopFilter,
  onOpenStats,
  onOpenCheckIn,
  onInspectMember,
  onOpenAuth,
}: HabiticaHeaderProps) {
  const staminaPct = Math.max(0, Math.min(100, Math.round((stats.hp / Math.max(1, stats.max_hp)) * 100)));
  const xpPct = Math.max(0, Math.min(100, Math.round((stats.xp / Math.max(1, stats.xp_to_next)) * 100)));
  const mpPct = Math.max(0, Math.min(100, Math.round((stats.mp / Math.max(1, stats.max_mp)) * 100)));
  const bossPct = Math.max(0, Math.min(100, Math.round((bossHp / Math.max(1, bossMaxHp)) * 100)));
  const classMeta = CLASS_INFO[stats.heroClass];
  const isExhausted = stats.hp <= 0;

  return (
    <header className="w-full select-none">
      {/* 1. Barra de Navegação Principal do Habitica (#432874) */}
      <nav className="bg-[#432874] border-b border-[#36205d] px-3 sm:px-4 shadow-md">
        <div className="max-w-7xl 2xl:max-w-[1440px] mx-auto h-14 flex items-center justify-between gap-2 sm:gap-3">
          <div className="flex items-center gap-2 lg:gap-3 xl:gap-5 h-full min-w-0 flex-1">
            {/* Logo HabitQuest */}
            <button
              onClick={() => onSelectSection('registro')}
              className="flex items-center gap-2 focus:outline-none group shrink-0"
            >
              <div className="w-8 h-8 rounded-md bg-[#36205d] border border-[#925cf3]/60 flex items-center justify-center group-hover:border-[#ffbe5d] transition shadow-inner">
                <Shield className="w-4 h-4 text-[#ffbe5d]" />
              </div>
              <div className="text-left">
                <div className="flex items-center gap-1.5">
                  <span className="font-condensed font-bold text-base sm:text-lg tracking-wide text-white leading-none">
                    HabitQuest
                  </span>
                  <span className="hidden xl:inline-block text-[10px] font-bold uppercase px-1.5 py-0.5 rounded bg-[#271b3d] text-[#d6c7ff] border border-[#6133b4]/60">
                    {supabaseReady && userEmail ? 'Online' : 'Local'}
                  </span>
                </div>
              </div>
            </button>

            {/* Abas Principais Desktop (Estilo Habitica com barra inferior ativa) */}
            <div className="hidden md:flex items-stretch h-full gap-0.5 lg:gap-1 text-xs lg:text-[13px] xl:text-sm font-condensed font-bold tracking-wide min-w-0 overflow-x-auto [scrollbar-width:none] [&::-webkit-scrollbar]:hidden">
              {[
                {
                  id: 'registro' as ActiveSection,
                  label: 'Registro',
                  icon: <CheckSquare className="w-3.5 h-3.5 lg:w-4 lg:h-4 shrink-0" />,
                },
                {
                  id: 'quests' as ActiveSection,
                  label: 'Missões',
                  icon: <ScrollText className="w-3.5 h-3.5 lg:w-4 lg:h-4 shrink-0" />,
                  badge: readyQuestsCount,
                },
                {
                  id: 'roleta' as ActiveSection,
                  label: rouletteUnlocked ? 'Roleta' : 'Roleta 🔒',
                  icon: <Disc3 className="w-3.5 h-3.5 lg:w-4 lg:h-4 shrink-0" />,
                  badge: rouletteUnlocked ? rouletteTokens : 0,
                },
                {
                  id: 'universos' as ActiveSection,
                  label: 'Universos',
                  icon: <Compass className="w-3.5 h-3.5 lg:w-4 lg:h-4 shrink-0" />,
                  badge: readyUniverseCards,
                },
                {
                  id: 'inventario' as ActiveSection,
                  label: 'Inventário',
                  icon: <ShoppingBag className="w-3.5 h-3.5 lg:w-4 lg:h-4 shrink-0" />,
                },
                {
                  id: 'loja' as ActiveSection,
                  label: 'Lojas',
                  icon: <Store className="w-3.5 h-3.5 lg:w-4 lg:h-4 shrink-0" />,
                },
                {
                  id: 'ktz' as ActiveSection,
                  label: 'KTZ - Know The Zero',
                  shortLabel: 'KTZ',
                  icon: <Users className="w-3.5 h-3.5 lg:w-4 lg:h-4 shrink-0" />,
                },
              ].map((tab) => {
                const active = activeSection === tab.id;
                return (
                  <button
                    key={tab.id}
                    onClick={() => onSelectSection(tab.id)}
                    title={tab.label}
                    className={`px-2 xl:px-2.5 2xl:px-3 whitespace-nowrap shrink-0 flex items-center gap-1 lg:gap-1.5 border-b-4 transition ${
                      active
                        ? 'border-[#925cf3] bg-[#36205d]/75 text-white'
                        : 'border-transparent text-[#e2d8ff]/80 hover:text-white hover:bg-[#36205d]/40'
                    }`}
                  >
                    {tab.icon}
                    {'shortLabel' in tab && tab.shortLabel ? (
                      <>
                        <span className="2xl:hidden">{tab.shortLabel}</span>
                        <span className="hidden 2xl:inline">{tab.label}</span>
                      </>
                    ) : (
                      <span>{tab.label}</span>
                    )}
                    {tab.badge && tab.badge > 0 ? (
                      <span className="px-1.5 py-0.2 rounded-full bg-[#ffbe5d] text-[#1a181d] text-[10px] font-extrabold leading-tight">
                        {tab.badge}
                      </span>
                    ) : null}
                  </button>
                );
              })}
            </div>
          </div>

          {/* Indicadores Direita: Moedas de Ouro, Atributos/Conquistas e Conta */}
          <div className="flex items-center gap-1.5 sm:gap-2 shrink-0">
            {/* Contador de Ouro estilo Habitica */}
            <button
              onClick={() => onSelectSection('loja')}
              title="Abrir Loja"
              className="flex items-center gap-1 sm:gap-1.5 bg-[#271b3d] hover:bg-[#36205d] border border-[#6133b4] px-2 sm:px-3 py-1.5 rounded-full text-xs sm:text-sm font-condensed font-bold text-[#ffbe5d] tabular-nums transition shadow-inner"
            >
              <Coins className="w-3.5 h-3.5 sm:w-4 sm:h-4 text-[#ffbe5d] shrink-0" />
              <span>{stats.gold}</span>
            </button>

            {/* Botão Check-in Diário */}
            <button
              onClick={onOpenCheckIn}
              className={`relative flex items-center gap-1.5 text-xs font-condensed font-bold px-2 sm:px-2.5 py-1.5 rounded-md border transition cursor-pointer ${
                canClaimCheckIn
                  ? 'bg-[#24cc8f]/20 hover:bg-[#24cc8f]/30 text-[#24cc8f] border-[#24cc8f] shadow-md'
                  : 'bg-[#36205d] hover:bg-[#271b3d] text-[#ede8ff] border-[#925cf3]/40'
              }`}
              title="Check-in Diário Escalável por Nível"
            >
              <CalendarCheck className="w-3.5 h-3.5 shrink-0" />
              <span className="hidden xl:inline">
                {canClaimCheckIn ? 'Check-in!' : `Check-in (${checkInStreak}d)`}
              </span>
              {canClaimCheckIn && (
                <span className="w-2 h-2 rounded-full bg-[#ffbe5d] animate-ping" />
              )}
            </button>

            {/* Botão Atributos & Conquistas (com indicador de pontos livres) */}
            <button
              onClick={onOpenStats}
              className="relative flex items-center gap-1.5 text-xs font-condensed font-bold px-2 sm:px-2.5 py-1.5 rounded-md bg-[#36205d] hover:bg-[#271b3d] text-[#ede8ff] border border-[#925cf3]/40 transition"
              title="Atributos, Conquistas e Backup"
            >
              <Trophy className="w-3.5 h-3.5 text-[#ffbe5d] shrink-0" />
              <span className="hidden 2xl:inline">Perfil & Conquistas</span>
              <span className="hidden xl:inline 2xl:hidden">Perfil</span>
              {unallocatedPoints > 0 && (
                <span className="ml-0.5 px-1.5 py-0.2 rounded-full bg-[#24cc8f] text-[#1a181d] text-[10px] font-extrabold animate-pulse">
                  +{unallocatedPoints}
                </span>
              )}
            </button>

            {/* Botão Conta / Sincronização */}
            <button
              onClick={onOpenAuth}
              className="flex items-center gap-1.5 text-xs font-condensed font-bold px-2 sm:px-2.5 py-1.5 rounded-md bg-[#36205d] hover:bg-[#271b3d] text-[#ede8ff] border border-[#925cf3]/40 transition"
              title="Perfil e Conta Online"
            >
              <User className="w-3.5 h-3.5 text-[#d6c7ff] shrink-0" />
              <span className="hidden xl:inline">{userEmail ? 'Sincronizado' : 'Entrar'}</span>
            </button>
          </div>
        </div>
      </nav>

      {/* 2. Sub-Navbar Contextual do Habitica (#36205d) */}
      {(activeSection === 'inventario' || activeSection === 'loja') && (
        <div className="bg-[#36205d] border-b border-[#271b3d] px-4">
          <div className="max-w-7xl mx-auto flex items-center gap-2 overflow-x-auto py-1.5 text-xs font-condensed font-bold tracking-wide">
            {activeSection === 'inventario' && (
              <>
                <button
                  onClick={() => onSelectInvTab('equipment')}
                  className={`px-3 py-1.5 rounded-md flex items-center gap-1.5 transition shrink-0 ${
                    invTab === 'equipment'
                      ? 'bg-[#6133b4] text-white shadow-sm'
                      : 'text-[#d6c7ff]/80 hover:text-white hover:bg-[#432874]'
                  }`}
                >
                  <Shield className="w-3.5 h-3.5" />
                  Equipamentos ({ownedEquipmentCount})
                </button>
                <button
                  onClick={() => onSelectInvTab('stable')}
                  className={`px-3 py-1.5 rounded-md flex items-center gap-1.5 transition shrink-0 ${
                    invTab === 'stable'
                      ? 'bg-[#6133b4] text-white shadow-sm'
                      : 'text-[#d6c7ff]/80 hover:text-white hover:bg-[#432874]'
                  }`}
                >
                  <PawPrint className="w-3.5 h-3.5" />
                  Estábulo ({ownedPetsCount}/{ALL_PET_IDS.length})
                </button>
                <button
                  onClick={() => onSelectInvTab('forge')}
                  className={`px-3 py-1.5 rounded-md flex items-center gap-1.5 transition shrink-0 ${
                    invTab === 'forge'
                      ? 'bg-[#6133b4] text-white shadow-sm'
                      : 'text-[#d6c7ff]/80 hover:text-white hover:bg-[#432874]'
                  }`}
                >
                  <Hammer className="w-3.5 h-3.5" />
                  Forja & Fragmentos
                </button>
                <button
                  onClick={() => onSelectInvTab('appearance')}
                  className={`px-3 py-1.5 rounded-md flex items-center gap-1.5 transition shrink-0 ${
                    invTab === 'appearance'
                      ? 'bg-[#6133b4] text-white shadow-sm'
                      : 'text-[#d6c7ff]/80 hover:text-white hover:bg-[#432874]'
                  }`}
                >
                  <Palette className="w-3.5 h-3.5" />
                  Customizar Avatar & Cenários
                </button>
              </>
            )}

            {activeSection === 'loja' &&
              SHOP_SUBTABS.map((st) => (
                <button
                  key={st.id}
                  onClick={() => onSelectShopFilter(st.id)}
                  className={`px-3 py-1.5 rounded-md transition shrink-0 ${
                    shopFilter === st.id
                      ? 'bg-[#6133b4] text-white shadow-sm'
                      : 'text-[#d6c7ff]/80 hover:text-white hover:bg-[#432874]'
                  }`}
                >
                  {st.label}
                </button>
              ))}
          </div>
        </div>
      )}

      {/* 3. Hero & Party Banner Oficial Estilo Habitica (#271b3d) */}
      <div className="bg-[#271b3d] border-b border-[#3a2859] px-4 py-4">
        <div className="max-w-7xl mx-auto flex flex-col lg:flex-row lg:items-center lg:justify-between gap-5">
          {/* Esquerda: Palco Diorama 320x196 do Avatar + 3 Barras Empilhadas */}
          <div className="flex flex-col sm:flex-row sm:items-center gap-4 flex-1 min-w-0">
            <div className="flex flex-col items-center sm:items-start gap-2.5 shrink-0 max-w-full">
              <button
                onClick={() => {
                  onSelectSection('inventario');
                  onSelectInvTab('appearance');
                }}
                className="group relative focus:outline-none max-w-full shrink-0"
                title="Customizar Avatar e Fundo de Cenário"
              >
                <CharacterAvatar
                  appearance={appearance}
                  equipped={equipped}
                  costume={costume}
                  useCostume={useCostume}
                  petId={petId}
                  size="stage"
                  variant="diorama"
                  className="border-2 border-[#6133b4] group-hover:border-[#ffbe5d] transition shadow-xl"
                />
              </button>

              {/* Nome/Classe no Mobile abaixo do Palco Diorama */}
              <div className="sm:hidden w-full space-y-1.5 min-w-0 text-center">
                <button
                  onClick={onOpenAuth}
                  className="font-condensed font-bold text-lg text-white hover:text-[#ffbe5d] truncate block mx-auto"
                >
                  {heroName}
                </button>
                <div className="flex flex-wrap items-center justify-center gap-1.5">
                  <span className="text-[11px] font-condensed font-bold px-2 py-0.5 rounded bg-[#36205d] text-[#ffbe5d] border border-[#6133b4]">
                    Nível {stats.level}
                  </span>
                  <span
                    className={`text-[11px] font-condensed font-bold px-2 py-0.5 rounded border ${classMeta.badgeClass}`}
                  >
                    {classMeta.label}
                  </span>
                  {catchUpPercent > 0 && (
                    <span
                      className="text-[11px] font-condensed font-bold px-2 py-0.5 rounded bg-[#24cc8f]/20 text-[#24cc8f] border border-[#24cc8f]/50"
                      title={`Impulso da Guilda: você ganha +${catchUpPercent}% XP em Estudos e Treinos até alcançar o pelotão da KTZ (Ref. Nv. ${guildReferenceLevel})`}
                    >
                      ⚡ Catch-Up +{catchUpPercent}% XP
                    </span>
                  )}
                </div>
              </div>
            </div>

            {/* 3 Barras Grossas Empilhadas (Estamina, Experiência, Mana) + Identificação do Herói */}
            <div className="flex-1 w-full sm:max-w-md space-y-2.5 min-w-0">
              {/* Topo Desktop: Nome do Herói + Classe + Nível + Status Exausto */}
              <div className="hidden sm:flex flex-wrap items-center justify-between gap-2">
                <div className="flex items-center gap-2">
                  <button
                    onClick={onOpenAuth}
                    className="font-condensed font-bold text-lg text-white hover:text-[#ffbe5d] leading-none transition"
                    title="Editar nome do herói"
                  >
                    {heroName}
                  </button>
                  <span
                    className={`text-[11px] font-condensed font-bold px-2 py-0.5 rounded border ${classMeta.badgeClass}`}
                  >
                    {classMeta.label} · Nv. {stats.level}
                  </span>
                  {catchUpPercent > 0 && (
                    <span
                      className="text-[11px] font-condensed font-bold px-2 py-0.5 rounded bg-[#24cc8f]/20 text-[#24cc8f] border border-[#24cc8f]/50"
                      title={`Impulso da Guilda: você ganha +${catchUpPercent}% XP em Estudos e Treinos até alcançar o pelotão da KTZ (Ref. Nv. ${guildReferenceLevel})`}
                    >
                      ⚡ Catch-Up +{catchUpPercent}% XP
                    </span>
                  )}
                </div>

                {isExhausted && (
                  <span
                    className="inline-flex items-center gap-1 text-[11px] font-bold px-2 py-0.5 rounded bg-[#ff6165]/25 text-[#ffd4d5] border border-[#ff6165]/60"
                    title="Estamina zerada: -30% de Ouro e Dano no Boss (XP normal!)"
                  >
                    <AlertTriangle className="w-3 h-3 text-[#ff6165]" />
                    Exausto (-30% GP/Dano)
                  </span>
                )}
              </div>

              {/* Barra 1: Estamina (STA) */}
              <div className="flex items-center gap-2.5" title="Estamina (STA)">
                <div
                  className={`w-5 h-5 rounded-full flex items-center justify-center shrink-0 ${
                    isExhausted || staminaPct <= 25
                      ? 'bg-[#ff6165]/20'
                      : staminaPct <= 50
                        ? 'bg-[#ffbe5d]/20'
                        : 'bg-[#24cc8f]/20'
                  }`}
                >
                  <Heart
                    className={`w-3.5 h-3.5 ${
                      isExhausted || staminaPct <= 25
                        ? 'text-[#ff6165] fill-[#ff6165]'
                        : staminaPct <= 50
                          ? 'text-[#ffbe5d] fill-[#ffbe5d]'
                          : 'text-[#24cc8f] fill-[#24cc8f]'
                    }`}
                  />
                </div>
                <div className="flex-1">
                  <div className="h-3.5 bg-[#191129] rounded-full overflow-hidden border border-[#3a2859] p-[1px]">
                    <div
                      className={`h-full rounded-full transition-all duration-300 ${
                        isExhausted || staminaPct <= 25
                          ? 'bg-[#ff6165]'
                          : staminaPct <= 50
                            ? 'bg-[#ffbe5d]'
                            : 'bg-[#24cc8f]'
                      }`}
                      style={{ width: `${staminaPct}%` }}
                    />
                  </div>
                </div>
                <span className="text-xs font-condensed font-bold text-[#e6dcff] tabular-nums w-24 text-right">
                  {stats.hp} / {stats.max_hp} STA
                </span>
              </div>

              {/* Barra 2: Experiência (XP) */}
              <div className="flex items-center gap-2.5" title="Experiência (XP)">
                <div className="w-5 h-5 rounded-full bg-[#ffbe5d]/20 flex items-center justify-center shrink-0">
                  <Sparkles className="w-3.5 h-3.5 text-[#ffbe5d] fill-[#ffbe5d]" />
                </div>
                <div className="flex-1">
                  <div className="h-3.5 bg-[#191129] rounded-full overflow-hidden border border-[#3a2859] p-[1px]">
                    <div
                      className="h-full rounded-full bg-[#ffbe5d] transition-all duration-300"
                      style={{ width: `${xpPct}%` }}
                    />
                  </div>
                </div>
                <span className="text-xs font-condensed font-bold text-[#e6dcff] tabular-nums w-24 text-right">
                  {stats.xp} / {stats.xp_to_next} XP
                </span>
              </div>

              {/* Barra 3: Mana (MP) */}
              <div className="flex items-center gap-2.5" title="Mana (MP)">
                <div className="w-5 h-5 rounded-full bg-[#50b5e9]/20 flex items-center justify-center shrink-0">
                  <Zap className="w-3.5 h-3.5 text-[#50b5e9] fill-[#50b5e9]" />
                </div>
                <div className="flex-1">
                  <div className="h-3.5 bg-[#191129] rounded-full overflow-hidden border border-[#3a2859] p-[1px]">
                    <div
                      className="h-full rounded-full bg-[#50b5e9] transition-all duration-300"
                      style={{ width: `${mpPct}%` }}
                    />
                  </div>
                </div>
                <span className="text-xs font-condensed font-bold text-[#e6dcff] tabular-nums w-24 text-right">
                  {stats.mp} / {stats.max_mp} MP
                </span>
              </div>

              {/* Pílulas de Atributos + Alerta Exausto Mobile */}
              <div className="flex flex-wrap items-center gap-1.5 pt-0.5 text-[11px] font-condensed">
                <button
                  onClick={onOpenStats}
                  className="bg-[#191129] hover:bg-[#36205d] border border-[#432874] px-2 py-0.5 rounded text-rose-300 font-bold transition"
                >
                  STR {totalAttributes.str}
                </button>
                <button
                  onClick={onOpenStats}
                  className="bg-[#191129] hover:bg-[#36205d] border border-[#432874] px-2 py-0.5 rounded text-sky-300 font-bold transition"
                >
                  INT {totalAttributes.int}
                </button>
                <button
                  onClick={onOpenStats}
                  className="bg-[#191129] hover:bg-[#36205d] border border-[#432874] px-2 py-0.5 rounded text-emerald-300 font-bold transition"
                >
                  CON {totalAttributes.con}
                </button>
                <button
                  onClick={onOpenStats}
                  className="bg-[#191129] hover:bg-[#36205d] border border-[#432874] px-2 py-0.5 rounded text-amber-300 font-bold transition"
                >
                  PER {totalAttributes.per}
                </button>
                {isExhausted && (
                  <span className="sm:hidden inline-flex items-center gap-1 text-[11px] font-bold px-2 py-0.5 rounded bg-[#ff6165]/25 text-[#ffd4d5] border border-[#ff6165]/60">
                    <AlertTriangle className="w-3 h-3 text-[#ff6165]" />
                    Exausto (-30% GP/Dano)
                  </span>
                )}
              </div>
            </div>
          </div>

          {/* Direita: Banner do Clã KTZ + Mini-Avatares + Card do Boss Progressivo */}
          <div className="flex flex-col sm:flex-row lg:flex-col lg:items-end items-stretch sm:items-center gap-2.5 shrink-0">
            {/* Mini-Avatares dos membros online da KTZ (estilo Party Banner do Habitica) */}
            {remoteMembers.length > 0 && (
              <div className="hidden xl:flex items-center gap-1.5">
                {remoteMembers.slice(0, 4).map((m) => (
                  <button
                    key={m.id}
                    type="button"
                    onClick={() =>
                      onInspectMember ? onInspectMember(m) : onSelectSection('ktz')
                    }
                    className="relative rounded-md focus:outline-none hover:scale-105 transition cursor-pointer"
                    title={`Ver perfil de ${m.username} (Nv.${m.level})`}
                  >
                    <CharacterAvatar
                      appearance={m.appearance}
                      equipped={m.equipped}
                      costume={m.costume}
                      useCostume={m.use_costume}
                      petId={getDisplayedPetId(normalizeStableState(m.stable))}
                      size="sm"
                      variant="portrait"
                      className="border-2 border-[#432874] hover:border-[#ffbe5d] shadow-md"
                    />
                  </button>
                ))}
              </div>
            )}

            {/* Card Oficial do Boss Ativo da KTZ */}
            <button
              onClick={() => onSelectSection('ktz')}
              className="flex items-center gap-3.5 bg-[#191129]/90 hover:bg-[#36205d]/90 border border-[#6133b4] rounded-lg px-3.5 py-2.5 text-left transition min-w-[290px] xl:min-w-[330px] shadow-lg group"
            >
              <div className="relative w-14 h-14 rounded-md bg-[#271b3d] border border-[#4f2a93] flex items-center justify-center shrink-0 overflow-hidden group-hover:border-[#ff6165] transition">
                <img
                  src={bossSprite}
                  alt={bossName}
                  className="w-12 h-12 object-contain [image-rendering:pixelated]"
                />
                <span className="absolute bottom-0 right-0 text-[9px] font-condensed font-bold px-1 bg-black/75 text-[#ffbe5d]">
                  #{bossStage}
                </span>
              </div>

              <div className="flex-1 min-w-0">
                <div className="flex items-center justify-between gap-2 text-xs sm:text-sm font-condensed font-bold text-white mb-1">
                  <span className="flex items-center gap-1 truncate">
                    <Sword className="w-3.5 h-3.5 text-[#ff6165] shrink-0" />
                    {bossName}
                  </span>
                  <span className="text-[10px] font-condensed font-bold text-[#ffbe5d] shrink-0">
                    {(() => {
                      const rawThreat = Math.round(computeBossRawThreat(bossAttack, bossStage));
                      return bossMods?.weakened ? (
                        <span title={`Ameaça bruta ${rawThreat} STA (Atq base ${bossAttack}) reduzida em 25% por Maldição da Fraqueza`}>
                          Atq {Math.max(1, Math.round(rawThreat * 0.75))} <span className="line-through opacity-60">{rawThreat}</span> STA
                        </span>
                      ) : (
                        <span title={`Ameaça bruta ${rawThreat} STA (Atq base ${bossAttack})`}>
                          Atq {rawThreat} STA
                        </span>
                      );
                    })()}
                  </span>
                </div>

                <div className="flex items-center justify-between gap-2 text-[11px] font-condensed text-[#ffd4d5] tabular-nums mb-1">
                  <span>Boss #{bossStage}</span>
                  <span>
                    {bossHp} / {bossMaxHp} HP
                  </span>
                </div>

                <div className="w-full h-2.5 bg-[#271b3d] rounded-full overflow-hidden border border-[#432874]">
                  <div
                    className="h-full bg-[#ff6165] transition-all duration-300"
                    style={{ width: `${bossPct}%` }}
                  />
                </div>

                {(() => {
                  const hasArmorShred = hasBossStatus(bossMods, 'armor_shred');
                  const hasMrShred = hasBossStatus(bossMods, 'mr_shred');
                  const paralyzedStacks =
                    bossMods?.statusEffects?.find((e) => e.id === 'boss_paralyzed')?.stacks ?? 0;
                  const blindedVal = getBossStatusValue(bossMods?.statusEffects, 'boss_blinded');
                  if (
                    !bossMods?.vulnerable &&
                    !bossMods?.weakened &&
                    !hasArmorShred &&
                    !hasMrShred &&
                    paralyzedStacks <= 0 &&
                    blindedVal <= 0
                  ) {
                    return null;
                  }
                  return (
                    <div className="flex flex-wrap items-center gap-1 mt-1.5">
                      {bossMods?.vulnerable && (
                        <span
                          className="text-[9px] font-condensed font-bold px-1.5 py-0.5 rounded bg-rose-950/80 text-rose-200 border border-rose-500/50"
                          title="Quebra-Guarda ativo: +20% de dano no Boss"
                        >
                          🎯 Vulnerável +20%
                        </span>
                      )}
                      {bossMods?.weakened && (
                        <span
                          className="text-[9px] font-condensed font-bold px-1.5 py-0.5 rounded bg-sky-950/80 text-sky-200 border border-sky-500/50"
                          title="Maldição da Fraqueza ativa: -25% ataque do Boss"
                        >
                          🌀 Enfraquecido -25%
                        </span>
                      )}
                      {hasArmorShred && (
                        <span
                          className="text-[9px] font-condensed font-bold px-1.5 py-0.5 rounded bg-orange-950/80 text-orange-200 border border-orange-500/50"
                          title={`Armadura reduzida em ${getBossStatusValue(bossMods?.statusEffects, 'armor_shred')}%`}
                        >
                          🔨 -{getBossStatusValue(bossMods?.statusEffects, 'armor_shred')}% ARM
                        </span>
                      )}
                      {hasMrShred && (
                        <span
                          className="text-[9px] font-condensed font-bold px-1.5 py-0.5 rounded bg-violet-950/80 text-violet-200 border border-violet-500/50"
                          title={`Resistência Mágica reduzida em ${getBossStatusValue(bossMods?.statusEffects, 'mr_shred')}%`}
                        >
                          🔮 -{getBossStatusValue(bossMods?.statusEffects, 'mr_shred')}% RM
                        </span>
                      )}
                      {paralyzedStacks > 0 && (
                        <span
                          className="text-[9px] font-condensed font-bold px-1.5 py-0.5 rounded bg-yellow-950/80 text-yellow-200 border border-yellow-500/50"
                          title={`Boss Paralisado por ${paralyzedStacks} ações`}
                        >
                          ⚡ Paralisado ({paralyzedStacks}x)
                        </span>
                      )}
                      {blindedVal > 0 && (
                        <span
                          className="text-[9px] font-condensed font-bold px-1.5 py-0.5 rounded bg-emerald-950/80 text-emerald-200 border border-emerald-500/50"
                          title={`Boss Cegado: ${blindedVal}% de chance de erro`}
                        >
                          👁️ Cego {blindedVal}%
                        </span>
                      )}
                    </div>
                  );
                })()}
              </div>
            </button>
          </div>
        </div>
      </div>
    </header>
  );
}
