'use client';

import React, { useState } from 'react';
import {
  Coins,
  Copy,
  Eraser,
  Eye,
  Search,
  Shield,
  Sparkles,
  X,
  Zap,
} from 'lucide-react';
import {
  Attributes,
  BACKGROUND_OPTIONS,
  CharacterAppearance,
  EQUIPMENT_CATALOG,
  EquipmentItem,
  EquipmentSlot,
  EquippedGear,
  GearCategory,
  GearSeason,
  getAppearanceSpritePath,
  COSMETIC_CHEST_PRICE,
  getEquipmentById,
  getEquipmentShopIconPath,
  getItemAffinityTier,
  getItemEffectiveStats,
  getItemRarity,
  HAIR_BANGS_OPTIONS,
  HAIR_BASE_OPTIONS,
  HAIR_COLORS,
  HAIR_FLOWER_OPTIONS,
  hasClassAffinity,
  HeroClass,
  isDropOnlyRarity,
  ItemRarity,
  PlayableHeroClass,
  RARITY_META,
  SHIRT_OPTIONS,
  SKIN_OPTIONS,
  SkinGroup,
} from '@/lib/game/items';
import {
  ALL_PET_IDS,
  BOND_XP_DAILY_CAP,
  computePetStats,
  computeStableBonuses,
  formatPetName,
  getDisplayedPetId,
  getPetSpritePath,
  getPotionLabelPt,
  getSpeciesLabelPt,
  PET_BONUS_LABELS,
  PET_CATALOG,
  PET_PITY_EPIC_THRESHOLD,
  PET_PITY_LEGENDARY_HARD,
  PET_PITY_LEGENDARY_SOFT,
  PET_POTIONS_LIST,
  PET_RARITY_ORDER,
  PET_SPECIES_LIST,
  PetCategory,
  PetRarity,
  StableState,
} from '@/lib/game/pets';
import { CharacterAvatar } from './CharacterAvatar';
import { ForgePanel } from './ForgePanel';
import { InventorySubTab, ShopSubTab } from './HabiticaHeader';

interface EquipmentPanelProps {
  mode: 'inventory' | 'shop' | null;
  invTab: InventorySubTab;
  shopFilter: ShopSubTab;
  onChangeInvTab: (tab: InventorySubTab) => void;
  gold: number;
  hp: number;
  maxHp: number;
  heroClass: PlayableHeroClass;
  appearance: CharacterAppearance;
  equipped: EquippedGear;
  costume: EquippedGear;
  useCostume: boolean;
  inventory: string[];
  recentItemIds?: string[];
  purchasedShopIds?: string[];
  stable: StableState;
  totalAttributes: Attributes;
  fragments?: number;
  fragmentsPct?: number;
  enhancements?: Record<string, number>;
  onUpgradeItem?: (item: EquipmentItem) => void;
  onSalvageItems?: (itemIds: string[]) => void;
  onChangeAppearance: (next: CharacterAppearance) => void;
  onBuyItem: (item: EquipmentItem, afterBuy?: 'bag' | 'equip' | 'costume') => void;
  onBuyBatchItems: (items: EquipmentItem[], afterBuy?: 'bag' | 'equip' | 'costume') => void;
  onBuyPotion: () => void;
  onBuyArmoire: (count?: number) => void;
  onBuyCosmeticChest?: (count?: number) => void;
  onBuyHatchPotion: (count?: number) => void;
  onSellEgg: () => void;
  onSellPotion: () => void;
  onToggleEquip: (item: EquipmentItem) => void;
  onUnequipSlot: (slot: EquipmentSlot) => void;
  onClearAllEquipped: () => void;
  onAutoEquipBest: () => void;
  onToggleCostumeEquip: (item: EquipmentItem) => void;
  onUnequipCostumeSlot: (slot: EquipmentSlot) => void;
  onClearCostume: () => void;
  onCopyBattleToCostume: () => void;
  onToggleUseCostume: () => void;
  onHatchEgg: (count?: number) => Promise<Array<{ petId: string; petName: string; rarity: string }> | null> | void;
  onTogglePet: (petId: string) => void;
  onToggleCosmeticPet?: (petId?: string, use?: boolean) => void;
  onToggleFavoritePet?: (petId: string) => void;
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
  shield: 'Escudo / Tomo',
  armor: 'Armadura',
  head: 'Capacete',
  headAccessory: 'Acess. Cabeça',
  eyewear: 'Óculos',
  body: 'Acess. Corpo',
  back: 'Capa / Costas',
};

const CLASS_LABEL: Partial<Record<HeroClass | 'all', string>> = {
  all: 'Todas',
  apprentice: 'Aprendiz',
  warrior: 'Espadachim',
  wizard: 'Noviço Arcano',
  rogue: 'Batedor',
  healer: 'Escudeiro',
  cosmetic: 'Sem Classe / Visual',
};

const CATEGORY_OPTIONS: { id: GearCategory | 'all'; label: string }[] = [
  { id: 'all', label: 'Todos' },
  { id: 'class', label: 'Classes' },
  { id: 'seasonal', label: 'Sazonais' },
  { id: 'armoire', label: 'Armoire' },
  { id: 'mystery', label: 'Mistério' },
  { id: 'special', label: 'Especiais' },
];

const SEASON_OPTIONS: { id: GearSeason | 'all'; label: string }[] = [
  { id: 'all', label: 'Todas as Galas' },
  { id: 'winter', label: '❄️ Inverno' },
  { id: 'spring', label: '🌸 Primavera' },
  { id: 'summer', label: '☀️ Verão' },
  { id: 'fall', label: '🎃 Outono' },
];

type ShopSortMode =
  | 'stats-desc'
  | 'str-desc'
  | 'int-desc'
  | 'con-desc'
  | 'per-desc'
  | 'price-asc'
  | 'price-desc'
  | 'name-asc';
type InvSortMode =
  | 'equipped-stats'
  | 'recent'
  | 'stats-desc'
  | 'str-desc'
  | 'int-desc'
  | 'con-desc'
  | 'per-desc'
  | 'name-asc';
type InvStatusFilter = 'all' | 'equipped' | 'upgrades' | 'with-stats' | 'cosmetic';
type ShopUtilityFilter = 'all' | 'upgrades' | 'with-stats' | 'cosmetic';
type StatFocusFilter = 'all' | keyof Attributes;
type AfterBuyMode = 'bag' | 'equip' | 'costume';

const PAGE_SIZE = 48;
const INV_PAGE_SIZE = 60;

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

export function EquipmentPanel({
  mode,
  invTab,
  shopFilter,
  gold,
  hp,
  maxHp,
  heroClass,
  appearance,
  equipped,
  costume,
  useCostume,
  inventory,
  recentItemIds = [],
  purchasedShopIds = [],
  stable,
  totalAttributes,
  fragments = 0,
  fragmentsPct = 0,
  enhancements = {},
  onUpgradeItem,
  onSalvageItems,
  onChangeAppearance,
  onBuyItem,
  onBuyBatchItems,
  onBuyPotion,
  onBuyArmoire,
  onBuyCosmeticChest,
  onBuyHatchPotion,
  onSellEgg,
  onSellPotion,
  onToggleEquip,
  onUnequipSlot,
  onClearAllEquipped,
  onAutoEquipBest,
  onToggleCostumeEquip,
  onUnequipCostumeSlot,
  onClearCostume,
  onCopyBattleToCostume,
  onToggleUseCostume,
  onHatchEgg,
  onTogglePet,
  onToggleCosmeticPet,
  onToggleFavoritePet,
}: EquipmentPanelProps) {
  const [slotFilter, setSlotFilter] = useState<EquipmentSlot | 'all'>('all');
  const [categoryFilter, setCategoryFilter] = useState<GearCategory | 'all'>('all');
  const [seasonFilter, setSeasonFilter] = useState<GearSeason | 'all'>('all');
  const [sortMode, setSortMode] = useState<ShopSortMode>('stats-desc');
  const [shopStatFocus, setShopStatFocus] = useState<StatFocusFilter>('all');
  const [shopUtilityFilter, setShopUtilityFilter] = useState<ShopUtilityFilter>('all');
  const [shopRarityFilter, setShopRarityFilter] = useState<ItemRarity | 'all'>('all');
  const [afterBuyMode, setAfterBuyMode] = useState<AfterBuyMode>('bag');
  const [visibleLimit, setVisibleLimit] = useState<number>(PAGE_SIZE);
  const [searchQuery, setSearchQuery] = useState('');

  const [invStatusFilter, setInvStatusFilter] = useState<InvStatusFilter>('all');
  const [invClassFilter, setInvClassFilter] = useState<HeroClass | 'all'>('all');
  const [invRarityFilter, setInvRarityFilter] = useState<ItemRarity | 'all'>('all');
  const [invSortMode, setInvSortMode] = useState<InvSortMode>('equipped-stats');
  const [invVisibleLimit, setInvVisibleLimit] = useState<number>(INV_PAGE_SIZE);

  const [petCategoryFilter, setPetCategoryFilter] = useState<'owned' | 'favorites' | 'all' | 'legendary' | PetCategory>('owned');
  const [petRarityFilter, setPetRarityFilter] = useState<'all' | PetRarity>('all');
  const [petSortMode, setPetSortMode] = useState<'rarity-desc' | 'level-desc' | 'name-asc'>('rarity-desc');
  const [lastHatched, setLastHatched] = useState<Array<{ petId: string; petName: string; rarity: string }>>([]);
  const [petSpeciesFilter, setPetSpeciesFilter] = useState<string>('all');
  const [petPotionFilter, setPetPotionFilter] = useState<string>('all');
  const [petVisibleLimit, setPetVisibleLimit] = useState<number>(PAGE_SIZE);
  const [petSearch, setPetSearch] = useState('');
  const [bgSearch, setBgSearch] = useState('');
  const [bgVisibleLimit, setBgVisibleLimit] = useState<number>(24);
  const [skinGroupFilter, setSkinGroupFilter] = useState<SkinGroup | 'all'>('all');
  const [equipPreviewCostume, setEquipPreviewCostume] = useState<boolean | null>(null);

  if (!mode) return null;

  const showCostumeInEquipPreview = equipPreviewCostume ?? useCostume;

  const q = searchQuery.trim().toLowerCase();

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

  const ownedCountBySlot = ALL_SLOTS.reduce(
    (acc, sl) => {
      acc[sl] = 0;
      return acc;
    },
    {} as Record<EquipmentSlot, number>
  );
  for (const id of inventory) {
    const eq = getEquipmentById(id);
    if (eq) ownedCountBySlot[eq.slot] += 1;
  }

  const inventoryOrderMap = new Map<string, number>();
  inventory.forEach((id, idx) => inventoryOrderMap.set(id, idx));
  const recentOrderMap = new Map<string, number>();
  recentItemIds.forEach((id, idx) => recentOrderMap.set(id, idx));

  const ownedItems = EQUIPMENT_CATALOG.filter((item) => {
    if (!inventory.includes(item.id)) return false;
    if (slotFilter !== 'all' && item.slot !== slotFilter) return false;
    if (invClassFilter !== 'all' && item.heroClass !== invClassFilter) return false;
    if (invRarityFilter !== 'all' && getItemRarity(item) !== invRarityFilter) return false;

    const isEq = equipped[item.slot] === item.id;
    const isCos = costume[item.slot] === item.id;
    const sum = getStatSum(item.stats);

    if (invStatusFilter === 'equipped' && !isEq && !isCos) return false;
    if (invStatusFilter === 'upgrades' && (isEq || getEquippedDelta(item) <= 0)) return false;
    if (invStatusFilter === 'with-stats' && sum <= 0) return false;
    if (invStatusFilter === 'cosmetic' && sum > 0) return false;

    if (q && !item.name.toLowerCase().includes(q) && !(item.notes ?? '').toLowerCase().includes(q)) {
      return false;
    }
    return true;
  }).sort((a, b) => {
    const aEff = getItemEffectiveStats(a, heroClass, enhancements[a.id] ?? 0);
    const bEff = getItemEffectiveStats(b, heroClass, enhancements[b.id] ?? 0);
    if (invSortMode === 'recent') {
      const aRec = recentOrderMap.get(a.id);
      const bRec = recentOrderMap.get(b.id);
      if (aRec !== undefined && bRec !== undefined) return aRec - bRec;
      if (aRec !== undefined) return -1;
      if (bRec !== undefined) return 1;
      const aIdx = inventoryOrderMap.get(a.id) ?? -1;
      const bIdx = inventoryOrderMap.get(b.id) ?? -1;
      if (aIdx !== bIdx) return bIdx - aIdx;
      return getStatSum(bEff) - getStatSum(aEff) || a.name.localeCompare(b.name);
    }
    if (invSortMode === 'equipped-stats') {
      const aActive = equipped[a.slot] === a.id || costume[a.slot] === a.id ? 1 : 0;
      const bActive = equipped[b.slot] === b.id || costume[b.slot] === b.id ? 1 : 0;
      if (aActive !== bActive) return bActive - aActive;
      return getStatSum(bEff) - getStatSum(aEff) || a.name.localeCompare(b.name);
    }
    if (invSortMode === 'stats-desc') {
      return getStatSum(bEff) - getStatSum(aEff) || a.name.localeCompare(b.name);
    }
    if (invSortMode === 'str-desc') return bEff.str - aEff.str || getStatSum(bEff) - getStatSum(aEff);
    if (invSortMode === 'int-desc') return bEff.int - aEff.int || getStatSum(bEff) - getStatSum(aEff);
    if (invSortMode === 'con-desc') return bEff.con - aEff.con || getStatSum(bEff) - getStatSum(aEff);
    if (invSortMode === 'per-desc') return bEff.per - aEff.per || getStatSum(bEff) - getStatSum(aEff);
    return a.name.localeCompare(b.name);
  });

  const visibleOwnedItems = ownedItems.slice(0, invVisibleLimit);

  const filteredShopItems = EQUIPMENT_CATALOG.filter((item) => {
    if (inventory.includes(item.id) || purchasedShopIds.includes(item.id)) return false;
    const rarity = getItemRarity(item);
    if (isDropOnlyRarity(rarity)) return false;
    if (shopFilter !== 'all' && item.heroClass !== shopFilter) return false;
    if (slotFilter !== 'all' && item.slot !== slotFilter) return false;
    if (categoryFilter !== 'all' && item.category !== categoryFilter) return false;
    if (categoryFilter === 'seasonal' && seasonFilter !== 'all' && item.season !== seasonFilter) {
      return false;
    }
    if (shopRarityFilter !== 'all' && rarity !== shopRarityFilter) return false;
    if (shopStatFocus !== 'all' && item.stats[shopStatFocus] <= 0) return false;

    const sum = getStatSum(item.stats);
    if (shopUtilityFilter === 'upgrades' && getEquippedDelta(item) <= 0) return false;
    if (shopUtilityFilter === 'with-stats' && sum <= 0) return false;
    if (shopUtilityFilter === 'cosmetic' && sum > 0) return false;

    if (q && !item.name.toLowerCase().includes(q) && !(item.notes ?? '').toLowerCase().includes(q)) {
      return false;
    }
    return true;
  }).sort((a, b) => {
    if (sortMode === 'price-asc') return a.price - b.price || a.name.localeCompare(b.name);
    if (sortMode === 'price-desc') return b.price - a.price || a.name.localeCompare(b.name);
    if (sortMode === 'stats-desc') {
      return getStatSum(b.stats) - getStatSum(a.stats) || a.price - b.price;
    }
    if (sortMode === 'str-desc') return b.stats.str - a.stats.str || getStatSum(b.stats) - getStatSum(a.stats);
    if (sortMode === 'int-desc') return b.stats.int - a.stats.int || getStatSum(b.stats) - getStatSum(a.stats);
    if (sortMode === 'con-desc') return b.stats.con - a.stats.con || getStatSum(b.stats) - getStatSum(a.stats);
    if (sortMode === 'per-desc') return b.stats.per - a.stats.per || getStatSum(b.stats) - getStatSum(a.stats);
    return a.name.localeCompare(b.name);
  });

  const visibleShopItems = filteredShopItems.slice(0, visibleLimit);
  const visibleShopTotalCost = visibleShopItems.reduce((acc, it) => acc + it.price, 0);

  const ownedPetIds = Object.keys(stable.pets);
  const canHatch =
    stable.eggs > 0 && stable.potions > 0 && ownedPetIds.length < ALL_PET_IDS.length;

  const petQuery = petSearch.trim().toLowerCase();
  const petSpeciesCounts = new Map<string, { owned: number; total: number }>();
  const petPotionCounts = new Map<string, { owned: number; total: number }>();
  for (const pet of PET_CATALOG) {
    const isOwned = stable.pets[pet.id] !== undefined;
    const sp = petSpeciesCounts.get(pet.species) ?? { owned: 0, total: 0 };
    sp.total += 1;
    if (isOwned) sp.owned += 1;
    petSpeciesCounts.set(pet.species, sp);

    const po = petPotionCounts.get(pet.potion) ?? { owned: 0, total: 0 };
    po.total += 1;
    if (isOwned) po.owned += 1;
    petPotionCounts.set(pet.potion, po);
  }

  const stableBonuses = computeStableBonuses(stable);
  const displayedPetId = getDisplayedPetId(stable);
  const filteredPetEntries = PET_CATALOG.filter((pet) => {
    const isOwned = stable.pets[pet.id] !== undefined;
    if (petCategoryFilter === 'owned' && !isOwned) return false;
    if (petCategoryFilter === 'favorites' && (!isOwned || !stable.favorites?.[pet.id])) return false;
    if (petCategoryFilter === 'legendary' && pet.rarity !== 'legendary') return false;
    if (
      petCategoryFilter !== 'owned' &&
      petCategoryFilter !== 'favorites' &&
      petCategoryFilter !== 'legendary' &&
      petCategoryFilter !== 'all' &&
      pet.category !== petCategoryFilter
    ) {
      return false;
    }
    if (petRarityFilter !== 'all' && pet.rarity !== petRarityFilter) return false;
    if (petSpeciesFilter !== 'all' && pet.species !== petSpeciesFilter) {
      return false;
    }
    if (petPotionFilter !== 'all' && pet.potion !== petPotionFilter) {
      return false;
    }
    if (
      petQuery &&
      !pet.name.toLowerCase().includes(petQuery) &&
      !pet.id.toLowerCase().includes(petQuery) &&
      !getSpeciesLabelPt(pet.species).toLowerCase().includes(petQuery) &&
      !getPotionLabelPt(pet.potion).toLowerCase().includes(petQuery)
    ) {
      return false;
    }
    return true;
  }).sort((a, b) => {
    const aFav = stable.favorites?.[a.id] ? 1 : 0;
    const bFav = stable.favorites?.[b.id] ? 1 : 0;
    if (aFav !== bFav) return bFav - aFav;
    if (petSortMode === 'level-desc') {
      const aXp = stable.petBondXp?.[a.id] ?? 0;
      const bXp = stable.petBondXp?.[b.id] ?? 0;
      if (aXp !== bXp) return bXp - aXp;
    }
    if (petSortMode === 'rarity-desc' || petSortMode === 'level-desc') {
      const rDiff = PET_RARITY_ORDER.indexOf(b.rarity) - PET_RARITY_ORDER.indexOf(a.rarity);
      if (rDiff !== 0) return rDiff;
    }
    return a.name.localeCompare(b.name, 'pt-BR');
  });
  const visiblePetEntries = filteredPetEntries.slice(0, petVisibleLimit);
  const specialPetsCount = PET_CATALOG.filter((p) => p.rarity === 'legendary').length;
  const maxBatchHatch = Math.min(10, stable.eggs, stable.potions, Math.max(0, ALL_PET_IDS.length - ownedPetIds.length));

  const filteredBackgrounds = BACKGROUND_OPTIONS.filter((bg) => {
    const bq = bgSearch.trim().toLowerCase();
    if (!bq) return true;
    return (
      bg.label.toLowerCase().includes(bq) ||
      bg.id.toLowerCase().includes(bq) ||
      (bg.notes ?? '').toLowerCase().includes(bq)
    );
  });
  const visibleBackgrounds = filteredBackgrounds.slice(0, bgVisibleLimit);
  const filteredSkins = SKIN_OPTIONS.filter(
    (s) => skinGroupFilter === 'all' || s.group === skinGroupFilter
  );

  return (
    <section className="max-w-7xl w-full mx-auto px-4 pt-4 pb-8 select-none">
      {/* ================================================================= */}
      {/* MODO 1: INVENTÁRIO DE PÁGINA INTEIRA ESTILO HABITICA             */}
      {/* ================================================================= */}
      {mode === 'inventory' && (
        <div className="space-y-4">
          {/* Sub-aba 1: EQUIPAMENTOS */}
          {invTab === 'equipment' && (
            <div className="space-y-4">
              {/* Preview Ao Vivo do Palco Diorama com Toggle Batalha / Fantasia */}
              <div className="bg-[#23202a] border border-[#432874] rounded-md p-4 flex flex-col md:flex-row md:items-center justify-between gap-4">
                <div className="flex flex-col sm:flex-row sm:items-center gap-4">
                  <div className="flex justify-center shrink-0">
                    <CharacterAvatar
                      appearance={appearance}
                      equipped={equipped}
                      costume={costume}
                      useCostume={showCostumeInEquipPreview}
                      petId={displayedPetId}
                      size="stage"
                      variant="diorama"
                      className="border-2 border-[#6133b4] shadow-xl"
                    />
                  </div>
                  <div className="space-y-2">
                    <div>
                      <h3 className="font-condensed font-bold text-sm uppercase tracking-wider text-white flex items-center gap-1.5">
                        <Eye className="w-4 h-4 text-[#ffbe5d]" />
                        Preview ao Vivo do Herói
                      </h3>
                      <p className="text-[11px] text-[#a8a1b5] mt-0.5">
                        Visualize armas, armaduras, capas e capacetes aplicados em tempo real.
                      </p>
                    </div>
                    <div className="flex flex-wrap items-center gap-1.5">
                      <button
                        type="button"
                        onClick={() => setEquipPreviewCostume(false)}
                        className={`px-3 py-1 rounded text-xs font-condensed font-bold transition cursor-pointer ${
                          !showCostumeInEquipPreview
                            ? 'bg-[#6133b4] text-white'
                            : 'bg-[#1a181d] border border-[#3a3447] text-[#a8a1b5] hover:text-white'
                        }`}
                      >
                        Batalha
                      </button>
                      <button
                        type="button"
                        onClick={() => setEquipPreviewCostume(true)}
                        className={`px-3 py-1 rounded text-xs font-condensed font-bold transition cursor-pointer ${
                          showCostumeInEquipPreview
                            ? 'bg-[#24cc8f]/25 border border-[#24cc8f] text-[#24cc8f]'
                            : 'bg-[#1a181d] border border-[#3a3447] text-[#a8a1b5] hover:text-white'
                        }`}
                      >
                        Fantasia
                      </button>
                      {equipPreviewCostume !== null && (
                        <button
                          type="button"
                          onClick={() => setEquipPreviewCostume(null)}
                          className="px-2 py-1 rounded text-[10px] font-condensed font-bold text-[#a8a1b5] hover:text-white transition cursor-pointer"
                          title="Seguir o modo ativo do perfil"
                        >
                          Seguir perfil ({useCostume ? 'Fantasia' : 'Batalha'})
                        </button>
                      )}
                    </div>
                    <div className="flex flex-wrap items-center gap-1.5 text-[11px] font-condensed font-bold">
                      <span className="px-2 py-0.5 rounded bg-[#1a181d] border border-[#3a3447] text-rose-300">
                        STR {totalAttributes.str}
                      </span>
                      <span className="px-2 py-0.5 rounded bg-[#1a181d] border border-[#3a3447] text-sky-300">
                        INT {totalAttributes.int}
                      </span>
                      <span className="px-2 py-0.5 rounded bg-[#1a181d] border border-[#3a3447] text-emerald-300">
                        CON {totalAttributes.con}
                      </span>
                      <span className="px-2 py-0.5 rounded bg-[#1a181d] border border-[#3a3447] text-amber-300">
                        PER {totalAttributes.per}
                      </span>
                    </div>
                  </div>
                </div>
              </div>

              {/* Manequim Duplo Interativo: Equipamento de Batalha vs Fantasia (Costume) */}
              <div className="grid grid-cols-1 lg:grid-cols-2 gap-4">
                {/* Card Equipamento de Batalha */}
                <div className="bg-[#23202a] border border-[#3a3447] rounded-md p-4">
                  <div className="flex flex-wrap items-center justify-between gap-2 mb-3">
                    <div>
                      <h3 className="font-condensed font-bold text-sm uppercase tracking-wider text-white flex items-center gap-1.5">
                        <Shield className="w-4 h-4 text-[#925cf3]" />
                        Equipamento de Batalha (Atributos Ativos)
                      </h3>
                      <p className="text-[11px] text-[#a8a1b5]">
                        STR {totalAttributes.str} · INT {totalAttributes.int} · CON{' '}
                        {totalAttributes.con} · PER {totalAttributes.per}
                      </p>
                    </div>
                    <div className="flex items-center gap-1.5 shrink-0">
                      <button
                        onClick={onAutoEquipBest}
                        title="Equipa automaticamente os itens com maior soma de atributos para cada slot"
                        className="px-2.5 py-1.5 rounded text-[11px] font-condensed font-bold uppercase bg-[#24cc8f]/20 hover:bg-[#24cc8f]/30 border border-[#24cc8f]/60 text-[#24cc8f] flex items-center gap-1 transition"
                      >
                        <Zap className="w-3.5 h-3.5" />
                        Auto-Equipar Melhores
                      </button>
                      <button
                        onClick={onClearAllEquipped}
                        title="Desequipa todos os 8 slots de batalha"
                        className="px-2.5 py-1.5 rounded text-[11px] font-condensed font-bold uppercase bg-[#1a181d] hover:bg-rose-950/60 border border-[#3a3447] hover:border-rose-500/40 text-[#a8a1b5] hover:text-rose-300 flex items-center gap-1 transition"
                      >
                        <Eraser className="w-3.5 h-3.5" />
                        Limpar Tudo
                      </button>
                    </div>
                  </div>

                  <div className="grid grid-cols-4 gap-2">
                    {ALL_SLOTS.map((slot) => {
                      const eq = getEquipmentById(equipped[slot]);
                      const eqRarity = eq ? getItemRarity(eq) : null;
                      const eqMeta = eqRarity ? RARITY_META[eqRarity] : null;
                      const isSlotSelected = slotFilter === slot;
                      return (
                        <div
                          key={slot}
                          onClick={() => {
                            setSlotFilter((cur) => (cur === slot ? 'all' : slot));
                            setInvVisibleLimit(INV_PAGE_SIZE);
                          }}
                          style={
                            eqMeta && eqMeta.glowShadow !== 'none'
                              ? { boxShadow: eqMeta.glowShadow }
                              : undefined
                          }
                          title={
                            eq
                              ? `${eq.name}${enhancements[eq.id] ? ` +${enhancements[eq.id]}` : ''} (${eqMeta?.label ?? 'Comum'} · ${formatStats(getItemEffectiveStats(eq, heroClass, enhancements[eq.id] ?? 0))}). Clique para filtrar ${SLOT_LABEL[slot]}`
                              : `Clique para filtrar ${SLOT_LABEL[slot]}`
                          }
                          className={`relative cursor-pointer rounded-md p-2 flex flex-col items-center text-center border transition ${
                            isSlotSelected
                              ? 'bg-[#2c2240] border-[#925cf3] ring-1 ring-[#925cf3]/50'
                              : eqMeta && eqRarity !== 'common'
                                ? `bg-[#1a181d] ${eqMeta.cardBorderClass}`
                                : 'bg-[#1a181d] border-[#3a3447] hover:border-[#6133b4]'
                          }`}
                        >
                          {eq && (
                            <button
                              type="button"
                              onClick={(e) => {
                                e.stopPropagation();
                                onUnequipSlot(slot);
                              }}
                              title={`Desequipar ${eq.name}`}
                              className="absolute top-1 right-1 w-5 h-5 rounded bg-[#23202a]/90 hover:bg-rose-600 text-[#a8a1b5] hover:text-white border border-[#3a3447] flex items-center justify-center transition z-10"
                            >
                              <X className="w-3 h-3" />
                            </button>
                          )}
                          <div className="w-12 h-12 rounded bg-[#271b3d] border border-[#432874] flex items-center justify-center mb-1">
                            {eq ? (
                              <img
                                src={getEquipmentShopIconPath(eq.id)}
                                alt={eq.name}
                                className="w-11 h-11 object-contain [image-rendering:pixelated]"
                              />
                            ) : (
                              <span className="text-[10px] text-[#6e677d]">Vazio</span>
                            )}
                          </div>
                          <span className="text-[10px] font-condensed font-bold text-[#a8a1b5] uppercase truncate w-full">
                            {SLOT_LABEL[slot]}
                          </span>
                          <span className="text-[10px] text-white truncate w-full">
                            {eq ? `${eq.name}${enhancements[eq.id] ? ` +${enhancements[eq.id]}` : ''}` : '—'}
                          </span>
                          {eq && (
                            <span className="text-[9px] text-[#ffbe5d] font-condensed truncate w-full">
                              {formatStats(getItemEffectiveStats(eq, heroClass, enhancements[eq.id] ?? 0))}
                            </span>
                          )}
                        </div>
                      );
                    })}
                  </div>
                </div>

                {/* Card Fantasia (Costume) */}
                <div className="bg-[#23202a] border border-[#3a3447] rounded-md p-4">
                  <div className="flex flex-wrap items-center justify-between mb-3 gap-2">
                    <div>
                      <h3 className="font-condensed font-bold text-sm uppercase tracking-wider text-white flex items-center gap-1.5">
                        <Eye className="w-4 h-4 text-[#24cc8f]" />
                        Fantasia (Apenas Visual)
                      </h3>
                      <p className="text-[11px] text-[#a8a1b5]">
                        Clique em um slot para filtrar ou no × para remover.
                      </p>
                    </div>
                    <div className="flex flex-wrap items-center gap-1.5 shrink-0">
                      <button
                        onClick={onCopyBattleToCostume}
                        title="Copia os itens atuais de Batalha para a Fantasia"
                        className="px-2 py-1.5 rounded text-[11px] font-condensed font-bold uppercase bg-[#1a181d] hover:bg-[#36205d] border border-[#3a3447] text-[#d6c7ff] flex items-center gap-1 transition"
                      >
                        <Copy className="w-3 h-3" />
                        Copiar de Batalha
                      </button>
                      <button
                        onClick={onClearCostume}
                        title="Limpa todos os 8 slots da Fantasia"
                        className="px-2 py-1.5 rounded text-[11px] font-condensed font-bold uppercase bg-[#1a181d] hover:bg-rose-950/60 border border-[#3a3447] hover:border-rose-500/40 text-[#a8a1b5] hover:text-rose-300 flex items-center gap-1 transition"
                      >
                        <Eraser className="w-3 h-3" />
                        Limpar
                      </button>
                      <button
                        onClick={onToggleUseCostume}
                        className={`px-2.5 py-1.5 rounded text-[11px] font-condensed font-bold uppercase border transition ${
                          useCostume
                            ? 'bg-[#24cc8f]/20 border-[#24cc8f] text-[#24cc8f]'
                            : 'bg-[#1a181d] border-[#3a3447] text-[#a8a1b5] hover:text-white'
                        }`}
                      >
                        {useCostume ? '✓ Fantasia Ativa' : 'Ativar Fantasia'}
                      </button>
                    </div>
                  </div>

                  <div className="grid grid-cols-4 gap-2">
                    {ALL_SLOTS.map((slot) => {
                      const eq = getEquipmentById(costume[slot]);
                      const isSlotSelected = slotFilter === slot;
                      return (
                        <div
                          key={slot}
                          onClick={() => {
                            setSlotFilter((cur) => (cur === slot ? 'all' : slot));
                            setInvVisibleLimit(INV_PAGE_SIZE);
                          }}
                          title={
                            eq
                              ? `${eq.name}. Clique para filtrar ${SLOT_LABEL[slot]}`
                              : `Clique para filtrar ${SLOT_LABEL[slot]}`
                          }
                          className={`relative cursor-pointer rounded-md p-2 flex flex-col items-center text-center border transition ${
                            isSlotSelected
                              ? 'bg-[#2c2240] border-[#24cc8f] ring-1 ring-[#24cc8f]/40'
                              : useCostume
                                ? 'bg-[#1a181d] border-[#24cc8f]/40 hover:border-[#24cc8f]'
                                : 'bg-[#1a181d] border-[#3a3447] opacity-70 hover:opacity-100'
                          }`}
                        >
                          {eq && (
                            <button
                              type="button"
                              onClick={(e) => {
                                e.stopPropagation();
                                onUnequipCostumeSlot(slot);
                              }}
                              title={`Remover ${eq.name} da Fantasia`}
                              className="absolute top-1 right-1 w-5 h-5 rounded bg-[#23202a]/90 hover:bg-rose-600 text-[#a8a1b5] hover:text-white border border-[#3a3447] flex items-center justify-center transition z-10"
                            >
                              <X className="w-3 h-3" />
                            </button>
                          )}
                          <div className="w-12 h-12 rounded bg-[#271b3d] border border-[#432874] flex items-center justify-center mb-1">
                            {eq ? (
                              <img
                                src={getEquipmentShopIconPath(eq.id)}
                                alt={eq.name}
                                className="w-11 h-11 object-contain [image-rendering:pixelated]"
                              />
                            ) : (
                              <span className="text-[10px] text-[#6e677d]">Vazio</span>
                            )}
                          </div>
                          <span className="text-[10px] font-condensed font-bold text-[#a8a1b5] uppercase truncate w-full">
                            {SLOT_LABEL[slot]}
                          </span>
                          <span className="text-[10px] text-white truncate w-full">
                            {eq ? eq.name : '—'}
                          </span>
                        </div>
                      );
                    })}
                  </div>
                </div>
              </div>

              {/* Barra Avançada de Busca, Filtros e Ordenação do Inventário */}
              <div className="bg-[#23202a] border border-[#3a3447] rounded-md p-3.5 space-y-3">
                {/* Linha 1: Slots */}
                <div className="flex flex-wrap items-center gap-1.5">
                  <button
                    onClick={() => {
                      setSlotFilter('all');
                      setInvVisibleLimit(INV_PAGE_SIZE);
                    }}
                    className={`px-2.5 py-1 rounded text-xs font-condensed font-bold transition ${
                      slotFilter === 'all'
                        ? 'bg-[#6133b4] text-white'
                        : 'bg-[#1a181d] text-[#a8a1b5] hover:text-white'
                    }`}
                  >
                    Todos ({inventory.length})
                  </button>
                  {ALL_SLOTS.map((slot) => (
                    <button
                      key={slot}
                      onClick={() => {
                        setSlotFilter(slot);
                        setInvVisibleLimit(INV_PAGE_SIZE);
                      }}
                      className={`px-2.5 py-1 rounded text-xs font-condensed font-bold transition ${
                        slotFilter === slot
                          ? 'bg-[#6133b4] text-white'
                          : 'bg-[#1a181d] text-[#a8a1b5] hover:text-white'
                      }`}
                    >
                      {SLOT_LABEL[slot]} ({ownedCountBySlot[slot]})
                    </button>
                  ))}
                </div>

                {/* Linha 2: Status/Utilidade + Classe + Coleção + Ordenação + Busca */}
                <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-12 gap-2.5 items-center">
                  <div className="lg:col-span-5 flex flex-wrap gap-1">
                    {(
                      [
                        { id: 'all', label: 'Todos' },
                        { id: 'equipped', label: 'Equipados' },
                        { id: 'upgrades', label: 'Upgrades' },
                        { id: 'with-stats', label: 'Com atributos' },
                        { id: 'cosmetic', label: 'Visuais' },
                      ] as const
                    ).map((st) => (
                      <button
                        key={st.id}
                        onClick={() => {
                          setInvStatusFilter(st.id);
                          setInvVisibleLimit(INV_PAGE_SIZE);
                        }}
                        className={`px-2 py-1 rounded text-[11px] font-condensed font-bold transition ${
                          invStatusFilter === st.id
                            ? 'bg-[#24cc8f]/20 border border-[#24cc8f] text-[#24cc8f]'
                            : 'bg-[#1a181d] border border-[#3a3447] text-[#a8a1b5] hover:text-white'
                        }`}
                      >
                        {st.label}
                      </button>
                    ))}
                  </div>

                  <div className="lg:col-span-2">
                    <select
                      value={invClassFilter}
                      onChange={(e) => {
                        setInvClassFilter(e.target.value as HeroClass | 'all');
                        setInvVisibleLimit(INV_PAGE_SIZE);
                      }}
                      className="w-full bg-[#1a181d] border border-[#3a3447] rounded px-2 py-1.5 text-xs text-white focus:outline-none focus:border-[#925cf3]"
                    >
                      <option value="all">Classe: Todas</option>
                      <option value="healer">Escudeiro</option>
                      <option value="warrior">Espadachim</option>
                      <option value="rogue">Batedor</option>
                      <option value="wizard">Noviço Arcano</option>
                      <option value="cosmetic">Visual / Sem Classe</option>
                    </select>
                  </div>

                  <div className="lg:col-span-2">
                    <select
                      value={invRarityFilter}
                      onChange={(e) => {
                        setInvRarityFilter(e.target.value as ItemRarity | 'all');
                        setInvVisibleLimit(INV_PAGE_SIZE);
                      }}
                      className="w-full bg-[#1a181d] border border-[#3a3447] rounded px-2 py-1.5 text-xs text-white focus:outline-none focus:border-[#925cf3]"
                    >
                      <option value="all">Raridade: Todas</option>
                      <option value="common">Comum</option>
                      <option value="uncommon">Incomum</option>
                      <option value="rare">Raro</option>
                      <option value="epic">Épico</option>
                      <option value="legendary">Lendário</option>
                    </select>
                  </div>

                  <div className="lg:col-span-3 flex gap-2">
                    <select
                      value={invSortMode}
                      onChange={(e) => setInvSortMode(e.target.value as InvSortMode)}
                      className="flex-1 bg-[#1a181d] border border-[#3a3447] rounded px-2 py-1.5 text-xs text-white focus:outline-none focus:border-[#925cf3]"
                    >
                      <option value="equipped-stats">Equipados + Mais Fortes</option>
                      <option value="recent">✨ Mais recentes</option>
                      <option value="stats-desc">Maior Bônus Total</option>
                      <option value="str-desc">Maior STR</option>
                      <option value="int-desc">Maior INT</option>
                      <option value="con-desc">Maior CON</option>
                      <option value="per-desc">Maior PER</option>
                      <option value="name-asc">Nome (A–Z)</option>
                    </select>
                  </div>
                </div>

                <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-2 pt-1 border-t border-[#3a3447]/60">
                  <span className="text-[11px] text-[#a8a1b5]">
                    Exibindo <strong className="text-white">{visibleOwnedItems.length}</strong> de{' '}
                    <strong className="text-white">{ownedItems.length}</strong> itens filtrados
                  </span>
                  <div className="relative w-full sm:w-72">
                    <Search className="w-3.5 h-3.5 text-[#8a8299] absolute left-3 top-1/2 -translate-y-1/2" />
                    <input
                      type="text"
                      value={searchQuery}
                      onChange={(e) => {
                        setSearchQuery(e.target.value);
                        setInvVisibleLimit(INV_PAGE_SIZE);
                      }}
                      placeholder="Buscar por nome ou descrição..."
                      className="w-full bg-[#1a181d] border border-[#3a3447] rounded pl-8 pr-3 py-1.5 text-xs text-white placeholder-[#6e677d] focus:outline-none focus:border-[#925cf3]"
                    />
                  </div>
                </div>
              </div>

              {/* Grid de Cards Quadrados Estilo Habitica Inventory */}
              {visibleOwnedItems.length === 0 ? (
                <div className="bg-[#23202a] border border-[#3a3447] rounded-md py-10 text-center text-xs text-[#8a8299]">
                  Nenhum item encontrado com esses filtros.
                </div>
              ) : (
                <>
                  <div className="grid grid-cols-2 sm:grid-cols-3 md:grid-cols-4 lg:grid-cols-5 gap-3">
                    {visibleOwnedItems.map((item) => {
                      const isEquipped = equipped[item.slot] === item.id;
                      const isCostume = costume[item.slot] === item.id;
                      const delta = getEquippedDelta(item);
                      const rarity = getItemRarity(item);
                      const rarityMeta = RARITY_META[rarity];
                      const affTier = getItemAffinityTier(item, heroClass);
                      const enhLv = enhancements[item.id] ?? 0;
                      const effStats = getItemEffectiveStats(item, heroClass, enhLv);
                      const isRecent = recentOrderMap.has(item.id);
                      return (
                        <div
                          key={item.id}
                          style={
                            rarityMeta.glowShadow !== 'none'
                              ? { boxShadow: rarityMeta.glowShadow }
                              : undefined
                          }
                          className={`flex flex-col justify-between rounded-md border overflow-hidden transition ${
                            isEquipped
                              ? `bg-[#2c2240] ${rarity !== 'common' ? rarityMeta.cardBorderClass : 'border-[#925cf3]'}`
                              : isCostume
                                ? `bg-[#1c2b29] ${rarity !== 'common' ? rarityMeta.cardBorderClass : 'border-[#24cc8f]/60'}`
                                : `bg-[#23202a] ${rarityMeta.cardBorderClass} hover:brightness-110`
                          }`}
                        >
                          <div
                            className="p-3 flex flex-col items-center text-center"
                            title={`${rarityMeta.label}${item.notes ? ` · ${item.notes}` : ''}`}
                          >
                            <div className="w-full flex items-center justify-between gap-1 mb-1.5 text-[9px] font-condensed font-bold">
                              <span className="px-1.5 py-0.5 rounded bg-[#271b3d] text-[#d6c7ff] truncate">
                                {SLOT_LABEL[item.slot]}
                              </span>
                              <div className="flex items-center gap-1 shrink-0">
                                {isRecent && (
                                  <span className="px-1.5 py-0.5 rounded bg-[#ffbe5d]/20 text-[#ffbe5d] border border-[#ffbe5d]/50">
                                    ✨ Novo
                                  </span>
                                )}
                                {enhLv > 0 && (
                                  <span className="px-1.5 py-0.5 rounded bg-amber-500/20 text-amber-300 border border-amber-400/50">
                                    +{enhLv}
                                  </span>
                                )}
                                {affTier === 'primary' && (
                                  <span
                                    className="px-1.5 py-0.5 rounded bg-[#24cc8f]/20 text-[#24cc8f] border border-[#24cc8f]/40"
                                    title="Afinidade Primária de Classe: +50% de atributos"
                                  >
                                    +50% Prim.
                                  </span>
                                )}
                                {affTier === 'secondary' && (
                                  <span
                                    className="px-1.5 py-0.5 rounded bg-cyan-500/20 text-cyan-300 border border-cyan-400/40"
                                    title="Afinidade Secundária (Híbrida): +30% de atributos"
                                  >
                                    +30% Sec.
                                  </span>
                                )}
                              </div>
                            </div>
                            <div
                              style={
                                rarityMeta.glowShadow !== 'none'
                                  ? { boxShadow: rarityMeta.glowShadow }
                                  : undefined
                              }
                              className={`relative w-20 h-20 rounded-md bg-[#1a181d] border ${rarityMeta.cardBorderClass} flex items-center justify-center mb-2`}
                            >
                              <img
                                src={getEquipmentShopIconPath(item.id)}
                                alt={item.name}
                                loading="lazy"
                                className="w-16 h-16 object-contain [image-rendering:pixelated]"
                              />
                              {item.twoHanded && (
                                <span className="absolute bottom-1 right-1 text-[8px] font-condensed font-bold px-1 rounded bg-rose-950/90 text-rose-300 border border-rose-500/40">
                                  2 Mãos
                                </span>
                              )}
                            </div>
                            <p className="text-xs font-condensed font-bold text-white line-clamp-1">
                              {item.name}
                            </p>
                            <p className="text-[11px] text-[#ffbe5d] font-condensed mt-0.5">
                              {formatStats(effStats)}
                            </p>
                            {!isEquipped && delta !== 0 && (
                              <span
                                className={`text-[10px] font-condensed font-bold mt-0.5 ${
                                  delta > 0 ? 'text-[#24cc8f]' : 'text-[#8a8299]'
                                }`}
                              >
                                {delta > 0 ? `▲ +${delta} vs atual` : `▼ ${delta} vs atual`}
                              </span>
                            )}
                          </div>

                          <div className="grid grid-cols-2 border-t border-[#3a3447] text-[11px] font-condensed font-bold">
                            <button
                              onClick={() => onToggleEquip(item)}
                              className={`py-2 transition ${
                                isEquipped
                                  ? 'bg-[#925cf3] text-white'
                                  : 'bg-[#1a181d] hover:bg-[#36205d] text-[#d6c7ff]'
                              }`}
                            >
                              {isEquipped ? '✓ Equipado' : 'Equipar'}
                            </button>
                            <button
                              onClick={() => onToggleCostumeEquip(item)}
                              className={`py-2 border-l border-[#3a3447] transition ${
                                isCostume
                                  ? 'bg-[#24cc8f]/25 text-[#24cc8f]'
                                  : 'bg-[#1a181d] hover:bg-[#2c2836] text-[#a8a1b5]'
                              }`}
                            >
                              {isCostume ? '✓ Fantasia' : 'Fantasia'}
                            </button>
                          </div>
                        </div>
                      );
                    })}
                  </div>

                  {visibleOwnedItems.length < ownedItems.length && (
                    <div className="mt-4 flex justify-center">
                      <button
                        onClick={() => setInvVisibleLimit((v) => v + INV_PAGE_SIZE)}
                        className="px-5 py-2.5 rounded-md bg-[#36205d] hover:bg-[#4f2a93] border border-[#6133b4] text-white text-xs font-condensed font-bold uppercase tracking-wider transition"
                      >
                        Carregar mais ({ownedItems.length - visibleOwnedItems.length} restantes)
                      </button>
                    </div>
                  )}
                </>
              )}
            </div>
          )}

          {/* Sub-aba: FORJA & DESFRAGMENTAÇÃO */}
          {invTab === 'forge' && onUpgradeItem && onSalvageItems && (
            <ForgePanel
              gold={gold}
              fragments={fragments}
              fragmentsPct={fragmentsPct}
              heroClass={heroClass}
              equipped={equipped}
              costume={costume}
              inventory={inventory}
              enhancements={enhancements}
              onUpgradeItem={onUpgradeItem}
              onSalvageItems={onSalvageItems}
            />
          )}

          {/* Sub-aba 2: ESTÁBULO (INCUBADORA + 1.248 MASCOTES) */}
          {invTab === 'stable' && (
            <div className="space-y-5">
              {/* Preview Ao Vivo + Bond XP + Incubadora v3.3 */}
              <div className="grid grid-cols-1 lg:grid-cols-12 gap-4 items-stretch">
                {/* Card Preview ao Vivo (Mascote de Combate + Aparência Cosmética) */}
                <div className="lg:col-span-5 bg-[#23202a] border border-[#432874] rounded-md p-4 flex flex-col items-center justify-between gap-2.5 text-center">
                  <CharacterAvatar
                    appearance={appearance}
                    equipped={equipped}
                    costume={costume}
                    useCostume={useCostume}
                    petId={displayedPetId}
                    size="stage"
                    variant="diorama"
                    className="border-2 border-[#6133b4] shadow-xl"
                  />

                  {stableBonuses.activePet ? (
                    <div className="w-full space-y-2 text-left bg-[#1a181d] border border-[#3a3447] rounded-md p-3">
                      <div className="flex items-center justify-between gap-2">
                        <div className="min-w-0">
                          <div className="text-xs font-condensed font-bold text-[#ffbe5d] truncate">
                            {stableBonuses.activePet.pet.name}
                          </div>
                          <div className="flex items-center gap-1.5 mt-0.5">
                            <span className={`text-[10px] font-condensed font-bold px-1.5 py-0.5 rounded border ${RARITY_META[stableBonuses.activePet.pet.rarity].badgeClass}`}>
                              {RARITY_META[stableBonuses.activePet.pet.rarity].label}
                            </span>
                            <span className="text-[10px] font-condensed font-bold text-[#24cc8f]">
                              Vínculo Nv.{stableBonuses.activePet.level}
                            </span>
                            {stable.attunedLegendaryId === stableBonuses.activePet.pet.id && (
                              <span className="text-[9px] font-condensed font-bold px-1.5 py-0.5 rounded bg-amber-900/60 text-amber-200 border border-amber-400/40">
                                Sintonizado Hoje
                              </span>
                            )}
                          </div>
                        </div>
                        <div className="text-right text-[10px] font-condensed font-bold text-[#d6c7ff] shrink-0">
                          {Object.entries(stableBonuses.activePet.attrs)
                            .filter(([, v]) => v > 0)
                            .map(([k, v]) => `+${v} ${k.toUpperCase()}`)
                            .join(' · ')}
                          {stableBonuses.activePet.bonusType && stableBonuses.activePet.bonusPct > 0 && (
                            <div className="text-[#24cc8f]">
                              +{stableBonuses.activePet.bonusPct}% {PET_BONUS_LABELS[stableBonuses.activePet.bonusType]}
                            </div>
                          )}
                        </div>
                      </div>

                      {/* Barra de Bond XP */}
                      <div>
                        <div className="flex items-center justify-between text-[10px] text-[#a8a1b5] mb-1">
                          <span>
                            {stableBonuses.activePet.bond.isMax
                              ? 'Vínculo Máximo (Nv.5)'
                              : `Bond XP: ${stableBonuses.activePet.bond.bondXp} / ${stableBonuses.activePet.bond.nextLevelTarget}`}
                          </span>
                          <span>Hoje: {stable.dailyBondXp ?? 0} / {BOND_XP_DAILY_CAP}</span>
                        </div>
                        <div className="h-1.5 rounded-full bg-[#2a2535] overflow-hidden">
                          <div
                            className="h-full bg-gradient-to-r from-[#925cf3] to-[#24cc8f] transition-all"
                            style={{ width: `${stableBonuses.activePet.bond.progressPct}%` }}
                          />
                        </div>
                      </div>

                      {stableBonuses.activePet.passive && (
                        <div className="text-[10px] bg-amber-950/35 border border-amber-500/30 rounded p-2 text-amber-100">
                          <span className="font-bold text-amber-300">
                            ★ {stableBonuses.activePet.passive.name} ({stableBonuses.activePet.passive.maxDaily}x/dia):
                          </span>{' '}
                          {stableBonuses.activePet.passive.summary}{' '}
                          <span className="text-amber-300 font-bold">
                            [{stableBonuses.activePet.level >= 5 ? stableBonuses.activePet.passive.nv5Label : stableBonuses.activePet.passive.nv1Label}]
                          </span>
                        </div>
                      )}
                    </div>
                  ) : (
                    <div className="text-xs font-condensed font-bold text-[#8a8299]">
                      Nenhum mascote de combate equipado no momento
                    </div>
                  )}

                  {onToggleCosmeticPet && stable.cosmeticPet && (
                    <div className="w-full flex items-center justify-between gap-2 bg-[#1a181d] border border-[#3a3447] rounded px-2.5 py-1.5 text-[11px]">
                      <span className="text-[#a8a1b5] truncate">
                        Aparência: <strong className="text-[#24cc8f]">{formatPetName(stable.cosmeticPet)}</strong>
                      </span>
                      <button
                        type="button"
                        onClick={() => onToggleCosmeticPet(undefined, !stable.useCosmeticPet)}
                        className={`px-2 py-0.5 rounded text-[10px] font-condensed font-bold cursor-pointer ${
                          stable.useCosmeticPet
                            ? 'bg-[#24cc8f] text-[#1a181d]'
                            : 'bg-[#2c2240] text-[#d6c7ff]'
                        }`}
                      >
                        {stable.useCosmeticPet ? 'Cosmético ON' : 'Cosmético OFF'}
                      </button>
                    </div>
                  )}
                </div>

                {/* Incubadora v3.3 */}
                <div className="lg:col-span-7 bg-[#23202a] border border-[#432874] rounded-md p-4 flex flex-col justify-between gap-3">
                  <div>
                    <h3 className="font-condensed font-bold text-sm uppercase tracking-wider text-white mb-1">
                      Incubadora de Mascotes (100% Anti-Duplicata)
                    </h3>
                    <p className="text-[11px] text-[#a8a1b5]">
                      45% Comum · 30% Incomum · 16% Raro · 7,5% Épico · 1,5% Lendário. O vínculo evolui de graça com Estudos, Questões, Treinos, Cárdio e Bosses!
                    </p>
                  </div>

                  <div className="grid grid-cols-2 gap-3">
                    <div className="bg-[#1a181d] border border-[#3a3447] rounded-md p-2.5 flex items-center gap-3">
                      <img
                        src="/sprites/Pet_Egg_Wolf.png"
                        alt="Ovo"
                        className="w-10 h-10 object-contain [image-rendering:pixelated] shrink-0"
                      />
                      <div>
                        <div className="text-base font-condensed font-bold text-white tabular-nums">{stable.eggs}</div>
                        <div className="text-[11px] font-condensed text-[#a8a1b5]">Ovos</div>
                      </div>
                    </div>

                    <div className="bg-[#1a181d] border border-[#3a3447] rounded-md p-2.5 flex items-center gap-3">
                      <img
                        src="/sprites/Pet_HatchingPotion_Base.png"
                        alt="Poção de Chocar"
                        className="w-10 h-10 object-contain [image-rendering:pixelated] shrink-0"
                      />
                      <div>
                        <div className="text-base font-condensed font-bold text-[#925cf3] tabular-nums">{stable.potions}</div>
                        <div className="text-[11px] font-condensed text-[#a8a1b5]">Poções de Chocar</div>
                      </div>
                    </div>
                  </div>

                  {/* Contadores de Pity (45 Épico+ / 120 Lendário) */}
                  <div className="grid grid-cols-2 gap-2 bg-[#1a181d] border border-[#3a3447] rounded-md p-2.5 text-[11px]">
                    <div>
                      <div className="flex justify-between text-[#c084fc] font-condensed font-bold mb-1">
                        <span>Pity Épico+</span>
                        <span>{stable.pityEpic ?? 0} / {PET_PITY_EPIC_THRESHOLD}</span>
                      </div>
                      <div className="h-1.5 rounded-full bg-[#2a2535] overflow-hidden">
                        <div
                          className="h-full bg-purple-400"
                          style={{ width: `${Math.min(100, Math.round(((stable.pityEpic ?? 0) / PET_PITY_EPIC_THRESHOLD) * 100))}%` }}
                        />
                      </div>
                    </div>
                    <div>
                      <div className="flex justify-between text-amber-300 font-condensed font-bold mb-1">
                        <span>
                          Pity Lendário {(stable.pityLegendary ?? 0) >= PET_PITY_LEGENDARY_SOFT - 1 ? '(Soft Pity!)' : ''}
                        </span>
                        <span>{stable.pityLegendary ?? 0} / {PET_PITY_LEGENDARY_HARD}</span>
                      </div>
                      <div className="h-1.5 rounded-full bg-[#2a2535] overflow-hidden">
                        <div
                          className="h-full bg-amber-400"
                          style={{ width: `${Math.min(100, Math.round(((stable.pityLegendary ?? 0) / PET_PITY_LEGENDARY_HARD) * 100))}%` }}
                        />
                      </div>
                    </div>
                  </div>

                  <div className="grid grid-cols-3 gap-2">
                    {[1, 5, 10].map((batch) => {
                      const enabled = canHatch && maxBatchHatch >= batch;
                      return (
                        <button
                          key={batch}
                          disabled={!enabled}
                          onClick={async () => {
                            const res = await onHatchEgg(batch);
                            if (res && res.length > 0) setLastHatched(res);
                          }}
                          className={`py-2.5 px-2 rounded-md font-condensed font-bold text-xs uppercase tracking-wider transition shadow-md ${
                            enabled
                              ? 'bg-[#24cc8f] hover:brightness-110 text-[#1a181d] cursor-pointer'
                              : 'bg-[#1a181d] text-[#6e677d] border border-[#3a3447] cursor-not-allowed'
                          }`}
                        >
                          Chocar {batch}x
                        </button>
                      );
                    })}
                  </div>

                  {lastHatched.length > 0 && (
                    <div className="bg-[#1a181d] border border-[#24cc8f]/50 rounded-md p-2.5 space-y-1.5">
                      <div className="flex items-center justify-between text-[11px] font-condensed font-bold text-[#24cc8f]">
                        <span>Recém-chocados ({lastHatched.length})</span>
                        <button
                          type="button"
                          onClick={() => setLastHatched([])}
                          className="text-[#8a8299] hover:text-white cursor-pointer"
                        >
                          Fechar
                        </button>
                      </div>
                      <div className="flex flex-wrap gap-2">
                        {lastHatched.map((h) => (
                          <div key={h.petId} className="flex items-center gap-2 bg-[#23202a] border border-[#3a3447] rounded px-2 py-1 text-[11px]">
                            <img src={getPetSpritePath(h.petId)} alt={h.petName} className="w-7 h-7 object-contain [image-rendering:pixelated]" />
                            <div>
                              <div className="font-bold text-white">{h.petName}</div>
                              <div className="flex gap-1.5 mt-0.5">
                                <button
                                  type="button"
                                  onClick={() => onTogglePet(h.petId)}
                                  className="text-[10px] text-[#925cf3] hover:underline font-bold cursor-pointer"
                                >
                                  Equipar Combate
                                </button>
                                {onToggleCosmeticPet && (
                                  <button
                                    type="button"
                                    onClick={() => onToggleCosmeticPet(h.petId, true)}
                                    className="text-[10px] text-[#24cc8f] hover:underline font-bold cursor-pointer"
                                  >
                                    Aparência
                                  </button>
                                )}
                              </div>
                            </div>
                          </div>
                        ))}
                      </div>
                    </div>
                  )}
                </div>
              </div>

              {/* Barra de Filtro por Coleção, Raridade, Espécie e Cor */}
              <div className="bg-[#23202a] border border-[#3a3447] rounded-md p-3 space-y-2.5">
                <div className="flex flex-col lg:flex-row lg:items-center justify-between gap-2.5">
                  <div className="flex flex-wrap items-center gap-1.5">
                    {(
                      [
                        { id: 'owned', label: `Meus Mascotes (${ownedPetIds.length})` },
                        { id: 'favorites', label: `★ Favoritos (${Object.keys(stable.favorites ?? {}).length})` },
                        { id: 'all', label: `Todos (${ALL_PET_IDS.length})` },
                        { id: 'legendary', label: `Lendários (${specialPetsCount})` },
                      ] as const
                    ).map((cat) => (
                      <button
                        key={cat.id}
                        onClick={() => {
                          setPetCategoryFilter(cat.id);
                          setPetVisibleLimit(PAGE_SIZE);
                        }}
                        className={`px-2.5 py-1.5 rounded text-xs font-condensed font-bold transition cursor-pointer ${
                          petCategoryFilter === cat.id
                            ? 'bg-[#6133b4] text-white'
                            : 'bg-[#1a181d] text-[#a8a1b5] hover:text-white'
                        }`}
                      >
                        {cat.label}
                      </button>
                    ))}
                  </div>

                  <div className="relative w-full lg:w-64">
                    <Search className="w-3.5 h-3.5 text-[#8a8299] absolute left-3 top-1/2 -translate-y-1/2" />
                    <input
                      type="text"
                      value={petSearch}
                      onChange={(e) => {
                        setPetSearch(e.target.value);
                        setPetVisibleLimit(PAGE_SIZE);
                      }}
                      placeholder="Buscar mascote, cor ou espécie..."
                      className="w-full bg-[#1a181d] border border-[#3a3447] rounded pl-8 pr-3 py-1.5 text-xs text-white placeholder-[#6e677d] focus:outline-none focus:border-[#925cf3]"
                    />
                  </div>
                </div>

                {/* Seletores Combináveis */}
                <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-12 gap-2 pt-2 border-t border-[#3a3447]/60 items-center">
                  <div className="lg:col-span-3">
                    <select
                      value={petRarityFilter}
                      onChange={(e) => {
                        setPetRarityFilter(e.target.value as 'all' | PetRarity);
                        setPetVisibleLimit(PAGE_SIZE);
                      }}
                      className="w-full bg-[#1a181d] border border-[#3a3447] rounded px-2.5 py-1.5 text-xs text-white focus:outline-none focus:border-[#925cf3]"
                    >
                      <option value="all">Raridade: Todas</option>
                      {PET_RARITY_ORDER.map((r) => (
                        <option key={r} value={r}>
                          {RARITY_META[r].label}
                        </option>
                      ))}
                    </select>
                  </div>

                  <div className="lg:col-span-3">
                    <select
                      value={petSortMode}
                      onChange={(e) => setPetSortMode(e.target.value as 'rarity-desc' | 'level-desc' | 'name-asc')}
                      className="w-full bg-[#1a181d] border border-[#3a3447] rounded px-2.5 py-1.5 text-xs text-white focus:outline-none focus:border-[#925cf3]"
                    >
                      <option value="rarity-desc">Ordenar: Maior Raridade</option>
                      <option value="level-desc">Ordenar: Maior Vínculo</option>
                      <option value="name-asc">Ordenar: A-Z</option>
                    </select>
                  </div>

                  <div className="lg:col-span-3">
                    <select
                      value={petSpeciesFilter}
                      onChange={(e) => {
                        setPetSpeciesFilter(e.target.value);
                        if (e.target.value !== 'all' && petCategoryFilter === 'owned') {
                          setPetCategoryFilter('all');
                        }
                        setPetVisibleLimit(PAGE_SIZE);
                      }}
                      className="w-full bg-[#1a181d] border border-[#3a3447] rounded px-2.5 py-1.5 text-xs text-white focus:outline-none focus:border-[#925cf3]"
                    >
                      <option value="all">Espécie: Todas ({PET_SPECIES_LIST.length})</option>
                      {PET_SPECIES_LIST.map((sp) => {
                        const c = petSpeciesCounts.get(sp) ?? { owned: 0, total: 0 };
                        return (
                          <option key={sp} value={sp}>
                            {getSpeciesLabelPt(sp)} ({c.owned}/{c.total})
                          </option>
                        );
                      })}
                    </select>
                  </div>

                  <div className="lg:col-span-3">
                    <select
                      value={petPotionFilter}
                      onChange={(e) => {
                        setPetPotionFilter(e.target.value);
                        if (e.target.value !== 'all' && petCategoryFilter === 'owned') {
                          setPetCategoryFilter('all');
                        }
                        setPetVisibleLimit(PAGE_SIZE);
                      }}
                      className="w-full bg-[#1a181d] border border-[#3a3447] rounded px-2.5 py-1.5 text-xs text-white focus:outline-none focus:border-[#925cf3]"
                    >
                      <option value="all">Cor: Todas ({PET_POTIONS_LIST.length})</option>
                      {PET_POTIONS_LIST.map((po) => {
                        const c = petPotionCounts.get(po) ?? { owned: 0, total: 0 };
                        return (
                          <option key={po} value={po}>
                            {getPotionLabelPt(po)} ({c.owned}/{c.total})
                          </option>
                        );
                      })}
                    </select>
                  </div>
                </div>
              </div>

              {/* Grid de Mascotes */}
              <div>
                <div className="flex items-center justify-between mb-2.5">
                  <h3 className="text-xs font-condensed font-bold uppercase tracking-wider text-[#d6c7ff]">
                    Mascotes ({ownedPetIds.length} / {ALL_PET_IDS.length})
                  </h3>
                  <span className="text-[11px] text-[#a8a1b5]">
                    Exibindo {visiblePetEntries.length} de {filteredPetEntries.length}
                  </span>
                </div>
                {visiblePetEntries.length === 0 ? (
                  <div className="bg-[#23202a] border border-[#3a3447] rounded-md py-8 text-center text-xs text-[#8a8299]">
                    Você ainda não chocou nenhum mascote (ou nenhum corresponde à busca).
                  </div>
                ) : (
                  <>
                    <div className="grid grid-cols-2 sm:grid-cols-3 md:grid-cols-4 lg:grid-cols-6 gap-2.5">
                      {visiblePetEntries.map((pet) => {
                        const isOwned = stable.pets[pet.id] !== undefined;
                        const isEquipped = stable.equippedPet === pet.id;
                        const isCosmetic = stable.useCosmeticPet && stable.cosmeticPet === pet.id;
                        const isFav = Boolean(stable.favorites?.[pet.id]);
                        const rMeta = RARITY_META[pet.rarity];
                        const computed = computePetStats(pet.id, stable.petBondXp?.[pet.id] ?? 0);
                        return (
                          <div
                            key={pet.id}
                            className={`rounded-md border p-2.5 flex flex-col justify-between transition relative ${
                              isEquipped
                                ? 'bg-[#2c2240] border-[#925cf3] ring-1 ring-[#925cf3]/60 shadow-md'
                                : isOwned
                                  ? `bg-[#23202a] ${rMeta.cardBorderClass}`
                                  : 'bg-[#1a181d]/60 border-[#2c2836] opacity-65'
                            }`}
                          >
                            {isOwned && onToggleFavoritePet && (
                              <button
                                type="button"
                                onClick={() => onToggleFavoritePet(pet.id)}
                                title={isFav ? 'Remover dos Favoritos' : 'Favoritar'}
                                className={`absolute top-1.5 right-1.5 text-xs cursor-pointer ${
                                  isFav ? 'text-amber-400' : 'text-[#6e677d] hover:text-amber-300'
                                }`}
                              >
                                ★
                              </button>
                            )}

                            <div className="flex flex-col items-center text-center">
                              <div className="w-14 h-14 rounded bg-[#1a181d] border border-[#3a3447] flex items-center justify-center mb-1.5">
                                <img
                                  src={getPetSpritePath(pet.id)}
                                  alt={pet.name}
                                  loading="lazy"
                                  className={`w-12 h-12 object-contain [image-rendering:pixelated] ${
                                    isOwned ? '' : 'brightness-0 opacity-30'
                                  }`}
                                />
                              </div>
                              <span className={`text-[9px] font-condensed font-bold px-1.5 py-0.2 rounded border mb-1 ${rMeta.badgeClass}`}>
                                {rMeta.label} {isOwned && computed ? `· Nv.${computed.level}` : ''}
                              </span>
                              <p className="text-[11px] font-condensed font-bold text-white line-clamp-2">
                                {pet.name}
                              </p>

                              {computed && (
                                <div className="text-[10px] text-[#a8a1b5] mt-1 leading-tight">
                                  <div className="text-[#d6c7ff] font-bold">
                                    {Object.entries(computed.attrs)
                                      .filter(([, v]) => v > 0)
                                      .map(([k, v]) => `+${v} ${k.toUpperCase()}`)
                                      .join(' ')}
                                  </div>
                                  {computed.bonusType && computed.bonusPct > 0 && (
                                    <div className="text-[#24cc8f]">
                                      +{computed.bonusPct}% {PET_BONUS_LABELS[computed.bonusType]}
                                    </div>
                                  )}
                                  {computed.passive && (
                                    <div className="text-amber-300 font-bold mt-0.5 truncate max-w-[140px]" title={computed.passive.summary}>
                                      ★ {computed.passive.name}
                                    </div>
                                  )}
                                </div>
                              )}
                            </div>

                            {isOwned && (
                              <div className="mt-2 pt-2 border-t border-[#3a3447] flex flex-col gap-1 text-[10px] font-condensed font-bold">
                                <button
                                  onClick={() => onTogglePet(pet.id)}
                                  className={`w-full py-1 rounded transition cursor-pointer ${
                                    isEquipped
                                      ? 'bg-[#925cf3] text-white'
                                      : 'bg-[#1a181d] hover:bg-[#36205d] text-[#d6c7ff]'
                                  }`}
                                >
                                  {isEquipped ? '✓ Combate' : 'Equipar'}
                                </button>
                                {onToggleCosmeticPet && (
                                  <button
                                    type="button"
                                    onClick={() => onToggleCosmeticPet(pet.id, !isCosmetic)}
                                    className={`w-full py-1 rounded transition cursor-pointer ${
                                      isCosmetic
                                        ? 'bg-[#24cc8f] text-[#1a181d]'
                                        : 'bg-[#1a181d] hover:bg-[#233a32] text-[#8fd9be]'
                                    }`}
                                  >
                                    {isCosmetic ? '✓ Aparência' : 'Aparência'}
                                  </button>
                                )}
                              </div>
                            )}
                          </div>
                        );
                      })}
                    </div>

                    {visiblePetEntries.length < filteredPetEntries.length && (
                      <div className="mt-4 flex justify-center">
                        <button
                          onClick={() => setPetVisibleLimit((v) => v + PAGE_SIZE)}
                          className="px-5 py-2.5 rounded-md bg-[#36205d] hover:bg-[#4f2a93] border border-[#6133b4] text-white text-xs font-condensed font-bold uppercase tracking-wider transition"
                        >
                          Carregar mais ({filteredPetEntries.length - visiblePetEntries.length} restantes)
                        </button>
                      </div>
                    )}
                  </>
                )}
              </div>
            </div>
          )}

          {/* Sub-aba 3: APARÊNCIA & CENÁRIOS */}
          {invTab === 'appearance' && (
            <div className="grid grid-cols-1 lg:grid-cols-12 gap-5">
              {/* Coluna Esquerda: Palco Preview Ao Vivo Showcase 400x245 (Fixo ao rolar) */}
              <div className="lg:col-span-5 bg-[#23202a] border border-[#3a3447] rounded-md p-4 sm:p-5 flex flex-col items-center text-center h-fit lg:sticky lg:top-4">
                <CharacterAvatar
                  appearance={appearance}
                  equipped={equipped}
                  costume={costume}
                  useCostume={useCostume}
                  petId={getDisplayedPetId(stable)}
                  size="showcase"
                  variant="diorama"
                  className="border-2 border-[#925cf3] shadow-2xl"
                />
              </div>

              {/* Coluna Direita: Seletores Visuais Completos do Habitica */}
              <div className="lg:col-span-7 bg-[#23202a] border border-[#3a3447] rounded-md p-4 space-y-6 text-xs sm:text-sm">
                {/* 1. Fundos de Cenário (404 Cenários + Sem Fundo) */}
                <div>
                  <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-2 mb-2.5">
                    <p className="font-condensed font-bold uppercase tracking-wider text-[#d6c7ff]">
                      Fundos de Cenário ({filteredBackgrounds.length} de {BACKGROUND_OPTIONS.length})
                    </p>
                    <div className="relative w-full sm:w-64">
                      <Search className="w-3.5 h-3.5 text-[#8a8299] absolute left-3 top-1/2 -translate-y-1/2" />
                      <input
                        type="text"
                        value={bgSearch}
                        onChange={(e) => {
                          setBgSearch(e.target.value);
                          setBgVisibleLimit(24);
                        }}
                        placeholder="Buscar cenário (ex: Praia, Castelo)..."
                        className="w-full bg-[#1a181d] border border-[#3a3447] rounded pl-8 pr-3 py-1.5 text-xs text-white placeholder-[#6e677d] focus:outline-none focus:border-[#925cf3]"
                      />
                    </div>
                  </div>
                  <div className="grid grid-cols-2 sm:grid-cols-3 md:grid-cols-4 gap-2">
                    {visibleBackgrounds.map((bg) => {
                      const active = (appearance.background ?? 'none') === bg.id;
                      return (
                        <button
                          key={bg.id}
                          title={bg.notes || bg.label}
                          onClick={() =>
                            onChangeAppearance({ ...appearance, background: bg.id })
                          }
                          className={`p-1.5 rounded-md border text-left transition flex items-center gap-2 ${
                            active
                              ? 'border-[#925cf3] bg-[#36205d]/70 text-white'
                              : 'border-[#3a3447] bg-[#1a181d] text-[#a8a1b5] hover:text-white'
                          }`}
                        >
                          <div className="w-9 h-9 rounded overflow-hidden bg-[#271b3d] border border-[#432874] shrink-0">
                            {bg.id !== 'none' && (
                              <img
                                src={getAppearanceSpritePath(`background_${bg.id}.png`)}
                                alt={bg.label}
                                loading="lazy"
                                className="w-full h-full object-cover [image-rendering:pixelated]"
                              />
                            )}
                          </div>
                          <span className="text-xs font-condensed font-bold truncate">
                            {bg.label}
                          </span>
                        </button>
                      );
                    })}
                  </div>
                  {visibleBackgrounds.length < filteredBackgrounds.length && (
                    <div className="mt-3 flex justify-center">
                      <button
                        onClick={() => setBgVisibleLimit((v) => v + 24)}
                        className="px-4 py-1.5 rounded bg-[#36205d] hover:bg-[#4f2a93] border border-[#6133b4] text-white text-xs font-condensed font-bold uppercase tracking-wider transition"
                      >
                        Carregar mais cenários ({filteredBackgrounds.length - visibleBackgrounds.length} restantes)
                      </button>
                    </div>
                  )}
                </div>

                {/* 2. Peles (62 Peles com filtro por coleção) */}
                <div>
                  <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-2 mb-2">
                    <p className="font-condensed font-bold uppercase tracking-wider text-[#d6c7ff]">
                      Cor e Textura de Pele ({SKIN_OPTIONS.length})
                    </p>
                    <div className="flex flex-wrap gap-1">
                      {(
                        [
                          { id: 'all', label: 'Todas (62)' },
                          { id: 'padrao', label: 'Padrão' },
                          { id: 'arcoiris', label: 'Arco-Íris' },
                          { id: 'pastel', label: 'Pastel' },
                          { id: 'animais', label: 'Animais' },
                          { id: 'sobrenatural', label: 'Sobrenatural' },
                          { id: 'aquatica', label: 'Aquática' },
                          { id: 'inverno', label: 'Inverno' },
                        ] as const
                      ).map((grp) => (
                        <button
                          key={grp.id}
                          onClick={() => setSkinGroupFilter(grp.id)}
                          className={`px-2 py-1 rounded text-[11px] font-condensed font-bold transition ${
                            skinGroupFilter === grp.id
                              ? 'bg-[#6133b4] text-white'
                              : 'bg-[#1a181d] text-[#a8a1b5] hover:text-white'
                          }`}
                        >
                          {grp.label}
                        </button>
                      ))}
                    </div>
                  </div>
                  <div className="flex flex-wrap gap-1.5">
                    {filteredSkins.map((s) => (
                      <button
                        key={s.id}
                        onClick={() => onChangeAppearance({ ...appearance, skin: s.id })}
                        className={`px-2.5 py-1.5 rounded-md border flex items-center gap-2 text-xs font-condensed font-bold transition ${
                          appearance.skin === s.id
                            ? 'border-[#925cf3] bg-[#36205d]/70 text-white'
                            : 'border-[#3a3447] bg-[#1a181d] text-[#a8a1b5] hover:text-white'
                        }`}
                      >
                        <span
                          className="w-4 h-4 rounded-full border border-white/25 shrink-0"
                          style={{ backgroundColor: s.hex }}
                        />
                        <span>{s.label}</span>
                      </button>
                    ))}
                  </div>
                </div>

                {/* 3. Corpo & 17 Camisas */}
                <div className="space-y-4">
                  <div>
                    <p className="font-condensed font-bold uppercase tracking-wider text-[#d6c7ff] mb-2">
                      Tipo de Corpo
                    </p>
                    <div className="flex gap-2 max-w-sm">
                      {[
                        { id: 'broad', label: 'Largo (Broad)' },
                        { id: 'slim', label: 'Fino (Slim)' },
                      ].map((b) => (
                        <button
                          key={b.id}
                          onClick={() =>
                            onChangeAppearance({
                              ...appearance,
                              bodySize: b.id as CharacterAppearance['bodySize'],
                            })
                          }
                          className={`flex-1 py-2 rounded-md border text-xs font-condensed font-bold ${
                            appearance.bodySize === b.id
                              ? 'border-[#925cf3] bg-[#36205d]/70 text-white'
                              : 'border-[#3a3447] bg-[#1a181d] text-[#a8a1b5]'
                          }`}
                        >
                          {b.label}
                        </button>
                      ))}
                    </div>
                  </div>

                  <div>
                    <p className="font-condensed font-bold uppercase tracking-wider text-[#d6c7ff] mb-2">
                      Camisa ({SHIRT_OPTIONS.length})
                    </p>
                    <div className="flex flex-wrap gap-1.5">
                      {SHIRT_OPTIONS.map((sh) => (
                        <button
                          key={sh.id}
                          onClick={() =>
                            onChangeAppearance({ ...appearance, shirt: sh.id })
                          }
                          className={`px-2.5 py-1.5 rounded-md border text-xs font-condensed font-bold transition ${
                            appearance.shirt === sh.id
                              ? 'border-[#925cf3] bg-[#36205d]/70 text-white'
                              : 'border-[#3a3447] bg-[#1a181d] text-[#a8a1b5] hover:text-white'
                          }`}
                        >
                          {sh.label}
                        </button>
                      ))}
                    </div>
                  </div>
                </div>

                {/* 4. Base de Cabelo (21), Franja (5) e Cor do Cabelo (45) */}
                <div className="space-y-4">
                  <div>
                    <p className="font-condensed font-bold uppercase tracking-wider text-[#d6c7ff] mb-2">
                      Base de Cabelo ({HAIR_BASE_OPTIONS.length})
                    </p>
                    <div className="flex flex-wrap gap-1.5">
                      {HAIR_BASE_OPTIONS.map((hb) => (
                        <button
                          key={hb.id}
                          onClick={() =>
                            onChangeAppearance({ ...appearance, hairStyle: hb.id })
                          }
                          className={`px-2.5 py-1.5 rounded-md border text-xs font-condensed font-bold transition ${
                            appearance.hairStyle === hb.id
                              ? 'border-[#925cf3] bg-[#36205d]/70 text-white'
                              : 'border-[#3a3447] bg-[#1a181d] text-[#a8a1b5] hover:text-white'
                          }`}
                        >
                          {hb.label}
                        </button>
                      ))}
                    </div>
                  </div>

                  <div>
                    <p className="font-condensed font-bold uppercase tracking-wider text-[#d6c7ff] mb-2">
                      Franja ({HAIR_BANGS_OPTIONS.length})
                    </p>
                    <div className="flex flex-wrap gap-1.5">
                      {HAIR_BANGS_OPTIONS.map((fb) => (
                        <button
                          key={fb.id}
                          onClick={() =>
                            onChangeAppearance({ ...appearance, hairBangs: fb.id })
                          }
                          className={`px-3 py-1.5 rounded-md border text-xs font-condensed font-bold transition ${
                            appearance.hairBangs === fb.id
                              ? 'border-[#925cf3] bg-[#36205d]/70 text-white'
                              : 'border-[#3a3447] bg-[#1a181d] text-[#a8a1b5] hover:text-white'
                          }`}
                        >
                          {fb.label}
                        </button>
                      ))}
                    </div>
                  </div>

                  <div>
                    <p className="font-condensed font-bold uppercase tracking-wider text-[#d6c7ff] mb-2">
                      Cor do Cabelo / Barba ({HAIR_COLORS.length})
                    </p>
                    <div className="flex flex-wrap gap-1.5">
                      {HAIR_COLORS.map((hc) => (
                        <button
                          key={hc.id}
                          onClick={() =>
                            onChangeAppearance({ ...appearance, hairColor: hc.id })
                          }
                          title={hc.label}
                          className={`px-2 py-1 rounded-md border flex items-center gap-1.5 text-[11px] font-condensed font-bold transition ${
                            appearance.hairColor === hc.id
                              ? 'border-[#925cf3] bg-[#36205d]/70 text-white'
                              : 'border-[#3a3447] bg-[#1a181d] text-[#a8a1b5] hover:text-white'
                          }`}
                        >
                          <span
                            className="w-3.5 h-3.5 rounded-full border border-white/25 shrink-0"
                            style={{ backgroundColor: hc.hex }}
                          />
                          <span>{hc.label}</span>
                        </button>
                      ))}
                    </div>
                  </div>

                  {/* 5. Flores de Cabelo & Brincos (17) */}
                  <div>
                    <p className="font-condensed font-bold uppercase tracking-wider text-[#d6c7ff] mb-2">
                      Flores de Cabelo & Brincos ({HAIR_FLOWER_OPTIONS.length})
                    </p>
                    <div className="flex flex-wrap gap-1.5">
                      {HAIR_FLOWER_OPTIONS.map((fl) => (
                        <button
                          key={fl.id}
                          onClick={() =>
                            onChangeAppearance({ ...appearance, hairFlower: fl.id })
                          }
                          className={`px-2.5 py-1.5 rounded-md border text-xs font-condensed font-bold transition ${
                            (appearance.hairFlower ?? 0) === fl.id
                              ? 'border-[#925cf3] bg-[#36205d]/70 text-white'
                              : 'border-[#3a3447] bg-[#1a181d] text-[#a8a1b5] hover:text-white'
                          }`}
                        >
                          {fl.label}
                        </button>
                      ))}
                    </div>
                  </div>
                </div>

                {/* 6. Barba e Bigode */}
                <div className="grid grid-cols-1 sm:grid-cols-2 gap-4">
                  <div>
                    <p className="font-condensed font-bold uppercase tracking-wider text-[#d6c7ff] mb-2">
                      Barba
                    </p>
                    <div className="flex gap-1.5">
                      {[0, 1, 2, 3].map((n) => (
                        <button
                          key={n}
                          onClick={() => onChangeAppearance({ ...appearance, hairBeard: n })}
                          className={`flex-1 py-1.5 rounded border text-xs font-condensed font-bold ${
                            (appearance.hairBeard ?? 0) === n
                              ? 'border-[#925cf3] bg-[#36205d]/70 text-white'
                              : 'border-[#3a3447] bg-[#1a181d] text-[#a8a1b5]'
                          }`}
                        >
                          {n === 0 ? 'Sem Barba' : `Estilo ${n}`}
                        </button>
                      ))}
                    </div>
                  </div>

                  <div>
                    <p className="font-condensed font-bold uppercase tracking-wider text-[#d6c7ff] mb-2">
                      Bigode
                    </p>
                    <div className="flex gap-1.5">
                      {[0, 1, 2].map((n) => (
                        <button
                          key={n}
                          onClick={() =>
                            onChangeAppearance({ ...appearance, hairMustache: n })
                          }
                          className={`flex-1 py-1.5 rounded border text-xs font-condensed font-bold ${
                            (appearance.hairMustache ?? 0) === n
                              ? 'border-[#925cf3] bg-[#36205d]/70 text-white'
                              : 'border-[#3a3447] bg-[#1a181d] text-[#a8a1b5]'
                          }`}
                        >
                          {n === 0 ? 'Sem Bigode' : `Estilo ${n}`}
                        </button>
                      ))}
                    </div>
                  </div>
                </div>
              </div>
            </div>
          )}
        </div>
      )}

      {/* ================================================================= */}
      {/* MODO 2: LOJAS DE PÁGINA INTEIRA ESTILO MERCADO DO HABITICA        */}
      {/* ================================================================= */}
      {mode === 'shop' && (
        <div className="grid grid-cols-1 lg:grid-cols-12 gap-5">
          {/* Coluna Lateral Esquerda: Filtros do Mercado + Venda Rápida */}
          <aside className="lg:col-span-3 space-y-4">
            <div className="bg-[#23202a] border border-[#3a3447] rounded-md p-4 space-y-3">
              <div className="flex items-center justify-between">
                <span className="text-xs font-condensed font-bold uppercase tracking-wider text-[#d6c7ff]">
                  Seu Ouro
                </span>
                <span className="flex items-center gap-1 text-base font-condensed font-bold text-[#ffbe5d]">
                  <Coins className="w-4 h-4" />
                  {gold} GP
                </span>
              </div>

              <div className="relative">
                <Search className="w-3.5 h-3.5 text-[#8a8299] absolute left-3 top-1/2 -translate-y-1/2" />
                <input
                  type="text"
                  value={searchQuery}
                  onChange={(e) => {
                    setSearchQuery(e.target.value);
                    setVisibleLimit(PAGE_SIZE);
                  }}
                  placeholder="Buscar na loja..."
                  className="w-full bg-[#1a181d] border border-[#3a3447] rounded pl-8 pr-3 py-1.5 text-xs text-white placeholder-[#6e677d] focus:outline-none focus:border-[#925cf3]"
                />
              </div>

              <div>
                <p className="text-[11px] font-condensed font-bold uppercase tracking-wider text-[#a8a1b5] mb-1.5">
                  Coleção do Habitica
                </p>
                <div className="flex flex-col gap-1">
                  {CATEGORY_OPTIONS.map((cat) => {
                    const availableCount = EQUIPMENT_CATALOG.filter((it) => {
                      if (inventory.includes(it.id)) return false;
                      if (isDropOnlyRarity(getItemRarity(it))) return false;
                      if (shopFilter !== 'all' && it.heroClass !== shopFilter) return false;
                      return cat.id === 'all' || it.category === cat.id;
                    }).length;
                    return (
                      <button
                        key={cat.id}
                        onClick={() => {
                          setCategoryFilter(cat.id);
                          setVisibleLimit(PAGE_SIZE);
                        }}
                        className={`px-3 py-1.5 rounded text-left text-xs font-condensed font-bold transition ${
                          categoryFilter === cat.id
                            ? 'bg-[#6133b4] text-white'
                            : 'bg-[#1a181d] text-[#a8a1b5] hover:text-white'
                        }`}
                      >
                        {cat.label} ({availableCount})
                      </button>
                    );
                  })}
                </div>
              </div>

              {categoryFilter === 'seasonal' && (
                <div>
                  <p className="text-[11px] font-condensed font-bold uppercase tracking-wider text-[#a8a1b5] mb-1.5">
                    Estação (Grande Gala)
                  </p>
                  <div className="flex flex-wrap gap-1">
                    {SEASON_OPTIONS.map((se) => (
                      <button
                        key={se.id}
                        onClick={() => {
                          setSeasonFilter(se.id);
                          setVisibleLimit(PAGE_SIZE);
                        }}
                        className={`px-2 py-1 rounded text-[11px] font-condensed font-bold ${
                          seasonFilter === se.id
                            ? 'bg-[#6133b4] text-white'
                            : 'bg-[#1a181d] text-[#a8a1b5]'
                        }`}
                      >
                        {se.label}
                      </button>
                    ))}
                  </div>
                </div>
              )}

              <div>
                <p className="text-[11px] font-condensed font-bold uppercase tracking-wider text-[#a8a1b5] mb-1.5">
                  Filtro de Utilidade
                </p>
                <div className="flex flex-col gap-1">
                  {(
                    [
                      { id: 'all', label: 'Todos Disponíveis' },
                      { id: 'upgrades', label: 'Upgrades' },
                      { id: 'with-stats', label: 'Com atributos' },
                      { id: 'cosmetic', label: 'Visuais' },
                    ] as const
                  ).map((u) => (
                    <button
                      key={u.id}
                      onClick={() => {
                        setShopUtilityFilter(u.id);
                        setVisibleLimit(PAGE_SIZE);
                      }}
                      className={`px-3 py-1.5 rounded text-left text-xs font-condensed font-bold transition ${
                        shopUtilityFilter === u.id
                          ? 'bg-[#24cc8f]/20 border border-[#24cc8f]/60 text-[#24cc8f]'
                          : 'bg-[#1a181d] text-[#a8a1b5] hover:text-white'
                      }`}
                    >
                      {u.label}
                    </button>
                  ))}
                </div>
              </div>

              <div>
                <p className="text-[11px] font-condensed font-bold uppercase tracking-wider text-[#a8a1b5] mb-1.5">
                  Foco de Atributo
                </p>
                <div className="grid grid-cols-5 gap-1">
                  {(
                    [
                      { id: 'all', label: 'Todos' },
                      { id: 'str', label: 'STR' },
                      { id: 'int', label: 'INT' },
                      { id: 'con', label: 'CON' },
                      { id: 'per', label: 'PER' },
                    ] as const
                  ).map((st) => (
                    <button
                      key={st.id}
                      onClick={() => {
                        setShopStatFocus(st.id);
                        setVisibleLimit(PAGE_SIZE);
                      }}
                      className={`py-1 rounded text-[11px] font-condensed font-bold transition ${
                        shopStatFocus === st.id
                          ? 'bg-[#6133b4] text-white'
                          : 'bg-[#1a181d] text-[#a8a1b5] hover:text-white'
                      }`}
                    >
                      {st.label}
                    </button>
                  ))}
                </div>
              </div>

              <div>
                <p className="text-[11px] font-condensed font-bold uppercase tracking-wider text-[#a8a1b5] mb-1.5">
                  Filtrar por Slot
                </p>
                <div className="flex flex-wrap gap-1">
                  <button
                    onClick={() => {
                      setSlotFilter('all');
                      setVisibleLimit(PAGE_SIZE);
                    }}
                    className={`px-2 py-1 rounded text-[11px] font-condensed font-bold ${
                      slotFilter === 'all'
                        ? 'bg-[#6133b4] text-white'
                        : 'bg-[#1a181d] text-[#a8a1b5]'
                    }`}
                  >
                    Todos
                  </button>
                  {ALL_SLOTS.map((slot) => (
                    <button
                      key={slot}
                      onClick={() => {
                        setSlotFilter(slot);
                        setVisibleLimit(PAGE_SIZE);
                      }}
                      className={`px-2 py-1 rounded text-[11px] font-condensed font-bold ${
                        slotFilter === slot
                          ? 'bg-[#6133b4] text-white'
                          : 'bg-[#1a181d] text-[#a8a1b5]'
                      }`}
                    >
                      {SLOT_LABEL[slot]}
                    </button>
                  ))}
                </div>
              </div>

              <div>
                <p className="text-[11px] font-condensed font-bold uppercase tracking-wider text-[#a8a1b5] mb-1.5">
                  Raridade
                </p>
                <div className="flex flex-wrap gap-1">
                  {(
                    [
                      { id: 'all', label: 'Todas' },
                      { id: 'common', label: 'Comum' },
                      { id: 'uncommon', label: 'Incomum' },
                      { id: 'rare', label: 'Raro' },
                    ] as const
                  ).map((rar) => (
                    <button
                      key={rar.id}
                      onClick={() => {
                        setShopRarityFilter(rar.id);
                        setVisibleLimit(PAGE_SIZE);
                      }}
                      className={`px-2 py-1 rounded text-[11px] font-condensed font-bold ${
                        shopRarityFilter === rar.id
                          ? 'bg-[#6133b4] text-white'
                          : 'bg-[#1a181d] text-[#a8a1b5]'
                      }`}
                    >
                      {rar.label}
                    </button>
                  ))}
                </div>
                <p className="text-[10px] text-[#a8a1b5] mt-1.5">
                  Épicos e Lendários: exclusivos de Armoire, Roleta, Missões e Bosses.
                </p>
              </div>

              <div>
                <p className="text-[11px] font-condensed font-bold uppercase tracking-wider text-[#a8a1b5] mb-1.5">
                  Ordenar por
                </p>
                <select
                  value={sortMode}
                  onChange={(e) => setSortMode(e.target.value as ShopSortMode)}
                  className="w-full bg-[#1a181d] border border-[#3a3447] rounded px-2.5 py-1.5 text-xs text-white focus:outline-none focus:border-[#925cf3]"
                >
                  <option value="stats-desc">Maior Bônus Total</option>
                  <option value="str-desc">Maior STR</option>
                  <option value="int-desc">Maior INT</option>
                  <option value="con-desc">Maior CON</option>
                  <option value="per-desc">Maior PER</option>
                  <option value="price-asc">Menor Preço</option>
                  <option value="price-desc">Maior Preço</option>
                  <option value="name-asc">Nome (A-Z)</option>
                </select>
              </div>
            </div>

            {/* Venda de Ovos/Poções Excedentes */}
            <div className="bg-[#23202a] border border-[#3a3447] rounded-md p-4 space-y-2">
              <p className="text-xs font-condensed font-bold uppercase tracking-wider text-[#d6c7ff]">
                Mercado de Trocas (+5 GP)
              </p>
              <button
                disabled={stable.eggs <= 0}
                onClick={onSellEgg}
                className="w-full py-1.5 px-3 rounded bg-[#1a181d] hover:bg-[#2c2836] border border-[#3a3447] disabled:opacity-40 text-xs flex items-center justify-between"
              >
                <span>Vender 1 Ovo ({stable.eggs})</span>
                <span className="text-[#ffbe5d] font-bold">+5 GP</span>
              </button>
              <button
                disabled={stable.potions <= 0}
                onClick={onSellPotion}
                className="w-full py-1.5 px-3 rounded bg-[#1a181d] hover:bg-[#2c2836] border border-[#3a3447] disabled:opacity-40 text-xs flex items-center justify-between"
              >
                <span>Vender 1 Poção ({stable.potions})</span>
                <span className="text-[#ffbe5d] font-bold">+5 GP</span>
              </button>
            </div>
          </aside>

          {/* Coluna Principal Direita: Destaques + Grid de Equipamentos estilo Habitica Shop */}
          <div className="lg:col-span-9 space-y-5">
            {/* Destaques Fixos do Mercado (Tônico, Poção de Chocar, Armoire) */}
            <div>
              <h3 className="text-xs font-condensed font-bold text-[#d6c7ff] mb-2.5">
                Consumíveis e Armoire
              </h3>
              <div className="grid grid-cols-1 sm:grid-cols-2 xl:grid-cols-4 gap-3">
                {/* 1. Tônico de Estamina */}
                <div className="bg-[#23202a] border border-[#3a3447] rounded-md flex flex-col justify-between overflow-hidden">
                  <div className="p-3 flex flex-col items-center text-center">
                    <div className="w-16 h-16 rounded bg-[#1a181d] border border-[#3a3447] flex items-center justify-center mb-2">
                      <img
                        src="/sprites/shop_potion.png"
                        alt="Tônico de Estamina"
                        className="w-12 h-12 object-contain [image-rendering:pixelated]"
                      />
                    </div>
                    <p className="text-xs font-condensed font-bold text-white">
                      Tônico de Estamina
                    </p>
                    <p className="text-[11px] text-[#24cc8f] mt-0.5">+30 STA ({hp}/{maxHp})</p>
                  </div>
                  <button
                    disabled={gold < 15 || hp >= maxHp}
                    onClick={onBuyPotion}
                    className="w-full py-2 bg-[#ffbe5d]/20 hover:bg-[#ffbe5d]/30 disabled:bg-[#1a181d] disabled:text-[#6e677d] text-[#ffbe5d] border-t border-[#3a3447] font-condensed font-bold text-xs flex items-center justify-center gap-1 transition"
                  >
                    <Coins className="w-3.5 h-3.5" />
                    15 GP
                  </button>
                </div>

                {/* 2. Poção de Chocar */}
                <div className="bg-[#23202a] border border-[#3a3447] rounded-md flex flex-col justify-between overflow-hidden">
                  <div className="p-3 flex flex-col items-center text-center">
                    <div className="w-16 h-16 rounded bg-[#1a181d] border border-[#3a3447] flex items-center justify-center mb-2">
                      <img
                        src="/sprites/Pet_HatchingPotion_Base.png"
                        alt="Poção de Chocar"
                        className="w-12 h-12 object-contain [image-rendering:pixelated]"
                      />
                    </div>
                    <p className="text-xs font-condensed font-bold text-white">Poção de Chocar</p>
                    <p className="text-[11px] text-[#a8a1b5] mt-0.5">
                      Você tem: {stable.potions}
                    </p>
                  </div>
                  <div className="grid grid-cols-2 border-t border-[#3a3447]">
                    <button
                      disabled={gold < 25}
                      onClick={() => onBuyHatchPotion(1)}
                      className="py-2 bg-[#ffbe5d]/20 hover:bg-[#ffbe5d]/30 disabled:bg-[#1a181d] disabled:text-[#6e677d] text-[#ffbe5d] font-condensed font-bold text-xs flex items-center justify-center gap-1 transition"
                    >
                      <Coins className="w-3 h-3" />
                      1x (25)
                    </button>
                    <button
                      disabled={gold < 250}
                      onClick={() => onBuyHatchPotion(10)}
                      className="py-2 border-l border-[#3a3447] bg-[#ffbe5d]/20 hover:bg-[#ffbe5d]/30 disabled:bg-[#1a181d] disabled:text-[#6e677d] text-[#ffbe5d] font-condensed font-bold text-xs flex items-center justify-center gap-1 transition"
                    >
                      10x (250)
                    </button>
                  </div>
                </div>

                {/* 3. Armoire Encantado (Somente Equipamentos de Combate + Estábulo) */}
                {(() => {
                  const invSet = new Set(inventory);
                  const unownedCombat = EQUIPMENT_CATALOG.filter(
                    (it) => getStatSum(it.stats) > 0 && !invSet.has(it.id)
                  ).length;
                  const unownedCosmetic = EQUIPMENT_CATALOG.filter(
                    (it) => getStatSum(it.stats) === 0 && !invSet.has(it.id)
                  ).length;
                  return (
                    <>
                      <div className="bg-[#23202a] border border-[#925cf3]/50 rounded-md flex flex-col justify-between overflow-hidden">
                        <div className="p-3 flex flex-col items-center text-center">
                          <div className="w-16 h-16 rounded bg-[#271b3d] border border-[#6133b4] flex items-center justify-center mb-2">
                            <img
                              src="/sprites/shop_armoire.png"
                              alt="Armoire Encantado"
                              className="w-12 h-12 object-contain [image-rendering:pixelated]"
                            />
                          </div>
                          <p className="text-xs font-condensed font-bold text-white">
                            Armoire Encantado
                          </p>
                          <p className="text-[10px] text-[#d6c7ff] mt-0.5">
                            75% Combate (48/28/15/7/2%) · 25% Estábulo
                          </p>
                          <p className="text-[10px] font-condensed font-bold text-[#24cc8f] mt-0.5">
                            {unownedCombat > 0
                              ? `${unownedCombat} inéditos restantes`
                              : '✓ Pool de combate completo!'}
                          </p>
                        </div>
                        <div className="grid grid-cols-2 border-t border-[#3a3447]">
                          <button
                            disabled={gold < 40}
                            onClick={() => onBuyArmoire(1)}
                            className="py-2 bg-[#ffbe5d]/20 hover:bg-[#ffbe5d]/30 disabled:bg-[#1a181d] disabled:text-[#6e677d] text-[#ffbe5d] font-condensed font-bold text-xs flex items-center justify-center gap-1 transition cursor-pointer disabled:cursor-not-allowed"
                          >
                            <Coins className="w-3 h-3" />
                            1x (40)
                          </button>
                          <button
                            disabled={gold < 400}
                            onClick={() => onBuyArmoire(10)}
                            className="py-2 border-l border-[#3a3447] bg-[#ffbe5d]/20 hover:bg-[#ffbe5d]/30 disabled:bg-[#1a181d] disabled:text-[#6e677d] text-[#ffbe5d] font-condensed font-bold text-xs flex items-center justify-center gap-1 transition cursor-pointer disabled:cursor-not-allowed"
                          >
                            10x (400)
                          </button>
                        </div>
                      </div>

                      {/* 4. Baú Cosmético (20 GP — Visuais 0-stat inéditos) */}
                      <div className="bg-[#23202a] border border-pink-400/40 rounded-md flex flex-col justify-between overflow-hidden">
                        <div className="p-3 flex flex-col items-center text-center">
                          <div className="w-16 h-16 rounded bg-[#2a1829] border border-pink-500/40 flex items-center justify-center mb-2">
                            <Sparkles className="w-8 h-8 text-pink-300" />
                          </div>
                          <p className="text-xs font-condensed font-bold text-white">
                            Baú Cosmético
                          </p>
                          <p className="text-[10px] text-pink-200/90 mt-0.5">
                            100% Visual Cosmético inédito (0-stat)
                          </p>
                          <p className="text-[10px] font-condensed font-bold text-pink-300 mt-0.5">
                            {unownedCosmetic > 0
                              ? `${unownedCosmetic} visuais restantes`
                              : '✓ Todos visuais coletados!'}
                          </p>
                        </div>
                        <div className="grid grid-cols-2 border-t border-[#3a3447]">
                          <button
                            disabled={!onBuyCosmeticChest || unownedCosmetic <= 0 || gold < COSMETIC_CHEST_PRICE}
                            onClick={() => onBuyCosmeticChest?.(1)}
                            className="py-2 bg-pink-500/20 hover:bg-pink-500/30 disabled:bg-[#1a181d] disabled:text-[#6e677d] text-pink-200 font-condensed font-bold text-xs flex items-center justify-center gap-1 transition cursor-pointer disabled:cursor-not-allowed"
                          >
                            <Coins className="w-3 h-3" />
                            1x ({COSMETIC_CHEST_PRICE})
                          </button>
                          <button
                            disabled={
                              !onBuyCosmeticChest ||
                              unownedCosmetic <= 0 ||
                              gold < Math.min(10, unownedCosmetic) * COSMETIC_CHEST_PRICE
                            }
                            onClick={() => onBuyCosmeticChest?.(Math.min(10, unownedCosmetic))}
                            className="py-2 border-l border-[#3a3447] bg-pink-500/20 hover:bg-pink-500/30 disabled:bg-[#1a181d] disabled:text-[#6e677d] text-pink-200 font-condensed font-bold text-xs flex items-center justify-center gap-1 transition cursor-pointer disabled:cursor-not-allowed"
                          >
                            {Math.min(10, Math.max(1, unownedCosmetic))}x (
                            {Math.min(10, Math.max(1, unownedCosmetic)) * COSMETIC_CHEST_PRICE})
                          </button>
                        </div>
                      </div>
                    </>
                  );
                })()}
              </div>
            </div>

            {/* Grade de Equipamentos e Cosméticos à Venda */}
            <div>
              <div className="bg-[#23202a] border border-[#3a3447] rounded-md p-3 mb-3 flex flex-col md:flex-row md:items-center justify-between gap-2.5">
                <div>
                  <h3 className="text-xs font-condensed font-bold uppercase tracking-wider text-[#d6c7ff]">
                    Equipamentos & Cosméticos Disponíveis ({filteredShopItems.length})
                  </h3>
                  <span className="text-[11px] text-[#a8a1b5]">
                    Exibindo {visibleShopItems.length} de {filteredShopItems.length}
                  </span>
                </div>

                <div className="flex flex-wrap items-center gap-2">
                  <div className="flex items-center gap-1 bg-[#1a181d] border border-[#3a3447] rounded p-0.5 text-[11px] font-condensed font-bold">
                    <span className="px-1.5 text-[#a8a1b5]">Ao comprar:</span>
                    {(
                      [
                        { id: 'bag', label: 'Guardar' },
                        { id: 'equip', label: 'Equipar Batalha' },
                        { id: 'costume', label: 'Fantasia' },
                      ] as const
                    ).map((m) => (
                      <button
                        key={m.id}
                        onClick={() => setAfterBuyMode(m.id)}
                        className={`px-2 py-1 rounded transition ${
                          afterBuyMode === m.id
                            ? 'bg-[#6133b4] text-white'
                            : 'text-[#a8a1b5] hover:text-white'
                        }`}
                      >
                        {m.label}
                      </button>
                    ))}
                  </div>

                  {visibleShopItems.length > 0 && (
                    <button
                      disabled={gold < visibleShopTotalCost}
                      onClick={() => onBuyBatchItems(visibleShopItems, afterBuyMode)}
                      className="px-3 py-1.5 rounded bg-[#ffbe5d]/20 hover:bg-[#ffbe5d]/30 disabled:opacity-40 border border-[#ffbe5d]/50 text-[#ffbe5d] text-[11px] font-condensed font-bold flex items-center gap-1 transition"
                      title={
                        afterBuyMode === 'equip'
                          ? 'Compra todos os itens visíveis e já equipa'
                          : afterBuyMode === 'costume'
                            ? 'Compra todos os itens visíveis e veste como Fantasia'
                            : 'Compra todos os itens visíveis nesta página e guarda na mochila'
                      }
                    >
                      <Coins className="w-3.5 h-3.5" />
                      Comprar Página ({visibleShopItems.length} · {visibleShopTotalCost} GP)
                    </button>
                  )}
                </div>
              </div>

              <div className="grid grid-cols-2 sm:grid-cols-3 md:grid-cols-4 gap-3">
                {visibleShopItems.map((item) => {
                  const canAfford = gold >= item.price;
                  const delta = getEquippedDelta(item);
                  const rarity = getItemRarity(item);
                  const rarityMeta = RARITY_META[rarity];
                  const affTier = getItemAffinityTier(item, heroClass);
                  const effStats = getItemEffectiveStats(item, heroClass);
                  return (
                    <div
                      key={item.id}
                      title={`${rarityMeta.label}${item.notes ? ` · ${item.notes}` : ''}`}
                      style={
                        rarityMeta.glowShadow !== 'none'
                          ? { boxShadow: rarityMeta.glowShadow }
                          : undefined
                      }
                      className={`bg-[#23202a] border ${rarityMeta.cardBorderClass} hover:brightness-110 rounded-md flex flex-col justify-between overflow-hidden transition`}
                    >
                      <div className="p-3 flex flex-col items-center text-center">
                        <div className="w-full flex items-center justify-between gap-1 mb-1.5 text-[9px] font-condensed font-bold">
                          <span className="px-1.5 py-0.5 rounded bg-[#271b3d] text-[#d6c7ff] truncate">
                            {CLASS_LABEL[item.heroClass]}
                          </span>
                          {affTier === 'primary' && (
                            <span
                              className="px-1.5 py-0.5 rounded bg-[#24cc8f]/20 text-[#24cc8f] border border-[#24cc8f]/40 shrink-0"
                              title="Afinidade Primária de Classe: +50% de atributos"
                            >
                              +50% Prim.
                            </span>
                          )}
                          {affTier === 'secondary' && (
                            <span
                              className="px-1.5 py-0.5 rounded bg-cyan-500/20 text-cyan-300 border border-cyan-400/40 shrink-0"
                              title="Afinidade Secundária (Híbrida): +30% de atributos"
                            >
                              +30% Sec.
                            </span>
                          )}
                        </div>
                        <div
                          style={
                            rarityMeta.glowShadow !== 'none'
                              ? { boxShadow: rarityMeta.glowShadow }
                              : undefined
                          }
                          className={`relative w-20 h-20 rounded bg-[#1a181d] border ${rarityMeta.cardBorderClass} flex items-center justify-center mb-2`}
                        >
                          <img
                            src={getEquipmentShopIconPath(item.id)}
                            alt={item.name}
                            loading="lazy"
                            className="w-16 h-16 object-contain [image-rendering:pixelated]"
                          />
                          {item.twoHanded && (
                            <span className="absolute bottom-1 right-1 text-[8px] font-condensed font-bold px-1 rounded bg-rose-950/90 text-rose-300 border border-rose-500/40">
                              2 Mãos
                            </span>
                          )}
                        </div>
                        <p className="text-xs font-condensed font-bold text-white line-clamp-1">
                          {item.name}
                        </p>
                        <p className="text-[11px] text-[#24cc8f] font-condensed mt-0.5">
                          {formatStats(effStats)}
                        </p>
                        {delta !== 0 && (
                          <span
                            className={`text-[10px] font-condensed font-bold mt-0.5 ${
                              delta > 0 ? 'text-[#24cc8f]' : 'text-[#8a8299]'
                            }`}
                          >
                            {delta > 0 ? `▲ +${delta} vs atual` : `▼ ${delta} vs atual`}
                          </span>
                        )}
                        {item.notes && (
                          <p className="text-[10px] text-[#8a8299] line-clamp-2 mt-1">
                            {item.notes}
                          </p>
                        )}
                      </div>

                      <button
                        disabled={!canAfford}
                        onClick={() => onBuyItem(item, afterBuyMode)}
                        className={`w-full py-2 border-t border-[#3a3447] font-condensed font-bold text-xs flex items-center justify-center gap-1 transition ${
                          canAfford
                            ? 'bg-[#ffbe5d]/20 hover:bg-[#ffbe5d]/35 text-[#ffbe5d] cursor-pointer'
                            : 'bg-[#1a181d] text-[#6e677d] cursor-not-allowed'
                        }`}
                      >
                        <Coins className="w-3.5 h-3.5" />
                        <span>{item.price} GP</span>
                      </button>
                    </div>
                  );
                })}
              </div>

              {visibleShopItems.length < filteredShopItems.length && (
                <div className="mt-4 flex justify-center">
                  <button
                    onClick={() => setVisibleLimit((v) => v + PAGE_SIZE)}
                    className="px-5 py-2.5 rounded-md bg-[#36205d] hover:bg-[#4f2a93] border border-[#6133b4] text-white text-xs font-condensed font-bold uppercase tracking-wider transition"
                  >
                    Carregar mais ({filteredShopItems.length - visibleShopItems.length} restantes)
                  </button>
                </div>
              )}
            </div>
          </div>
        </div>
      )}
    </section>
  );
}
