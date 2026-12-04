'use client';

import React, { useState } from 'react';
import { Coins, Sparkles, X } from 'lucide-react';
import {
  Attributes,
  COSMETIC_CHEST_PRICE,
  EquipmentItem,
  EquipmentSlot,
  EquippedGear,
  getEquipmentById,
  getEquipmentShopIconPath,
  getItemAffinityTier,
  getItemEffectiveStats,
  getItemRarity,
  PlayableHeroClass,
  RARITY_META,
} from '@/lib/game/items';
import {
  canSalvageItem,
  getItemSalvageFragments,
  getTotalSalvageFragmentsBonusPct,
} from '@/lib/game/forge';

export interface ArmoireRewardsResult {
  kind?: 'armoire' | 'cosmetic_chest';
  count: number;
  items: EquipmentItem[];
  eggs: number;
  potions: number;
}

interface ArmoireRewardsModalProps {
  data: ArmoireRewardsResult | null;
  gold: number;
  heroClass: PlayableHeroClass;
  equipped: EquippedGear;
  costume: EquippedGear;
  enhancements?: Record<string, number>;
  fragmentsPct?: number;
  isBusy?: boolean;
  onToggleEquip: (item: EquipmentItem) => void;
  onToggleCostumeEquip: (item: EquipmentItem) => void;
  onSalvageItem?: (itemId: string) => void;
  onBuyMore: (count: number) => void;
  onBuyMoreCosmetic?: (count: number) => void;
  onClose: () => void;
}

const SLOT_LABEL: Record<EquipmentSlot, string> = {
  weapon: 'Arma',
  shield: 'Escudo / Tomo',
  armor: 'Armadura',
  head: 'Capacete',
  headAccessory: 'Acess. Cabeça',
  eyewear: 'Óculos',
  body: 'Acess. Corpo',
  back: 'Capa / Costas',
};

function getStatSum(stats: Attributes): number {
  return stats.str + stats.int + stats.con + stats.per;
}

function formatStats(stats: Attributes): string {
  const parts: string[] = [];
  if (stats.str) parts.push(`STR +${stats.str}`);
  if (stats.int) parts.push(`INT +${stats.int}`);
  if (stats.con) parts.push(`CON +${stats.con}`);
  if (stats.per) parts.push(`PER +${stats.per}`);
  return parts.join(' · ') || 'Visual';
}

export function ArmoireRewardsModal({
  data,
  gold,
  heroClass,
  equipped,
  costume,
  enhancements = {},
  fragmentsPct = 0,
  isBusy = false,
  onToggleEquip,
  onToggleCostumeEquip,
  onSalvageItem,
  onBuyMore,
  onBuyMoreCosmetic,
  onClose,
}: ArmoireRewardsModalProps) {
  const [salvagedIds, setSalvagedIds] = useState<Record<string, boolean>>({});
  const [prevData, setPrevData] = useState(data);
  if (data !== prevData) {
    setPrevData(data);
    setSalvagedIds({});
  }
  if (!data) return null;

  const isCosmeticChest = data.kind === 'cosmetic_chest';
  const unitPrice = isCosmeticChest ? COSMETIC_CHEST_PRICE : 40;
  const handleMore = isCosmeticChest && onBuyMoreCosmetic ? onBuyMoreCosmetic : onBuyMore;
  const totalFragPct = getTotalSalvageFragmentsBonusPct(heroClass, fragmentsPct);
  const fragMult = 1 + totalFragPct / 100;

  const getEquippedDelta = (item: EquipmentItem): number => {
    const itemEff = getItemEffectiveStats(item, heroClass, enhancements[item.id] ?? 0);
    if (item.slot === 'weapon' && item.twoHanded) {
      const curWeapon = getEquipmentById(equipped.weapon);
      const curShield = getEquipmentById(equipped.shield);
      const curWeaponSum = curWeapon
        ? getStatSum(getItemEffectiveStats(curWeapon, heroClass, enhancements[curWeapon.id] ?? 0))
        : 0;
      const curShieldSum = curShield
        ? getStatSum(getItemEffectiveStats(curShield, heroClass, enhancements[curShield.id] ?? 0))
        : 0;
      return getStatSum(itemEff) - (curWeaponSum + curShieldSum);
    }
    const cur = getEquipmentById(equipped[item.slot]);
    const curEff = cur ? getItemEffectiveStats(cur, heroClass, enhancements[cur.id] ?? 0) : undefined;
    let delta = getStatSum(itemEff) - (curEff ? getStatSum(curEff) : 0);
    if (item.slot === 'shield') {
      const curWeapon = getEquipmentById(equipped.weapon);
      if (curWeapon?.twoHanded) {
        const curWeaponSum = getStatSum(
          getItemEffectiveStats(curWeapon, heroClass, enhancements[curWeapon.id] ?? 0)
        );
        delta -= curWeaponSum;
      }
    }
    return delta;
  };

  const summaryParts: string[] = [];
  if (data.items.length > 0) {
    summaryParts.push(
      `${data.items.length} ${data.items.length === 1 ? 'equipamento' : 'equipamentos'}`
    );
  }
  if (data.eggs > 0) summaryParts.push(`${data.eggs} ${data.eggs === 1 ? 'Ovo' : 'Ovos'}`);
  if (data.potions > 0) {
    summaryParts.push(`${data.potions} ${data.potions === 1 ? 'Poção' : 'Poções'}`);
  }

  return (
    <div
      className="fixed inset-0 z-50 bg-black/80 backdrop-blur-sm flex items-center justify-center p-4"
      onClick={onClose}
    >
      <div
        className="bg-[#23202a] border border-[#925cf3] rounded-md w-full max-w-4xl max-h-[88vh] flex flex-col overflow-hidden shadow-2xl"
        onClick={(e) => e.stopPropagation()}
      >
        {/* Cabeçalho */}
        <div className="bg-[#36205d] px-4 py-3 flex items-center justify-between border-b border-[#4f2a93]">
          <div className="flex items-center gap-2.5 min-w-0">
            <img
              src="/sprites/shop_armoire.png"
              alt="Armoire Encantado"
              className="w-7 h-7 object-contain [image-rendering:pixelated] shrink-0"
            />
            <div className="min-w-0">
              <h2 className="font-condensed font-bold text-base uppercase tracking-wide text-white truncate">
                {isCosmeticChest
                  ? data.count === 1
                    ? 'Baú Cosmético — Visual Recebido'
                    : `Pacote ${data.count}x Baús Cosméticos — Visuais`
                  : data.count === 1
                    ? 'Armoire Encantado — Recompensa'
                    : `Pacote ${data.count}x Armoires — Recompensas`}
              </h2>
              {summaryParts.length > 0 && (
                <p className="text-[11px] text-[#d6c7ff] truncate">
                  Recebido: {summaryParts.join(' · ')}
                </p>
              )}
            </div>
          </div>
          <button
            type="button"
            onClick={onClose}
            className="p-1 rounded hover:bg-black/20 text-white/80 hover:text-white cursor-pointer"
            aria-label="Fechar"
          >
            <X className="w-4 h-4" />
          </button>
        </div>

        {/* Conteúdo */}
        <div className="p-4 overflow-y-auto space-y-4">
          {(data.eggs > 0 || data.potions > 0) && (
            <div className="bg-[#1a181d] border border-[#ffbe5d]/50 rounded-md px-3.5 py-2.5 flex flex-wrap items-center justify-between gap-2 text-xs">
              <span className="font-condensed font-bold text-[#ffbe5d] flex items-center gap-1.5">
                <Sparkles className="w-4 h-4" />
                Pacote de Estábulo recebido:
              </span>
              <div className="flex items-center gap-3 font-condensed font-bold text-white">
                {data.eggs > 0 && <span className="text-[#ffbe5d]">🥚 +{data.eggs} Ovos</span>}
                {data.potions > 0 && (
                  <span className="text-[#50b5e9]">🧪 +{data.potions} Poções de Chocar</span>
                )}
              </div>
            </div>
          )}

          {data.items.length === 0 ? (
            <div className="bg-[#1a181d] border border-[#3a3447] rounded-md py-8 px-4 text-center space-y-1.5">
              <p className="text-sm font-condensed font-bold text-white">
                Nenhum equipamento novo desta vez!
              </p>
              <p className="text-xs text-[#a8a1b5]">
                Todos os giros caíram em Ovos &amp; Poções do Estábulo (ou você já completou os itens
                disponíveis no Armoire).
              </p>
            </div>
          ) : (
            <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-3 gap-3">
              {data.items.map((item) => {
                const isEquipped = equipped[item.slot] === item.id;
                const isCostume = costume[item.slot] === item.id;
                const rarity = getItemRarity(item);
                const rarityMeta = RARITY_META[rarity];
                const affTier = getItemAffinityTier(item, heroClass);
                const enhLv = enhancements[item.id] ?? 0;
                const effStats = getItemEffectiveStats(item, heroClass, enhLv);
                const delta = getEquippedDelta(item);
                const isSalvaged = Boolean(salvagedIds[item.id]);
                const salvageable =
                  Boolean(onSalvageItem) &&
                  !isSalvaged &&
                  canSalvageItem(item, equipped, costume);
                const fragYield = salvageable
                  ? Math.round(getItemSalvageFragments(item, enhLv) * fragMult)
                  : 0;

                return (
                  <div
                    key={item.id}
                    style={
                      rarityMeta.glowShadow !== 'none'
                        ? { boxShadow: rarityMeta.glowShadow }
                        : undefined
                    }
                    className={`bg-[#1a181d] border rounded-md flex flex-col justify-between overflow-hidden ${rarityMeta.cardBorderClass}`}
                  >
                    <div className="p-3 space-y-2">
                      <div className="flex items-center justify-between gap-1 text-[10px] font-condensed font-bold">
                        <span className="px-1.5 py-0.5 rounded bg-[#271b3d] text-[#d6c7ff]">
                          {SLOT_LABEL[item.slot]}
                        </span>
                        <div className="flex items-center gap-1">
                          {affTier === 'primary' && (
                            <span className="px-1.5 py-0.5 rounded bg-[#24cc8f]/20 text-[#24cc8f] border border-[#24cc8f]/40">
                              +50% Prim.
                            </span>
                          )}
                          {affTier === 'secondary' && (
                            <span className="px-1.5 py-0.5 rounded bg-cyan-500/20 text-cyan-300 border border-cyan-400/40">
                              +30% Sec.
                            </span>
                          )}
                          <span className={`px-1.5 py-0.5 rounded border ${rarityMeta.badgeClass}`}>
                            {rarityMeta.label}
                          </span>
                        </div>
                      </div>

                      <div className="flex items-center gap-3">
                        <div className="w-14 h-14 rounded bg-[#23202a] border border-[#3a3447] flex items-center justify-center shrink-0">
                          <img
                            src={getEquipmentShopIconPath(item.id)}
                            alt={item.name}
                            className="w-11 h-11 object-contain [image-rendering:pixelated]"
                          />
                        </div>
                        <div className="min-w-0 flex-1 space-y-0.5">
                          <p className="text-xs font-condensed font-bold text-white leading-snug line-clamp-2">
                            {item.name}
                          </p>
                          <p className="text-[11px] font-condensed font-bold text-[#24cc8f]">
                            {formatStats(effStats)}
                          </p>
                          {delta > 0 && !isEquipped && !isSalvaged && (
                            <span className="inline-block text-[10px] font-condensed font-bold text-[#24cc8f]">
                              ↑ Upgrade (+{delta} pts)
                            </span>
                          )}
                          {isSalvaged && (
                            <span className="inline-block text-[10px] font-condensed font-bold text-cyan-300">
                              ✓ Desmontado na Forja
                            </span>
                          )}
                        </div>
                      </div>
                    </div>

                    <div
                      className={`grid ${salvageable ? 'grid-cols-3' : 'grid-cols-2'} border-t border-[#3a3447] text-[11px] font-condensed font-bold`}
                    >
                      <button
                        type="button"
                        disabled={isSalvaged}
                        onClick={() => onToggleEquip(item)}
                        className={`py-2 transition cursor-pointer disabled:opacity-40 disabled:cursor-not-allowed ${
                          isEquipped
                            ? 'bg-[#6133b4] text-white'
                            : 'bg-[#23202a] hover:bg-[#36205d] text-[#d6c7ff] hover:text-white'
                        }`}
                      >
                        {isEquipped ? '✓ Equipado' : 'Equipar'}
                      </button>
                      <button
                        type="button"
                        disabled={isSalvaged}
                        onClick={() => onToggleCostumeEquip(item)}
                        className={`py-2 border-l border-[#3a3447] transition cursor-pointer disabled:opacity-40 disabled:cursor-not-allowed ${
                          isCostume
                            ? 'bg-[#24cc8f]/25 text-[#24cc8f]'
                            : 'bg-[#23202a] hover:bg-[#2c2836] text-[#a8a1b5] hover:text-white'
                        }`}
                      >
                        {isCostume ? '✓ Visual' : 'Visual'}
                      </button>
                      {salvageable && (
                        <button
                          type="button"
                          disabled={isBusy}
                          onClick={() => {
                            setSalvagedIds((prev) => ({ ...prev, [item.id]: true }));
                            onSalvageItem?.(item.id);
                          }}
                          className="py-2 border-l border-[#3a3447] bg-[#191129] hover:bg-cyan-900/50 text-cyan-300 transition cursor-pointer disabled:opacity-40"
                          title={`Desmontar imediatamente por +${fragYield} Fragmentos`}
                        >
                          +{fragYield} 💎
                        </button>
                      )}
                    </div>
                  </div>
                );
              })}
            </div>
          )}
        </div>

        {/* Rodapé */}
        <div className="bg-[#2c2836] border-t border-[#3a3447] px-4 py-3 flex flex-wrap items-center justify-between gap-2">
          <div className="flex items-center gap-1.5 text-xs font-condensed font-bold text-[#ffbe5d]">
            <Coins className="w-4 h-4" />
            Seu Ouro: {gold} GP
          </div>
          <div className="flex flex-wrap items-center gap-2">
            <button
              type="button"
              disabled={isBusy || gold < unitPrice}
              onClick={() => handleMore(1)}
              className="px-3 py-1.5 rounded bg-[#ffbe5d]/20 hover:bg-[#ffbe5d]/30 disabled:bg-[#1a181d] disabled:text-[#6e677d] border border-[#ffbe5d]/40 disabled:border-[#3a3447] text-[#ffbe5d] text-xs font-condensed font-bold transition cursor-pointer disabled:cursor-not-allowed"
            >
              Abrir mais 1x ({unitPrice} GP)
            </button>
            <button
              type="button"
              disabled={isBusy || gold < unitPrice * 10}
              onClick={() => handleMore(10)}
              className="px-3 py-1.5 rounded bg-[#ffbe5d]/20 hover:bg-[#ffbe5d]/30 disabled:bg-[#1a181d] disabled:text-[#6e677d] border border-[#ffbe5d]/40 disabled:border-[#3a3447] text-[#ffbe5d] text-xs font-condensed font-bold transition cursor-pointer disabled:cursor-not-allowed"
            >
              Abrir mais 10x ({unitPrice * 10} GP)
            </button>
            <button
              type="button"
              onClick={onClose}
              className="px-4 py-1.5 rounded bg-[#6133b4] hover:bg-[#7241cc] text-white text-xs font-condensed font-bold uppercase tracking-wider transition cursor-pointer"
            >
              Fechar
            </button>
          </div>
        </div>
      </div>
    </div>
  );
}
