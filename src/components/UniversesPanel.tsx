'use client';

import React, { useEffect, useMemo, useState } from 'react';
import {
  CheckCircle2,
  Clock,
  Compass,
  Gift,
  Layers,
  Lock,
  Sparkles,
} from 'lucide-react';
import {
  CARD_CYCLE_MS,
  CollectedCardDrop,
  computeDeckBonuses,
  DEFAULT_UNIVERSES_STATE,
  formatCardBonusPills,
  getCardById,
  getUniverseById,
  MAX_DECK_SIZE,
  MAX_PROGRESS_MS,
  MAX_STORED_CARDS,
  syncUniverseProgress,
  TOTAL_COLLECTIBLE_CARDS,
  UNIVERSES_CATALOG,
  UniversesState,
} from '@/lib/game/universes';
import { CharacterAppearance, EquippedGear, RARITY_META } from '@/lib/game/items';
import { CharacterAvatar } from './CharacterAvatar';

interface UniversesPanelProps {
  universes: UniversesState;
  appearance: CharacterAppearance;
  equipped: EquippedGear;
  costume?: EquippedGear;
  useCostume?: boolean;
  petId?: string;
  nowTs?: number | null;
  onSelectUniverse: (universeId: string) => void;
  onCollectCards: (universeId: string) => Promise<CollectedCardDrop[]> | CollectedCardDrop[];
  onToggleDeckCard: (cardId: string) => void;
}

function formatDurationHms(ms: number): string {
  const totalSec = Math.max(0, Math.floor(ms / 1000));
  const h = Math.floor(totalSec / 3600);
  const m = Math.floor((totalSec % 3600) / 60);
  const s = totalSec % 60;
  return [h, m, s].map((v) => String(v).padStart(2, '0')).join(':');
}

export function UniversesPanel({
  universes = DEFAULT_UNIVERSES_STATE,
  appearance,
  equipped,
  costume,
  useCostume,
  petId,
  nowTs,
  onSelectUniverse,
  onCollectCards,
  onToggleDeckCard,
}: UniversesPanelProps) {
  const [localNowMs, setLocalNowMs] = useState<number | null>(null);
  const [selectedUniverseId, setSelectedUniverseId] = useState<string | null>(null);
  const [albumFilter, setAlbumFilter] = useState<'all' | 'owned' | 'missing'>('all');
  const [bonusFilter, setBonusFilter] = useState<
    | 'all'
    | 'bossDamagePct'
    | 'skillDamagePct'
    | 'critChancePct'
    | 'goldPct'
    | 'dropChancePct'
    | 'fragmentsPct'
    | 'assistPct'
    | 'staminaMitigationPct'
  >('all');
  const [lastDrops, setLastDrops] = useState<CollectedCardDrop[]>([]);

  const viewingUniverseId =
    selectedUniverseId ?? universes.activeUniverseId ?? UNIVERSES_CATALOG[0].id;
  const setViewingUniverseId = (id: string) => setSelectedUniverseId(id);

  const nowMs = nowTs !== undefined ? nowTs : localNowMs;

  useEffect(() => {
    if (nowTs !== undefined) return;
    const initId = setTimeout(() => setLocalNowMs(Date.now()), 0);
    const id = setInterval(() => setLocalNowMs(Date.now()), 1000);
    return () => {
      clearTimeout(initId);
      clearInterval(id);
    };
  }, [nowTs]);

  const synced = useMemo(
    () => (nowMs !== null ? syncUniverseProgress(universes, nowMs) : universes),
    [universes, nowMs]
  );

  const activeUni = getUniverseById(synced.activeUniverseId);
  const viewingUni = getUniverseById(viewingUniverseId) ?? UNIVERSES_CATALOG[0];

  const activeProgressMs = synced.activeUniverseId
    ? Math.min(MAX_PROGRESS_MS, synced.progressByUniverse[synced.activeUniverseId] ?? 0)
    : 0;
  const activeReadyCount = Math.min(
    MAX_STORED_CARDS,
    Math.floor(activeProgressMs / CARD_CYCLE_MS)
  );
  const isCapped = activeProgressMs >= MAX_PROGRESS_MS;
  const currentCycleMs = isCapped ? CARD_CYCLE_MS : activeProgressMs % CARD_CYCLE_MS;
  const msToNextCard = isCapped ? 0 : Math.max(0, CARD_CYCLE_MS - currentCycleMs);
  const cyclePct = Math.min(100, Math.round((currentCycleMs / CARD_CYCLE_MS) * 100));

  const deckBonuses = useMemo(
    () => computeDeckBonuses(synced.equippedDeck),
    [synced.equippedDeck]
  );

  const totalDiscovered = useMemo(
    () => Object.values(synced.ownedCards).filter((c) => c > 0).length,
    [synced.ownedCards]
  );

  const handleCollect = async (uid: string) => {
    const drops = await onCollectCards(uid);
    if (drops.length > 0) {
      setLastDrops(drops);
    }
  };

  const filteredCards = useMemo(() => {
    return viewingUni.cards.filter((c) => {
      const count = synced.ownedCards[c.id] ?? 0;
      if (albumFilter === 'owned' && count <= 0) return false;
      if (albumFilter === 'missing' && count > 0) return false;
      if (bonusFilter !== 'all' && !(c.bonuses[bonusFilter] && c.bonuses[bonusFilter]! > 0)) {
        return false;
      }
      return true;
    });
  }, [viewingUni.cards, synced.ownedCards, albumFilter, bonusFilter]);

  return (
    <div className="space-y-5">
      {/* 1. Painel da Expedição Ativa */}
      <div className="relative rounded-lg overflow-hidden border-2 border-[#6133b4] bg-[#191129] shadow-2xl">
        {activeUni && (
          <img
            src={activeUni.bgPath}
            alt={activeUni.name}
            className="absolute inset-0 w-full h-full object-cover opacity-45"
          />
        )}
        <div className="absolute inset-0 bg-gradient-to-r from-[#140e21]/95 via-[#191129]/80 to-[#140e21]/90" />

        <div className="relative z-10 p-4 sm:p-5 flex flex-col lg:flex-row items-start lg:items-center justify-between gap-4">
          <div className="flex flex-col sm:flex-row sm:items-center gap-4 min-w-0 max-w-full">
            <div className="shrink-0 max-w-full rounded-lg bg-[#1a181d]/80 border border-[#925cf3]/60 p-1.5 shadow-lg">
              <CharacterAvatar
                appearance={appearance}
                equipped={equipped}
                costume={costume}
                useCostume={useCostume}
                petId={petId}
                size="lg"
                variant="diorama"
              />
            </div>
            <div>
              <div className="text-[11px] font-condensed font-bold uppercase tracking-wider text-[#ffbe5d] flex items-center gap-1.5">
                <Compass className="w-3.5 h-3.5" />
                {activeUni ? `Expedição Ativa · ${activeUni.anime}` : 'Nenhuma Expedição Ativa'}
              </div>
              <h2 className="text-lg sm:text-xl font-condensed font-extrabold text-white">
                {activeUni ? activeUni.name : 'Escolha um Universo abaixo para explorar!'}
              </h2>
              <p className="text-xs text-[#d6c7ff]/90 mt-0.5 max-w-xl">
                Seu herói gera <strong>1 carta a cada 8h</strong> (acumula até{' '}
                <strong>3 cartas / 24h</strong>). Estudos e treinos aceleram o relógio
                automaticamente!
              </p>
              <div className="flex flex-wrap items-center gap-2 mt-2 text-[11px] font-condensed font-bold">
                <span className="px-2 py-0.5 rounded bg-[#271b3d]/90 border border-[#6133b4] text-[#d6c7ff]">
                  📚 Álbum: {totalDiscovered}/{TOTAL_COLLECTIBLE_CARDS} únicas
                </span>
                <span className="px-2 py-0.5 rounded bg-[#271b3d]/90 border border-[#6133b4] text-[#ffbe5d]">
                  🃏 {synced.totalCardsCollected ?? 0} coletadas no total
                </span>
              </div>
            </div>
          </div>

          {activeUni && (
            <div className="w-full lg:w-80 bg-[#1a181d]/90 border border-[#432874] rounded-lg p-3.5 space-y-2.5 shrink-0">
              <div className="flex items-center justify-between text-xs font-condensed font-bold">
                <span className="text-[#d6c7ff] flex items-center gap-1.5">
                  <Clock className="w-3.5 h-3.5 text-[#50b5e9]" />
                  {isCapped ? 'Barra Cheia (Trava 24h)' : 'Próxima Carta em'}
                </span>
                <span className={`tabular-nums ${isCapped ? 'text-[#ffbe5d]' : 'text-[#24cc8f]'}`}>
                  {isCapped ? 'COLETAR!' : formatDurationHms(msToNextCard)}
                </span>
              </div>

              {/* Barra do ciclo de 8h */}
              <div className="h-2.5 bg-[#271b3d] rounded-full overflow-hidden border border-[#432874]">
                <div
                  className={`h-full transition-all duration-500 ${
                    isCapped
                      ? 'bg-gradient-to-r from-[#ffbe5d] to-[#f59e0b]'
                      : 'bg-gradient-to-r from-[#50b5e9] to-[#24cc8f]'
                  }`}
                  style={{ width: `${cyclePct}%` }}
                />
              </div>

              {/* 3 slots de cartas acumuladas */}
              <div className="flex items-center justify-between gap-2">
                <div className="flex items-center gap-1.5">
                  {[1, 2, 3].map((slot) => (
                    <span
                      key={slot}
                      className={`px-2 py-0.5 rounded text-[10px] font-condensed font-extrabold border ${
                        activeReadyCount >= slot
                          ? 'bg-[#ffbe5d]/20 text-[#ffbe5d] border-[#ffbe5d]'
                          : 'bg-[#23202a] text-[#6e677d] border-[#342e40]'
                      }`}
                    >
                      Carta {slot}
                    </span>
                  ))}
                </div>
                <button
                  type="button"
                  disabled={activeReadyCount < 1}
                  onClick={() => handleCollect(activeUni.id)}
                  className={`px-3 py-1.5 rounded text-xs font-condensed font-extrabold flex items-center gap-1.5 transition cursor-pointer ${
                    activeReadyCount >= 1
                      ? 'bg-gradient-to-r from-[#ffbe5d] to-[#f59e0b] hover:brightness-110 text-[#1a181d] shadow-md'
                      : 'bg-[#2c2836] text-[#6e677d] border border-[#3a3447] cursor-not-allowed'
                  }`}
                >
                  <Gift className="w-3.5 h-3.5" />
                  Coletar ({activeReadyCount})
                </button>
              </div>
            </div>
          )}
        </div>
      </div>

      {/* Revelação das Cartas Recém-Coletadas */}
      {lastDrops.length > 0 && (
        <div className="bg-[#23202a] border-2 border-[#ffbe5d]/70 rounded-lg p-4 shadow-xl space-y-3">
          <div className="flex items-center justify-between">
            <h3 className="font-condensed font-extrabold text-sm uppercase tracking-wider text-[#ffbe5d] flex items-center gap-2">
              <Sparkles className="w-4 h-4" />
              Cartas Coletadas da Expedição!
            </h3>
            <button
              type="button"
              onClick={() => setLastDrops([])}
              className="text-xs font-condensed text-[#a8a1b5] hover:text-white cursor-pointer"
            >
              Fechar ✕
            </button>
          </div>
          <div className="grid grid-cols-1 sm:grid-cols-3 gap-3">
            {lastDrops.map((d, idx) => {
              const meta = RARITY_META[d.card.rarity];
              return (
                <div
                  key={`${d.card.id}-${idx}`}
                  style={meta.glowShadow !== 'none' ? { boxShadow: meta.glowShadow } : undefined}
                  className={`bg-[#1a181d] border-2 rounded-lg p-3 flex items-center gap-3 ${meta.cardBorderClass}`}
                >
                  <img
                    src={d.card.imagePath}
                    alt={d.card.name}
                    className="w-14 h-20 rounded object-cover object-top border border-[#432874] shrink-0"
                  />
                  <div className="min-w-0">
                    <div className="flex flex-wrap items-center gap-1">
                      <span className={`text-[9px] font-condensed font-bold px-1.5 py-0.2 rounded border ${meta.badgeClass}`}>
                        {meta.label}
                      </span>
                      {d.isNew ? (
                        <span className="text-[9px] font-condensed font-extrabold px-1.5 py-0.2 rounded bg-[#24cc8f]/20 text-[#24cc8f] border border-[#24cc8f]/50">
                          NOVO!
                        </span>
                      ) : (
                        <span className="text-[9px] font-condensed font-bold px-1.5 py-0.2 rounded bg-[#36205d] text-[#d6c7ff]">
                          x{d.newCount}
                        </span>
                      )}
                    </div>
                    <div className="text-xs font-condensed font-extrabold text-white truncate mt-1">
                      {d.card.name}
                    </div>
                    <div className="text-[10px] font-condensed text-[#24cc8f] mt-0.5">
                      {formatCardBonusPills(d.card.bonuses).join(' · ')}
                    </div>
                  </div>
                </div>
              );
            })}
          </div>
        </div>
      )}

      {/* 2. Deck Ativo (3 Slots) & Bônus Somados */}
      <div className="bg-[#23202a] border border-[#3a3447] rounded-lg p-4 shadow-lg space-y-3">
        <div className="flex flex-wrap items-center justify-between gap-2">
          <div className="flex flex-wrap items-center gap-2">
            <h3 className="font-condensed font-bold text-sm uppercase tracking-wider text-white flex items-center gap-2">
              <Layers className="w-4 h-4 text-[#925cf3]" />
              Deck Ativo ({synced.equippedDeck.length}/{MAX_DECK_SIZE} Cartas)
            </h3>
            {deckBonuses.synergy && (
              <span className="px-2 py-0.5 rounded bg-amber-500/20 border border-amber-400/60 text-amber-200 text-[11px] font-condensed font-extrabold">
                ✨ Sinergia {deckBonuses.synergy.count}/3 ({deckBonuses.synergy.universeName}): +{deckBonuses.synergy.bonus}{' '}
                {deckBonuses.synergy.attr.toUpperCase()}
              </span>
            )}
          </div>
          <div className="flex flex-wrap items-center gap-1.5 text-[11px] font-condensed font-bold">
            {deckBonuses.attrs.str > 0 && (
              <span className="px-2 py-0.5 rounded bg-[#191129] text-rose-300 border border-[#432874]">
                STR +{deckBonuses.attrs.str}
              </span>
            )}
            {deckBonuses.attrs.int > 0 && (
              <span className="px-2 py-0.5 rounded bg-[#191129] text-sky-300 border border-[#432874]">
                INT +{deckBonuses.attrs.int}
              </span>
            )}
            {deckBonuses.attrs.con > 0 && (
              <span className="px-2 py-0.5 rounded bg-[#191129] text-emerald-300 border border-[#432874]">
                CON +{deckBonuses.attrs.con}
              </span>
            )}
            {deckBonuses.attrs.per > 0 && (
              <span className="px-2 py-0.5 rounded bg-[#191129] text-amber-300 border border-[#432874]">
                PER +{deckBonuses.attrs.per}
              </span>
            )}
            {deckBonuses.bossDamagePct > 0 && (
              <span className="px-2 py-0.5 rounded bg-[#191129] text-[#ffbe5d] border border-[#432874]">
                +{deckBonuses.bossDamagePct}% Dano Boss
              </span>
            )}
            {deckBonuses.goldPct > 0 && (
              <span className="px-2 py-0.5 rounded bg-[#191129] text-[#ffbe5d] border border-[#432874]">
                +{deckBonuses.goldPct}% Ouro
              </span>
            )}
            {deckBonuses.skillDamagePct > 0 && (
              <span className="px-2 py-0.5 rounded bg-[#191129] text-[#50b5e9] border border-[#432874]">
                +{deckBonuses.skillDamagePct}% Skills
              </span>
            )}
            {deckBonuses.critChancePct > 0 && (
              <span className="px-2 py-0.5 rounded bg-[#191129] text-rose-300 border border-[#432874]">
                +{deckBonuses.critChancePct}% Crítico
              </span>
            )}
            {deckBonuses.dropChancePct > 0 && (
              <span className="px-2 py-0.5 rounded bg-[#191129] text-[#24cc8f] border border-[#432874]">
                +{deckBonuses.dropChancePct}% Drops
              </span>
            )}
            {deckBonuses.assistPct > 0 && (
              <span className="px-2 py-0.5 rounded bg-[#191129] text-[#24cc8f] border border-[#432874]">
                +{deckBonuses.assistPct}% Assist.
              </span>
            )}
            {deckBonuses.fragmentsPct > 0 && (
              <span className="px-2 py-0.5 rounded bg-[#191129] text-cyan-300 border border-[#432874]">
                +{deckBonuses.fragmentsPct}% Frag.
              </span>
            )}
            {deckBonuses.staminaMitigationPct > 0 && (
              <span className="px-2 py-0.5 rounded bg-[#191129] text-emerald-300 border border-[#432874]">
                -{deckBonuses.staminaMitigationPct}% Dano STA
              </span>
            )}
            {synced.equippedDeck.length === 0 && (
              <span className="text-[#8a8299]">Nenhuma carta equipada</span>
            )}
          </div>
        </div>

        <div className="grid grid-cols-1 sm:grid-cols-3 gap-3">
          {[0, 1, 2].map((slotIdx) => {
            const cardId = synced.equippedDeck[slotIdx];
            const card = getCardById(cardId);
            if (!card) {
              return (
                <div
                  key={slotIdx}
                  className="h-24 rounded-md border border-dashed border-[#3a3447] bg-[#1a181d]/60 flex items-center justify-center text-xs font-condensed text-[#6e677d]"
                >
                  Slot {slotIdx + 1} · Vazio
                </div>
              );
            }
            const meta = RARITY_META[card.rarity];
            return (
              <div
                key={card.id}
                style={meta.glowShadow !== 'none' ? { boxShadow: meta.glowShadow } : undefined}
                className={`rounded-md border p-2.5 bg-[#1a181d] flex items-center gap-3 ${meta.cardBorderClass}`}
              >
                <img
                  src={card.imagePath}
                  alt={card.name}
                  className="w-12 h-16 rounded object-cover object-top border border-[#432874] shrink-0"
                />
                <div className="flex-1 min-w-0">
                  <div className="text-xs font-condensed font-extrabold text-white truncate">
                    {card.name}
                  </div>
                  <div className="text-[10px] font-condensed text-[#24cc8f] truncate">
                    {formatCardBonusPills(card.bonuses).join(' · ')}
                  </div>
                  <button
                    type="button"
                    onClick={() => onToggleDeckCard(card.id)}
                    className="mt-1.5 text-[10px] font-condensed font-bold text-[#ff8b8e] hover:underline cursor-pointer"
                  >
                    Remover do Deck
                  </button>
                </div>
              </div>
            );
          })}
        </div>
      </div>

      {/* 3. Seletor dos Universos */}
      <div className="space-y-2.5">
        <h3 className="font-condensed font-bold text-sm uppercase tracking-wider text-[#d6c7ff]">
          {(() => {
            const activeCount = UNIVERSES_CATALOG.filter((u) => !u.comingSoon).length;
            const soonCount = UNIVERSES_CATALOG.length - activeCount;
            return `Universos Disponíveis (${activeCount} Ativos${soonCount > 0 ? ` + ${soonCount} Em Breve` : ''})`;
          })()}
        </h3>
        <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-3">
          {UNIVERSES_CATALOG.map((u) => {
            const isActive = synced.activeUniverseId === u.id;
            const isViewing = viewingUniverseId === u.id;
            const uMs = Math.min(MAX_PROGRESS_MS, synced.progressByUniverse[u.id] ?? 0);
            const uReady = Math.min(MAX_STORED_CARDS, Math.floor(uMs / CARD_CYCLE_MS));
            const uDiscovered = u.cards.filter((c) => (synced.ownedCards[c.id] ?? 0) > 0).length;

            if (u.comingSoon) {
              return (
                <div
                  key={u.id}
                  aria-disabled="true"
                  className="relative h-32 rounded-lg overflow-hidden border border-[#342e40] bg-[#09080c] cursor-not-allowed select-none"
                  title="Em breve — Novo universo passará a existir"
                >
                  <div className="absolute inset-0 flex items-center justify-center pointer-events-none">
                    <span className="font-condensed font-extrabold text-6xl text-white/15 leading-none select-none">
                      ?
                    </span>
                  </div>
                  <div className="relative z-10 h-full p-3 flex flex-col justify-between">
                    <span className="self-start inline-flex items-center gap-1 px-2 py-0.5 rounded bg-black/80 border border-[#524b63] text-[10px] font-condensed font-extrabold uppercase text-[#cfc8dc]">
                      <Lock className="w-3 h-3" />
                      Em Breve · Coming Soon
                    </span>
                    <div>
                      <div className="text-[10px] font-condensed font-bold text-[#9c94ad]">
                        {u.anime}
                      </div>
                      <div className="text-xs sm:text-sm font-condensed font-extrabold text-white/85">
                        {u.name}
                      </div>
                    </div>
                  </div>
                </div>
              );
            }

            return (
              <div
                key={u.id}
                onClick={() => setViewingUniverseId(u.id)}
                role="button"
                tabIndex={0}
                onKeyDown={(e) => {
                  if (e.key === 'Enter' || e.key === ' ') setViewingUniverseId(u.id);
                }}
                className={`relative h-32 rounded-lg overflow-hidden border-2 text-left transition cursor-pointer ${
                  isActive
                    ? 'border-[#ffbe5d] shadow-lg'
                    : isViewing
                      ? 'border-[#925cf3]'
                      : 'border-[#3a3447] hover:border-[#6133b4]'
                }`}
              >
                <img
                  src={u.bgPath}
                  alt={u.name}
                  className="absolute inset-0 w-full h-full object-cover opacity-55"
                />
                <div className="absolute inset-0 bg-gradient-to-t from-[#120d1d]/95 via-[#120d1d]/55 to-black/30" />
                <div className="relative z-10 h-full p-3 flex flex-col justify-between">
                  <div className="flex items-center justify-between gap-1">
                    <span className="text-[10px] font-condensed font-bold px-1.5 py-0.5 rounded bg-black/65 text-[#d6c7ff]">
                      {uDiscovered}/{u.cards.length} cartas
                    </span>
                    {uReady > 0 && (
                      <span className="text-[10px] font-condensed font-extrabold px-1.5 py-0.5 rounded bg-[#ffbe5d] text-[#1a181d]">
                        {uReady} pronta(s)!
                      </span>
                    )}
                  </div>
                  <div className="flex items-end justify-between gap-2">
                    <div className="min-w-0">
                      <div className="text-[10px] font-condensed text-[#ffbe5d] font-bold truncate">
                        {u.anime}
                      </div>
                      <div className="text-xs sm:text-sm font-condensed font-extrabold text-white truncate">
                        {u.name}
                      </div>
                    </div>
                    <div className="flex items-center gap-1.5 shrink-0">
                      {!isActive && uReady > 0 && (
                        <button
                          type="button"
                          onClick={(e) => {
                            e.stopPropagation();
                            void handleCollect(u.id);
                          }}
                          className="px-2 py-1 rounded text-[10px] font-condensed font-extrabold bg-[#ffbe5d] hover:brightness-110 text-[#1a181d] cursor-pointer transition"
                          title={`Coletar ${uReady} carta(s) pronta(s) sem trocar sua expedição ativa`}
                        >
                          Coletar ({uReady})
                        </button>
                      )}
                      <button
                        type="button"
                        onClick={(e) => {
                          e.stopPropagation();
                          setViewingUniverseId(u.id);
                          if (!isActive) onSelectUniverse(u.id);
                        }}
                        className={`px-2.5 py-1 rounded text-[10px] font-condensed font-extrabold shrink-0 cursor-pointer transition ${
                          isActive
                            ? 'bg-[#24cc8f] text-[#1a181d]'
                            : 'bg-[#6133b4] hover:bg-[#7440cf] text-white'
                        }`}
                      >
                        {isActive ? 'Explorando ✓' : 'Explorar'}
                      </button>
                    </div>
                  </div>
                </div>
              </div>
            );
          })}
        </div>
      </div>

      {/* 4. Álbum de Cartas do Universo Selecionado */}
      {!viewingUni.comingSoon && (
        <div className="bg-[#23202a] border border-[#3a3447] rounded-lg p-4 space-y-3">
          <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-2">
            <div>
              <h3 className="font-condensed font-extrabold text-sm sm:text-base text-white">
                Álbum: {viewingUni.fullName}
              </h3>
              <p className="text-[11px] text-[#a8a1b5]">
                Chances por carta: 48% Comum · 28% Incomum · 15% Rara · 7% Épica · 2% Lendária
              </p>
            </div>
            <div className="flex items-center gap-1.5">
              {(() => {
                const ownedInUni = viewingUni.cards.filter(
                  (c) => (synced.ownedCards[c.id] ?? 0) > 0
                ).length;
                const missingInUni = viewingUni.cards.length - ownedInUni;
                return (
                  [
                    { id: 'all', label: `Todas (${viewingUni.cards.length})` },
                    { id: 'owned', label: `Descobertas (${ownedInUni})` },
                    { id: 'missing', label: `Faltantes (${missingInUni})` },
                  ] as const
                ).map((f) => (
                  <button
                    key={f.id}
                    type="button"
                    onClick={() => setAlbumFilter(f.id)}
                    className={`px-2.5 py-1 rounded text-[11px] font-condensed font-bold cursor-pointer transition ${
                      albumFilter === f.id
                        ? 'bg-[#6133b4] text-white'
                        : 'bg-[#1a181d] text-[#a8a1b5] border border-[#342e40] hover:text-white'
                    }`}
                  >
                    {f.label}
                  </button>
                ));
              })()}
            </div>
          </div>

          {/* Filtro por Tipo de Bônus (QoL v3.2.0) */}
          <div className="flex flex-wrap items-center gap-1.5">
            {(
              [
                { id: 'all', label: 'Todos Bônus' },
                { id: 'bossDamagePct', label: '⚔️ Boss' },
                { id: 'skillDamagePct', label: '✨ Skills' },
                { id: 'critChancePct', label: '🎯 Crítico' },
                { id: 'goldPct', label: '🪙 Ouro' },
                { id: 'dropChancePct', label: '🥚 Drops' },
                { id: 'fragmentsPct', label: '💎 Frag.' },
                { id: 'assistPct', label: '🛡️ Assist.' },
                { id: 'staminaMitigationPct', label: '❤️ STA' },
              ] as const
            ).map((bf) => (
              <button
                key={bf.id}
                type="button"
                onClick={() => setBonusFilter(bf.id)}
                className={`px-2 py-0.5 rounded text-[10px] font-condensed font-bold cursor-pointer transition ${
                  bonusFilter === bf.id
                    ? 'bg-[#24cc8f] text-[#1a181d]'
                    : 'bg-[#1a181d] text-[#a8a1b5] border border-[#342e40] hover:text-white'
                }`}
              >
                {bf.label}
              </button>
            ))}
          </div>

          <div className="grid grid-cols-2 sm:grid-cols-3 md:grid-cols-4 lg:grid-cols-5 gap-3">
            {filteredCards.map((card) => {
              const count = synced.ownedCards[card.id] ?? 0;
              const owned = count > 0;
              const inDeck = synced.equippedDeck.includes(card.id);
              const meta = RARITY_META[card.rarity];

              return (
                <div
                  key={card.id}
                  style={owned && meta.glowShadow !== 'none' ? { boxShadow: meta.glowShadow } : undefined}
                  className={`rounded-lg border p-2.5 flex flex-col justify-between gap-2 transition ${
                    owned
                      ? `bg-[#1a181d] ${meta.cardBorderClass}`
                      : 'bg-[#16141b] border-[#2c2836] opacity-70'
                  }`}
                >
                  <div>
                    <div className="relative aspect-[3/4] w-full rounded overflow-hidden bg-[#120e1b] border border-[#342e40] mb-2">
                      <img
                        src={card.imagePath}
                        alt={owned ? card.name : 'Carta não descoberta'}
                        loading="lazy"
                        className={`w-full h-full object-cover object-top ${
                          owned ? '' : 'brightness-0 opacity-30'
                        }`}
                      />
                      <span
                        className={`absolute top-1.5 left-1.5 text-[9px] font-condensed font-bold px-1.5 py-0.2 rounded border ${meta.badgeClass}`}
                      >
                        {meta.label}
                      </span>
                      {owned && (
                        <span className="absolute top-1.5 right-1.5 text-[10px] font-condensed font-extrabold px-1.5 py-0.2 rounded bg-black/80 text-[#ffbe5d] border border-[#ffbe5d]/50">
                          x{count}
                        </span>
                      )}
                    </div>

                    <div className="text-xs font-condensed font-extrabold text-white truncate">
                      {owned ? card.name : '???'}
                    </div>
                    <div className="text-[10px] font-condensed text-[#a8a1b5] truncate">
                      {owned ? card.phaseLabel : 'Explore para descobrir'}
                    </div>
                    {owned && (
                      <div className="text-[10px] font-condensed font-bold text-[#24cc8f] mt-1">
                        {formatCardBonusPills(card.bonuses).join(' · ')}
                      </div>
                    )}
                  </div>

                  {owned && (
                    <button
                      type="button"
                      onClick={() => onToggleDeckCard(card.id)}
                      className={`w-full py-1.5 rounded text-[11px] font-condensed font-extrabold flex items-center justify-center gap-1 transition cursor-pointer ${
                        inDeck
                          ? 'bg-[#24cc8f]/20 text-[#24cc8f] border border-[#24cc8f]'
                          : 'bg-[#36205d] hover:bg-[#4f2a93] text-white'
                      }`}
                    >
                      {inDeck && <CheckCircle2 className="w-3 h-3" />}
                      {inDeck ? 'No Deck ✓' : 'Equipar no Deck'}
                    </button>
                  )}
                </div>
              );
            })}
          </div>
        </div>
      )}
    </div>
  );
}
