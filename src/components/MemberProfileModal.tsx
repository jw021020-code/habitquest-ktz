'use client';

import React, { useState } from 'react';
import {
  Award,
  BookOpen,
  Coins,
  Dumbbell,
  Eye,
  Heart,
  PawPrint,
  Shield,
  Sparkles,
  Sword,
  Trophy,
  X,
  Zap,
} from 'lucide-react';
import {
  ACHIEVEMENT_CATEGORIES,
  AchievementCategory,
  ACHIEVEMENTS,
  buildAchievementContext,
  DEFAULT_METRICS,
} from '@/lib/game/achievements';
import { formatFullDateTime, formatShortDateTime } from '@/lib/game/datetime';
import {
  computeDeckBonuses,
  formatCardBonusPills,
  getCardById,
  TOTAL_COLLECTIBLE_CARDS,
} from '@/lib/game/universes';
import {
  Attributes,
  computeTotalAttributes,
  EQUIPMENT_CATALOG,
  EquipmentSlot,
  EquippedGear,
  getEquipmentById,
  getEquipmentShopIconPath,
  getItemAffinityTier,
  getItemEffectiveStats,
  getItemRarity,
  RARITY_META,
} from '@/lib/game/items';
import {
  ALL_PET_IDS,
  computeStableBonuses,
  formatPetName,
  getDisplayedPetId,
  getPetSpritePath,
  normalizeStableState,
} from '@/lib/game/pets';
import { CLASS_INFO } from '@/lib/game/skills';
import { RemoteProfile } from '@/lib/supabase/data';
import { formatCardioEntryBadge, getCardioEquivalentKm } from '@/lib/game/cardio';
import { CharacterAvatar } from './CharacterAvatar';
import { getStudyDisplayTitle } from './StudyLogCard';

interface MemberProfileModalProps {
  member: RemoteProfile | null;
  bossStage: number;
  bossInstanceId?: string | null;
  onClose: () => void;
}

const ALL_SLOTS: EquipmentSlot[] = [
  'weapon',
  'shield',
  'armor',
  'head',
  'headAccessory',
  'eyewear',
  'body',
  'back',
];

const SLOT_LABEL: Record<EquipmentSlot, string> = {
  weapon: 'Arma',
  shield: 'Escudo',
  armor: 'Armadura',
  head: 'Capacete',
  headAccessory: 'Acess. Cabeça',
  eyewear: 'Óculos',
  body: 'Acess. Corpo',
  back: 'Capa / Costas',
};

function formatEffectiveStats(stats: Attributes): string {
  const parts: string[] = [];
  if (stats.str) parts.push(`STR +${stats.str}`);
  if (stats.int) parts.push(`INT +${stats.int}`);
  if (stats.con) parts.push(`CON +${stats.con}`);
  if (stats.per) parts.push(`PER +${stats.per}`);
  return parts.join(' · ') || 'Visual';
}

function SlotGrid({
  gear,
  heroClass,
  isCostume,
  enhancements,
}: {
  gear: EquippedGear;
  heroClass: RemoteProfile['hero_class'];
  isCostume?: boolean;
  enhancements?: Record<string, number>;
}) {
  return (
    <div className="grid grid-cols-2 sm:grid-cols-4 gap-2.5">
      {ALL_SLOTS.map((slot) => {
        const item = getEquipmentById(gear?.[slot]);
        const rarity = item ? getItemRarity(item) : null;
        const rarityMeta = rarity ? RARITY_META[rarity] : null;
        const affinityTier = item && !isCostume ? getItemAffinityTier(item, heroClass) : 'none';
        const enhLv = item && !isCostume ? (enhancements?.[item.id] ?? 0) : 0;
        const effStats = item && !isCostume ? getItemEffectiveStats(item, heroClass, enhLv) : null;

        return (
          <div
            key={slot}
            style={
              rarityMeta && rarityMeta.glowShadow !== 'none'
                ? { boxShadow: rarityMeta.glowShadow }
                : undefined
            }
            title={item && rarityMeta ? `${item.name} (${rarityMeta.label})` : undefined}
            className={`rounded-md border p-2.5 flex flex-col items-center text-center gap-1.5 ${
              item
                ? rarityMeta && rarity !== 'common'
                  ? `${isCostume ? 'bg-[#1c2b29]' : 'bg-[#1a181d]'} ${rarityMeta.cardBorderClass}`
                  : isCostume
                    ? 'bg-[#1c2b29] border-[#24cc8f]/45'
                    : 'bg-[#1a181d] border-[#6133b4]/60'
                : 'bg-[#1a181d]/50 border-[#342e40] opacity-65'
            }`}
          >
            <div className="w-12 h-12 rounded bg-[#271b3d] border border-[#432874] flex items-center justify-center shrink-0">
              {item ? (
                <img
                  src={getEquipmentShopIconPath(item.id)}
                  alt={item.name}
                  className="w-11 h-11 object-contain [image-rendering:pixelated]"
                />
              ) : (
                <span className="text-[10px] text-[#6e677d]">Vazio</span>
              )}
            </div>

            <div className="w-full min-w-0">
              <div className="text-[10px] font-condensed font-bold uppercase text-[#a8a1b5]">
                {SLOT_LABEL[slot]}
              </div>
              <div className="text-xs font-condensed font-bold text-white truncate">
                {item ? `${item.name}${enhLv > 0 ? ` +${enhLv}` : ''}` : '—'}
              </div>
            </div>

            {item && affinityTier !== 'none' && (
              <span className="text-[9px] font-condensed font-bold px-1.5 py-0.2 rounded bg-[#ffbe5d]/20 text-[#ffbe5d] border border-[#ffbe5d]/40">
                {affinityTier === 'primary' ? '+50% Afinidade' : '+30% Afinidade'}
              </span>
            )}

            {effStats && (
              <div className="text-[10px] font-condensed font-bold text-[#24cc8f]">
                {formatEffectiveStats(effStats)}
              </div>
            )}
          </div>
        );
      })}
    </div>
  );
}

export function MemberProfileModal({
  member,
  bossStage,
  bossInstanceId,
  onClose,
}: MemberProfileModalProps) {
  if (!member) return null;
  return (
    <MemberProfileModalContent
      key={member.id}
      member={member}
      bossStage={bossStage}
      bossInstanceId={bossInstanceId}
      onClose={onClose}
    />
  );
}

function MemberProfileModalContent({
  member,
  bossStage,
  bossInstanceId,
  onClose,
}: {
  member: RemoteProfile;
  bossStage: number;
  bossInstanceId?: string | null;
  onClose: () => void;
}) {
  const [tab, setTab] = useState<'gear' | 'history' | 'collection'>('gear');
  const [previewCostume, setPreviewCostume] = useState<boolean | null>(null);
  const [achFilter, setAchFilter] = useState<'all' | AchievementCategory>('all');

  const showCostumeOnStage = previewCostume ?? member.use_costume;
  const clsMeta = CLASS_INFO[member.hero_class] ?? CLASS_INFO.apprentice;
  const metrics = { ...DEFAULT_METRICS, ...(member.metrics ?? {}) };
  const gearAttrs = computeTotalAttributes(
    member.equipped ?? {},
    member.hero_class,
    metrics.itemEnhancements
  );
  const alloc = member.allocated_stats ?? { str: 0, int: 0, con: 0, per: 0 };
  const buffs = member.buffs ?? { str: 0, int: 0, con: 0, per: 0 };
  const stableState = normalizeStableState(member.stable);
  const stableBonuses = computeStableBonuses(stableState);
  const baseDeckBonuses = computeDeckBonuses(metrics.universes?.equippedDeck ?? []);
  const deckBonuses = {
    ...baseDeckBonuses,
    bossDamagePct: baseDeckBonuses.bossDamagePct + (stableBonuses.deckBonuses.bossDamagePct ?? 0),
    goldPct: baseDeckBonuses.goldPct + (stableBonuses.deckBonuses.goldPct ?? 0),
    skillDamagePct: baseDeckBonuses.skillDamagePct + (stableBonuses.deckBonuses.skillDamagePct ?? 0),
    critChancePct: baseDeckBonuses.critChancePct + (stableBonuses.deckBonuses.critChancePct ?? 0),
    dropChancePct: baseDeckBonuses.dropChancePct + (stableBonuses.deckBonuses.dropChancePct ?? 0),
    assistPct: baseDeckBonuses.assistPct + (stableBonuses.deckBonuses.assistPct ?? 0),
    fragmentsPct: baseDeckBonuses.fragmentsPct + (stableBonuses.deckBonuses.fragmentsPct ?? 0),
    staminaMitigationPct: Math.min(30, baseDeckBonuses.staminaMitigationPct + (stableBonuses.deckBonuses.staminaMitigationPct ?? 0)),
  };
  const discoveredCardsCount = Object.values(metrics.universes?.ownedCards ?? {}).filter(
    (c) => c > 0
  ).length;
  const totalAttrs: Attributes = {
    str: gearAttrs.str + (alloc.str ?? 0) + (buffs.str ?? 0) + deckBonuses.attrs.str + stableBonuses.attrs.str,
    int: gearAttrs.int + (alloc.int ?? 0) + (buffs.int ?? 0) + deckBonuses.attrs.int + stableBonuses.attrs.int,
    con: gearAttrs.con + (alloc.con ?? 0) + (buffs.con ?? 0) + deckBonuses.attrs.con + stableBonuses.attrs.con,
    per: gearAttrs.per + (alloc.per ?? 0) + (buffs.per ?? 0) + deckBonuses.attrs.per + stableBonuses.attrs.per,
  };

  const studyEntries = Array.isArray(member.study_entries) ? member.study_entries : [];
  const workoutEntries = Array.isArray(member.workout_entries) ? member.workout_entries : [];
  const ownedPetsCount = Object.keys(member.stable?.pets ?? {}).length;
  const ownedEquipCount = Array.isArray(member.inventory) ? member.inventory.length : 0;

  const totalStudyMinutes = studyEntries.reduce((acc, s) => acc + (s.minutes || 0), 0);
  const totalQuestions = studyEntries.reduce(
    (acc, s) => acc + (s.didQuestions ? s.questionsDone || 0 : 0),
    0
  );
  const totalRunKm = workoutEntries.reduce(
    (acc, w) => acc + getCardioEquivalentKm(w),
    0
  );
  const sameBoss =
    metrics.currentBossStage === bossStage &&
    (!bossInstanceId || !metrics.currentBossInstanceId || metrics.currentBossInstanceId === bossInstanceId);
  const bossDmg = sameBoss ? (metrics.currentBossDamage ?? 0) : 0;
  const bossAssist = sameBoss ? (metrics.currentBossAssist ?? 0) : 0;

  const staPct = Math.max(0, Math.min(100, Math.round((member.hp / Math.max(1, member.max_hp)) * 100)));
  const mpPct = Math.max(0, Math.min(100, Math.round((member.mp / Math.max(1, member.max_mp)) * 100)));
  const xpPct = Math.max(0, Math.min(100, Math.round((member.xp / Math.max(1, member.xp_to_next)) * 100)));

  return (
    <div
      className="fixed inset-0 z-50 bg-black/80 backdrop-blur-sm flex items-center justify-center p-3 sm:p-5 select-none"
      onClick={onClose}
    >
      <div
        className="w-full max-w-6xl max-h-[90vh] bg-[#23202a] border-2 border-[#6133b4] rounded-lg shadow-2xl flex flex-col overflow-hidden"
        onClick={(e) => e.stopPropagation()}
      >
        {/* Cabeçalho */}
        <div className="bg-[#36205d] border-b border-[#4f2a93] px-5 py-3 flex items-center justify-between gap-3 shrink-0">
          <div className="flex items-center gap-2.5 min-w-0">
            <Eye className="w-5 h-5 text-[#ffbe5d] shrink-0" />
            <div className="min-w-0">
              <div className="flex flex-wrap items-center gap-2">
                <h2 className="font-condensed font-bold text-lg text-white truncate">
                  {member.username}
                </h2>
                <span
                  className={`text-[10px] font-condensed font-bold px-2 py-0.5 rounded border ${clsMeta.badgeClass}`}
                >
                  {clsMeta.label} · Nv.{member.level}
                </span>
                {member.rebirths > 0 && (
                  <span className="text-[10px] font-condensed font-bold px-2 py-0.5 rounded bg-[#ffbe5d]/20 text-[#ffbe5d] border border-[#ffbe5d]/40">
                    🔄 {member.rebirths} Renasc.
                  </span>
                )}
              </div>
            </div>
          </div>

          <button
            onClick={onClose}
            className="p-1.5 rounded bg-[#271b3d] hover:bg-[#432874] text-[#d6c7ff] hover:text-white transition shrink-0"
            aria-label="Fechar Perfil"
          >
            <X className="w-4 h-4" />
          </button>
        </div>

        {/* Corpo com Scroll */}
        <div className="flex-1 overflow-y-auto p-4 sm:p-5 space-y-5">
          {/* Bloco Superior: Palco + Barras + Atributos */}
          <div className="bg-[#1a181d] border border-[#3a3447] rounded-md p-4 grid grid-cols-1 md:grid-cols-12 gap-4 items-center">
            <div className="md:col-span-5 flex flex-col items-center gap-2 min-w-0">
              <CharacterAvatar
                appearance={member.appearance}
                equipped={member.equipped ?? {}}
                costume={member.costume ?? {}}
                useCostume={showCostumeOnStage}
                petId={getDisplayedPetId(stableState)}
                size="showcase"
                variant="diorama"
                className="border-2 border-[#6133b4] shadow-xl"
              />
              <div className="flex items-center gap-1.5">
                <button
                  onClick={() => setPreviewCostume(false)}
                  className={`px-2.5 py-1 rounded text-[11px] font-condensed font-bold transition cursor-pointer ${
                    !showCostumeOnStage
                      ? 'bg-[#6133b4] text-white'
                      : 'bg-[#23202a] text-[#a8a1b5] hover:text-white'
                  }`}
                >
                  Batalha
                </button>
                <button
                  onClick={() => setPreviewCostume(true)}
                  className={`px-2.5 py-1 rounded text-[11px] font-condensed font-bold transition cursor-pointer ${
                    showCostumeOnStage
                      ? 'bg-[#24cc8f]/25 border border-[#24cc8f] text-[#24cc8f]'
                      : 'bg-[#23202a] text-[#a8a1b5] hover:text-white'
                  }`}
                >
                  Fantasia
                </button>
              </div>
            </div>

            <div className="md:col-span-7 space-y-3">
              {/* Barras STA, MP, XP */}
              <div className="space-y-2">
                <div className="flex items-center gap-2 text-xs font-condensed">
                  <Heart className="w-3.5 h-3.5 text-[#ff6165] fill-[#ff6165] shrink-0" />
                  <span className="w-12 text-[#cfc8dc] font-bold">STA</span>
                  <div className="flex-1 h-2.5 bg-[#271b3d] rounded-full overflow-hidden">
                    <div className="h-full bg-[#ff6165]" style={{ width: `${staPct}%` }} />
                  </div>
                  <span className="w-16 text-right tabular-nums text-white font-bold">
                    {member.hp}/{member.max_hp}
                  </span>
                </div>

                <div className="flex items-center gap-2 text-xs font-condensed">
                  <Zap className="w-3.5 h-3.5 text-[#50b5e9] fill-[#50b5e9] shrink-0" />
                  <span className="w-12 text-[#cfc8dc] font-bold">MP</span>
                  <div className="flex-1 h-2.5 bg-[#271b3d] rounded-full overflow-hidden">
                    <div className="h-full bg-[#50b5e9]" style={{ width: `${mpPct}%` }} />
                  </div>
                  <span className="w-16 text-right tabular-nums text-white font-bold">
                    {member.mp}/{member.max_mp}
                  </span>
                </div>

                <div className="flex items-center gap-2 text-xs font-condensed">
                  <Sparkles className="w-3.5 h-3.5 text-[#ffbe5d] shrink-0" />
                  <span className="w-12 text-[#cfc8dc] font-bold">XP</span>
                  <div className="flex-1 h-2.5 bg-[#271b3d] rounded-full overflow-hidden">
                    <div className="h-full bg-[#ffbe5d]" style={{ width: `${xpPct}%` }} />
                  </div>
                  <span className="w-20 text-right tabular-nums text-white font-bold">
                    {member.xp}/{member.xp_to_next}
                  </span>
                </div>
              </div>

              {/* Atributos Totais Efetivos */}
              <div className="grid grid-cols-4 gap-2 pt-1">
                {[
                  { label: 'STR', val: totalAttrs.str, color: 'text-rose-400 border-rose-500/30' },
                  { label: 'INT', val: totalAttrs.int, color: 'text-sky-400 border-sky-500/30' },
                  { label: 'CON', val: totalAttrs.con, color: 'text-emerald-400 border-emerald-500/30' },
                  { label: 'PER', val: totalAttrs.per, color: 'text-amber-400 border-amber-500/30' },
                ].map((a) => (
                  <div
                    key={a.label}
                    className={`bg-[#23202a] border rounded-md py-2 px-2 text-center ${a.color}`}
                  >
                    <div className="text-[10px] font-condensed font-bold uppercase opacity-80">
                      {a.label}
                    </div>
                    <div className="text-base font-condensed font-bold tabular-nums">{a.val}</div>
                  </div>
                ))}
              </div>

              {/* Resumo Rápido */}
              <div className="flex flex-wrap items-center gap-2 text-[11px] font-condensed font-bold pt-1">
                <span className="px-2.5 py-1 rounded bg-[#23202a] border border-[#3a3447] text-[#ffbe5d] flex items-center gap-1">
                  <Coins className="w-3.5 h-3.5" /> {member.gold} GP
                </span>
                <span className="px-2.5 py-1 rounded bg-[#23202a] border border-[#3a3447] text-[#24cc8f]">
                  ⚔️ Boss Atual: {bossDmg} dano{bossAssist > 0 ? ` · 🤝 ${bossAssist} assist.` : ''}
                </span>
                <span className="px-2.5 py-1 rounded bg-[#23202a] border border-[#3a3447] text-[#d6c7ff]">
                  🏆 {metrics.bossesDefeated} bosses vencidos
                </span>
              </div>
            </div>
          </div>

          {/* Sub-abas do Perfil */}
          <div className="flex flex-wrap gap-2 border-b border-[#3a3447] pb-2">
            {[
              { id: 'gear' as const, label: 'Equipamentos' },
              { id: 'history' as const, label: `Estudos (${studyEntries.length}) e Treinos (${workoutEntries.length})` },
              { id: 'collection' as const, label: 'Estábulo e Conquistas' },
            ].map((t) => (
              <button
                key={t.id}
                onClick={() => setTab(t.id)}
                className={`px-3.5 py-1.5 rounded text-xs font-condensed font-bold uppercase tracking-wide transition cursor-pointer ${
                  tab === t.id
                    ? 'bg-[#6133b4] text-white'
                    : 'bg-[#1a181d] text-[#a8a1b5] hover:text-white border border-[#342e40]'
                }`}
              >
                {t.label}
              </button>
            ))}
          </div>

          {/* ABA 1: EQUIPAMENTOS (BATALHA + FANTASIA) */}
          {tab === 'gear' && (
            <div className="space-y-5">
              <div className="space-y-2.5">
                <div className="flex items-center justify-between">
                  <h3 className="text-xs font-condensed font-bold uppercase tracking-wider text-[#d6c7ff] flex items-center gap-1.5">
                    <Sword className="w-4 h-4 text-[#ffbe5d]" />
                    Equipamentos de Batalha (Atributos + Afinidade)
                  </h3>
                </div>
                <SlotGrid
                    gear={member.equipped ?? {}}
                    heroClass={member.hero_class}
                    enhancements={metrics.itemEnhancements}
                  />
              </div>

              <div className="space-y-2.5">
                <div className="flex items-center justify-between">
                  <h3 className="text-xs font-condensed font-bold uppercase tracking-wider text-[#24cc8f] flex items-center gap-1.5">
                    <Sparkles className="w-4 h-4" />
                    Equipamentos Visuais / Fantasia
                  </h3>
                  <span
                    className={`text-[10px] font-condensed font-bold px-2 py-0.5 rounded border ${
                      member.use_costume
                        ? 'bg-[#24cc8f]/20 text-[#24cc8f] border-[#24cc8f]/40'
                        : 'bg-[#1a181d] text-[#8a8299] border-[#3a3447]'
                    }`}
                  >
                    {member.use_costume ? '✓ Fantasia Ativa no Avatar' : 'Fantasia Inativa'}
                  </span>
                </div>
                <SlotGrid
                  gear={member.costume ?? {}}
                  heroClass={member.hero_class}
                  isCostume
                />
              </div>

              {/* Deck de Cartas de Universos */}
              <div>
                <div className="flex items-center justify-between gap-2 mb-2.5">
                  <h3 className="text-xs font-condensed font-bold uppercase tracking-wider text-[#ffbe5d]">
                    🃏 Deck de Universos ({(metrics.universes?.equippedDeck ?? []).length}/3)
                  </h3>
                  <span className="text-[10px] font-condensed font-bold text-[#a8a1b5]">
                    Álbum: {discoveredCardsCount}/{TOTAL_COLLECTIBLE_CARDS} cartas
                  </span>
                </div>
                {(metrics.universes?.equippedDeck ?? []).length === 0 ? (
                  <div className="bg-[#1a181d] border border-[#3a3447] rounded-md p-3 text-xs text-[#8a8299]">
                    Nenhuma carta equipada no Deck ainda.
                  </div>
                ) : (
                  <div className="grid grid-cols-1 sm:grid-cols-3 gap-2.5">
                    {(metrics.universes?.equippedDeck ?? []).slice(0, 3).map((cid) => {
                      const card = getCardById(cid);
                      if (!card) return null;
                      const meta = RARITY_META[card.rarity];
                      return (
                        <div
                          key={card.id}
                          style={meta.glowShadow !== 'none' ? { boxShadow: meta.glowShadow } : undefined}
                          className={`bg-[#1a181d] border rounded-md p-2.5 flex items-center gap-2.5 ${meta.cardBorderClass}`}
                        >
                          <img
                            src={card.imagePath}
                            alt={card.name}
                            className="w-11 h-15 rounded object-cover object-top border border-[#432874] shrink-0"
                          />
                          <div className="min-w-0">
                            <div className="text-xs font-condensed font-bold text-white truncate">
                              {card.name}
                            </div>
                            <span className={`inline-block text-[9px] font-condensed font-bold px-1 py-0.2 rounded border mt-0.5 ${meta.badgeClass}`}>
                              {meta.label}
                            </span>
                            <div className="text-[10px] font-condensed text-[#24cc8f] truncate mt-0.5">
                              {formatCardBonusPills(card.bonuses).join(' · ')}
                            </div>
                          </div>
                        </div>
                      );
                    })}
                  </div>
                )}
              </div>
            </div>
          )}

          {/* ABA 2: HISTÓRICO DE ESTUDOS E TREINOS FÍSICOS */}
          {tab === 'history' && (
            <div className="space-y-4">
              {/* Totais do Jogador */}
              <div className="grid grid-cols-2 sm:grid-cols-4 gap-2.5">
                <div className="bg-[#1a181d] border border-[#3a3447] rounded-md p-3 text-center">
                  <div className="text-[11px] font-condensed text-[#a8a1b5] uppercase">
                    Horas de Estudo
                  </div>
                  <div className="text-base font-condensed font-bold text-[#925cf3] mt-0.5">
                    {(totalStudyMinutes / 60).toFixed(1).replace('.', ',')}h ({totalStudyMinutes} min)
                  </div>
                </div>
                <div className="bg-[#1a181d] border border-[#3a3447] rounded-md p-3 text-center">
                  <div className="text-[11px] font-condensed text-[#a8a1b5] uppercase">
                    Questões Feitas
                  </div>
                  <div className="text-base font-condensed font-bold text-[#ffbe5d] mt-0.5">
                    {totalQuestions}
                  </div>
                </div>
                <div className="bg-[#1a181d] border border-[#3a3447] rounded-md p-3 text-center">
                  <div className="text-[11px] font-condensed text-[#a8a1b5] uppercase">
                    Cárdio (km eq.)
                  </div>
                  <div className="text-base font-condensed font-bold text-[#24cc8f] mt-0.5">
                    {totalRunKm.toFixed(1).replace('.', ',')} km eq.
                  </div>
                </div>
                <div className="bg-[#1a181d] border border-[#3a3447] rounded-md p-3 text-center">
                  <div className="text-[11px] font-condensed text-[#a8a1b5] uppercase">
                    Treinos Físicos
                  </div>
                  <div className="text-base font-condensed font-bold text-white mt-0.5">
                    {workoutEntries.length}
                  </div>
                </div>
              </div>

              <div className="grid grid-cols-1 md:grid-cols-2 gap-4">
                {/* Coluna Estudos */}
                <div className="bg-[#1a181d] border border-[#3a3447] rounded-md overflow-hidden">
                  <div className="bg-[#2c2836] border-b border-[#3a3447] px-3.5 py-2 flex items-center justify-between">
                    <span className="text-xs font-condensed font-bold uppercase text-white flex items-center gap-1.5">
                      <BookOpen className="w-3.5 h-3.5 text-[#925cf3]" />
                      Histórico de Estudos ({studyEntries.length})
                    </span>
                  </div>
                  <div className="p-2.5 space-y-2 max-h-72 overflow-y-auto">
                    {studyEntries.length === 0 ? (
                      <p className="text-xs text-[#8a8299] text-center py-6">
                        Nenhum estudo registrado ainda.
                      </p>
                    ) : (
                      studyEntries.map((s) => (
                        <div
                          key={s.id}
                          className="bg-[#23202a] border border-[#342e40] rounded px-3 py-2 text-xs"
                        >
                          <div className="flex items-center justify-between gap-2">
                            <span className="font-condensed font-bold text-white truncate">
                              {getStudyDisplayTitle(s)}
                            </span>
                            <span
                              className="text-[10px] text-[#8a8299] shrink-0 whitespace-nowrap tabular-nums"
                              title={formatFullDateTime(s.loggedAt)}
                            >
                              {formatShortDateTime(s.loggedAt, s.createdAt)}
                            </span>
                          </div>
                          <div className="flex flex-wrap items-center gap-2 mt-1 text-[11px] font-condensed">
                            {s.minutes > 0 && (
                              <span className="text-[#d6c7ff]">⏱️ {s.minutes} min</span>
                            )}
                            {s.didQuestions && s.questionsDone > 0 && (
                              <span className="text-[#ffbe5d]">📝 {s.questionsDone} questões</span>
                            )}
                          </div>
                        </div>
                      ))
                    )}
                  </div>
                </div>

                {/* Coluna Treinos Físicos */}
                <div className="bg-[#1a181d] border border-[#3a3447] rounded-md overflow-hidden">
                  <div className="bg-[#2c2836] border-b border-[#3a3447] px-3.5 py-2 flex items-center justify-between">
                    <span className="text-xs font-condensed font-bold uppercase text-white flex items-center gap-1.5">
                      <Dumbbell className="w-3.5 h-3.5 text-[#24cc8f]" />
                      Histórico de Treinos ({workoutEntries.length})
                    </span>
                  </div>
                  <div className="p-2.5 space-y-2 max-h-72 overflow-y-auto">
                    {workoutEntries.length === 0 ? (
                      <p className="text-xs text-[#8a8299] text-center py-6">
                        Nenhum treino registrado ainda.
                      </p>
                    ) : (
                      workoutEntries.map((w) => (
                        <div
                          key={w.id}
                          className="bg-[#23202a] border border-[#342e40] rounded px-3 py-2 text-xs"
                        >
                          <div className="flex items-center justify-between gap-2">
                            <div className="flex flex-wrap items-center gap-1.5">
                              {w.cardio && (
                                <span className="px-1.5 py-0.5 rounded bg-[#ffbe5d]/20 text-[#ffbe5d] text-[10px] font-condensed font-bold">
                                  🏃 {formatCardioEntryBadge(w)}
                                </span>
                              )}
                              {w.musculacao && (
                                <span className="px-1.5 py-0.5 rounded bg-[#925cf3]/20 text-[#d6c7ff] text-[10px] font-condensed font-bold">
                                  🏋️ Musculação{w.muscleGroup ? ` (${w.muscleGroup})` : ''}
                                </span>
                              )}
                            </div>
                            <span
                              className="text-[10px] text-[#8a8299] shrink-0 whitespace-nowrap tabular-nums"
                              title={formatFullDateTime(w.loggedAt)}
                            >
                              {formatShortDateTime(w.loggedAt, w.createdAt)}
                            </span>
                          </div>
                          {w.notes && (
                            <p className="text-[11px] text-[#cfc8dc] mt-1">{w.notes}</p>
                          )}
                        </div>
                      ))
                    )}
                  </div>
                </div>
              </div>
            </div>
          )}

          {/* ABA 3: ESTÁBULO & CONQUISTAS */}
          {tab === 'collection' && (
            <div className="space-y-4">
              <div className="grid grid-cols-1 sm:grid-cols-3 gap-3">
                <div className="bg-[#1a181d] border border-[#3a3447] rounded-md p-3 flex items-center gap-3">
                  {member.stable?.equippedPet ? (
                    <img
                      src={getPetSpritePath(member.stable.equippedPet)}
                      alt={member.stable.equippedPet}
                      className="w-12 h-12 object-contain [image-rendering:pixelated]"
                    />
                  ) : (
                    <PawPrint className="w-8 h-8 text-[#6e677d]" />
                  )}
                  <div>
                    <div className="text-[10px] font-condensed uppercase text-[#a8a1b5]">
                      Mascote Ativo
                    </div>
                    <div className="text-xs font-condensed font-bold text-white">
                      {member.stable?.equippedPet
                        ? formatPetName(member.stable.equippedPet)
                        : 'Nenhum equipado'}
                    </div>
                  </div>
                </div>

                <div className="bg-[#1a181d] border border-[#3a3447] rounded-md p-3 flex items-center gap-3">
                  <Shield className="w-8 h-8 text-[#925cf3]" />
                  <div>
                    <div className="text-[10px] font-condensed uppercase text-[#a8a1b5]">
                      Equipamentos
                    </div>
                    <div className="text-sm font-condensed font-bold text-white">
                      {ownedEquipCount} / {EQUIPMENT_CATALOG.length}
                    </div>
                  </div>
                </div>

                <div className="bg-[#1a181d] border border-[#3a3447] rounded-md p-3 flex items-center gap-3">
                  <Trophy className="w-8 h-8 text-[#ffbe5d]" />
                  <div>
                    <div className="text-[10px] font-condensed uppercase text-[#a8a1b5]">
                      Mascotes no Estábulo
                    </div>
                    <div className="text-sm font-condensed font-bold text-white">
                      {ownedPetsCount} / {ALL_PET_IDS.length}
                    </div>
                  </div>
                </div>
              </div>

              <div className="space-y-2.5">
                <div className="flex flex-wrap items-center justify-between gap-2">
                  <h3 className="text-xs font-condensed font-bold uppercase tracking-wider text-[#d6c7ff] flex items-center gap-1.5">
                    <Award className="w-4 h-4 text-[#ffbe5d]" />
                    Conquistas
                  </h3>
                  <div className="flex flex-wrap gap-1">
                    <button
                      type="button"
                      onClick={() => setAchFilter('all')}
                      className={`px-2 py-0.5 rounded text-[10px] font-condensed font-bold transition cursor-pointer ${
                        achFilter === 'all'
                          ? 'bg-[#6133b4] text-white'
                          : 'bg-[#1a181d] text-[#a8a1b5] hover:text-white border border-[#3a3447]'
                      }`}
                    >
                      Todas
                    </button>
                    {ACHIEVEMENT_CATEGORIES.map((cat) => (
                      <button
                        key={cat.id}
                        type="button"
                        onClick={() => setAchFilter(cat.id)}
                        className={`px-2 py-0.5 rounded text-[10px] font-condensed font-bold transition cursor-pointer ${
                          achFilter === cat.id
                            ? 'bg-[#6133b4] text-white'
                            : 'bg-[#1a181d] text-[#a8a1b5] hover:text-white border border-[#3a3447]'
                        }`}
                      >
                        {cat.label}
                      </button>
                    ))}
                  </div>
                </div>
                <div className="grid grid-cols-1 sm:grid-cols-2 gap-2">
                  {(() => {
                    const achCtx = buildAchievementContext(
                      member.level,
                      metrics,
                      studyEntries,
                      workoutEntries
                    );
                    return ACHIEVEMENTS.filter(
                      (ach) => achFilter === 'all' || ach.category === achFilter
                    ).map((ach) => {
                      const unlocked = ach.check(achCtx);
                      const cur = ach.getCurrent(achCtx);
                      const pct = Math.max(0, Math.min(100, Math.round((cur / ach.target) * 100)));
                      return (
                        <div
                          key={ach.id}
                          className={`rounded-md border p-2.5 flex items-start gap-2.5 ${
                            unlocked
                              ? 'bg-[#2c2240]/60 border-[#925cf3]/60'
                              : 'bg-[#1a181d]/50 border-[#342e40] opacity-70'
                          }`}
                        >
                          <span className={`text-xl shrink-0 ${unlocked ? '' : 'grayscale opacity-50'}`}>
                            {ach.icon}
                          </span>
                          <div className="min-w-0 flex-1 space-y-1">
                            <div className="flex items-center justify-between gap-2">
                              <div className="text-xs font-condensed font-bold text-white truncate">
                                {ach.title}
                              </div>
                              <span
                                className={`text-[10px] font-condensed font-bold tabular-nums shrink-0 ${
                                  unlocked ? 'text-[#24cc8f]' : 'text-[#ffbe5d]'
                                }`}
                              >
                                {ach.formatProgress(achCtx)}
                              </span>
                            </div>
                            <div className="text-[10px] text-[#a8a1b5] truncate">
                              {ach.description}
                            </div>
                            <div className="w-full h-1 rounded-full bg-[#23202a] overflow-hidden">
                              <div
                                className={`h-full ${unlocked ? 'bg-[#24cc8f]' : 'bg-[#6133b4]'}`}
                                style={{ width: `${pct}%` }}
                              />
                            </div>
                          </div>
                        </div>
                      );
                    });
                  })()}
                </div>
              </div>
            </div>
          )}
        </div>
      </div>
    </div>
  );
}
