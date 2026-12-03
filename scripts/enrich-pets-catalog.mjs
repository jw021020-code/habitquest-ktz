import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const catalogPath = path.join(__dirname, '../src/lib/game/pets-catalog.json');
const rawCatalog = JSON.parse(fs.readFileSync(catalogPath, 'utf8'));

// 19 espécies de quest Tier II (Incomum) -> 19 * 10 = 190
const QUEST_TIER2_SPECIES = new Set([
  'Axolotl',
  'Whale',
  'Chameleon',
  'Seahorse',
  'Owl',
  'Falcon',
  'Slime',
  'Gryphon',
  'Cuttlefish',
  'Nudibranch',
  'Pterodactyl',
  'Treeling',
  'Robot',
  'SeaSerpent',
  'Sabretooth',
  'TRex',
  'Triceratops',
  'Unicorn',
  'Velociraptor',
]);

// 8 poções premium Tier III (Épico) -> 9 * 8 = 72
const PREMIUM_TIER3_POTIONS = new Set([
  'Celestial',
  'SolarSystem',
  'StarryNight',
  'Aurora',
  'Rainbow',
  'StainedGlass',
  'Opal',
  'BlackPearl',
]);

// 25 poções premium Tier II (Raro) -> 9 * 25 = 225
const PREMIUM_TIER2_POTIONS = new Set([
  'Ember',
  'Frost',
  'Thunderstorm',
  'Shadow',
  'Vampire',
  'Ghost',
  'Spooky',
  'Fairy',
  'Moonglow',
  'Glow',
  'Shimmer',
  'Ruby',
  'Jade',
  'Amber',
  'Onyx',
  'Turquoise',
  'Fluorite',
  'RoseGold',
  'Silver',
  'Bronze',
  'IcySnow',
  'Koi',
  'Aquatic',
  'Watery',
  'Windup',
]);

const SPECIES_PRIMARY_ATTR = {
  // STR
  Alligator: 'str',
  Badger: 'str',
  Bear: 'str',
  Cheetah: 'str',
  Dragon: 'str',
  Gryphon: 'str',
  Lion: 'str',
  LionCub: 'str',
  Pterodactyl: 'str',
  Rooster: 'str',
  Sabretooth: 'str',
  SeaSerpent: 'str',
  Snake: 'str',
  TRex: 'str',
  Tiger: 'str',
  TigerCub: 'str',
  Triceratops: 'str',
  Velociraptor: 'str',
  Wolf: 'str',
  // INT
  Axolotl: 'int',
  Butterfly: 'int',
  Cuttlefish: 'int',
  Egg: 'int',
  Fairy: 'int',
  Firefly: 'int',
  Gryphatrice: 'int',
  Hippogriff: 'int',
  JackOLantern: 'int',
  MagicalBee: 'int',
  Nudibranch: 'int',
  Octopus: 'int',
  Owl: 'int',
  Parrot: 'int',
  Peacock: 'int',
  Phoenix: 'int',
  Robot: 'int',
  Seahorse: 'int',
  Slime: 'int',
  Unicorn: 'int',
  // CON
  Alpaca: 'con',
  Armadillo: 'con',
  BearCub: 'con',
  Beetle: 'con',
  Cactus: 'con',
  Cow: 'con',
  Crab: 'con',
  Deer: 'con',
  Elephant: 'con',
  Frog: 'con',
  Giraffe: 'con',
  Hippo: 'con',
  Horse: 'con',
  Mammoth: 'con',
  Orca: 'con',
  PandaCub: 'con',
  Rock: 'con',
  Sheep: 'con',
  Sloth: 'con',
  Snail: 'con',
  Treeling: 'con',
  Turtle: 'con',
  Whale: 'con',
  // PER
  Bunny: 'per',
  Cat: 'per',
  Chameleon: 'per',
  Dog: 'per',
  Dolphin: 'per',
  Falcon: 'per',
  Ferret: 'per',
  FlyingPig: 'per',
  Fox: 'per',
  GuineaPig: 'per',
  Hedgehog: 'per',
  Jackalope: 'per',
  Kangaroo: 'per',
  MantisShrimp: 'per',
  Monkey: 'per',
  Otter: 'per',
  Penguin: 'per',
  Platypus: 'per',
  Raccoon: 'per',
  Rat: 'per',
  Spider: 'per',
  Squirrel: 'per',
  Turkey: 'per',
  Yarn: 'per',
};

const POTION_FAMILY = {
  // bossDamagePct + STR
  Red: { secondaryAttr: 'str', bonusType: 'bossDamagePct' },
  Ember: { secondaryAttr: 'str', bonusType: 'bossDamagePct' },
  Ruby: { secondaryAttr: 'str', bonusType: 'bossDamagePct' },
  Sunset: { secondaryAttr: 'str', bonusType: 'bossDamagePct' },
  Desert: { secondaryAttr: 'str', bonusType: 'bossDamagePct' },
  AutumnLeaf: { secondaryAttr: 'str', bonusType: 'bossDamagePct' },
  Veteran: { secondaryAttr: 'str', bonusType: 'bossDamagePct' },
  Hydra: { secondaryAttr: 'con', bonusType: 'bossDamagePct' },
  // critChancePct + PER
  Thunderstorm: { secondaryAttr: 'per', bonusType: 'critChancePct' },
  Vampire: { secondaryAttr: 'str', bonusType: 'critChancePct' },
  Skeleton: { secondaryAttr: 'str', bonusType: 'critChancePct' },
  Zombie: { secondaryAttr: 'con', bonusType: 'critChancePct' },
  Spooky: { secondaryAttr: 'int', bonusType: 'critChancePct' },
  Cryptid: { secondaryAttr: 'per', bonusType: 'critChancePct' },
  Fungi: { secondaryAttr: 'con', bonusType: 'critChancePct' },
  // goldPct + PER
  Golden: { secondaryAttr: 'per', bonusType: 'goldPct' },
  Gilded: { secondaryAttr: 'con', bonusType: 'goldPct' },
  RoyalPurple: { secondaryAttr: 'int', bonusType: 'goldPct' },
  Sunshine: { secondaryAttr: 'per', bonusType: 'goldPct' },
  Bronze: { secondaryAttr: 'con', bonusType: 'goldPct' },
  Amber: { secondaryAttr: 'per', bonusType: 'goldPct' },
  Dessert: { secondaryAttr: 'con', bonusType: 'goldPct' },
  TeaShop: { secondaryAttr: 'int', bonusType: 'goldPct' },
  // fragmentsPct + INT
  Crystal: { secondaryAttr: 'int', bonusType: 'fragmentsPct' },
  Silver: { secondaryAttr: 'int', bonusType: 'fragmentsPct' },
  Opal: { secondaryAttr: 'int', bonusType: 'fragmentsPct' },
  Fluorite: { secondaryAttr: 'int', bonusType: 'fragmentsPct' },
  RoseGold: { secondaryAttr: 'per', bonusType: 'fragmentsPct' },
  RoseQuartz: { secondaryAttr: 'per', bonusType: 'fragmentsPct' },
  PinkMarble: { secondaryAttr: 'con', bonusType: 'fragmentsPct' },
  Porcelain: { secondaryAttr: 'int', bonusType: 'fragmentsPct' },
  Glass: { secondaryAttr: 'per', bonusType: 'fragmentsPct' },
  Jubilant: { secondaryAttr: 'int', bonusType: 'fragmentsPct' },
  // skillDamagePct + INT
  Celestial: { secondaryAttr: 'int', bonusType: 'skillDamagePct' },
  SolarSystem: { secondaryAttr: 'int', bonusType: 'skillDamagePct' },
  StarryNight: { secondaryAttr: 'int', bonusType: 'skillDamagePct' },
  Aurora: { secondaryAttr: 'int', bonusType: 'skillDamagePct' },
  Moonglow: { secondaryAttr: 'int', bonusType: 'skillDamagePct' },
  Glow: { secondaryAttr: 'per', bonusType: 'skillDamagePct' },
  Shimmer: { secondaryAttr: 'int', bonusType: 'skillDamagePct' },
  Fairy: { secondaryAttr: 'int', bonusType: 'skillDamagePct' },
  VirtualPet: { secondaryAttr: 'int', bonusType: 'skillDamagePct' },
  Alien: { secondaryAttr: 'int', bonusType: 'skillDamagePct' },
  Cerberus: { secondaryAttr: 'int', bonusType: 'skillDamagePct' },
  // assistPct + CON/INT
  Rainbow: { secondaryAttr: 'per', bonusType: 'assistPct' },
  StainedGlass: { secondaryAttr: 'int', bonusType: 'assistPct' },
  Cupid: { secondaryAttr: 'int', bonusType: 'assistPct' },
  CottonCandyPink: { secondaryAttr: 'int', bonusType: 'assistPct' },
  CottonCandyBlue: { secondaryAttr: 'con', bonusType: 'assistPct' },
  Floral: { secondaryAttr: 'con', bonusType: 'assistPct' },
  Holly: { secondaryAttr: 'con', bonusType: 'assistPct' },
  Gingerbread: { secondaryAttr: 'con', bonusType: 'assistPct' },
  Peppermint: { secondaryAttr: 'per', bonusType: 'assistPct' },
  Balloon: { secondaryAttr: 'per', bonusType: 'assistPct' },
  PolkaDot: { secondaryAttr: 'per', bonusType: 'assistPct' },
  Hopeful: { secondaryAttr: 'con', bonusType: 'assistPct' },
  // staminaMitigationPct + CON
  Frost: { secondaryAttr: 'con', bonusType: 'staminaMitigationPct' },
  IcySnow: { secondaryAttr: 'con', bonusType: 'staminaMitigationPct' },
  White: { secondaryAttr: 'con', bonusType: 'staminaMitigationPct' },
  MossyStone: { secondaryAttr: 'con', bonusType: 'staminaMitigationPct' },
  BirchBark: { secondaryAttr: 'con', bonusType: 'staminaMitigationPct' },
  SandSculpture: { secondaryAttr: 'con', bonusType: 'staminaMitigationPct' },
  Onyx: { secondaryAttr: 'con', bonusType: 'staminaMitigationPct' },
  Polar: { secondaryAttr: 'int', bonusType: 'staminaMitigationPct' },
  Veggie: { secondaryAttr: 'con', bonusType: 'staminaMitigationPct' },
  // dropChancePct + PER
  Base: { secondaryAttr: 'per', bonusType: 'dropChancePct' },
  Shade: { secondaryAttr: 'per', bonusType: 'dropChancePct' },
  Shadow: { secondaryAttr: 'per', bonusType: 'dropChancePct' },
  Ghost: { secondaryAttr: 'con', bonusType: 'dropChancePct' },
  BlackPearl: { secondaryAttr: 'per', bonusType: 'dropChancePct' },
  Turquoise: { secondaryAttr: 'per', bonusType: 'dropChancePct' },
  Jade: { secondaryAttr: 'per', bonusType: 'dropChancePct' },
  Koi: { secondaryAttr: 'per', bonusType: 'dropChancePct' },
  Aquatic: { secondaryAttr: 'con', bonusType: 'dropChancePct' },
  Watery: { secondaryAttr: 'con', bonusType: 'dropChancePct' },
  Windup: { secondaryAttr: 'int', bonusType: 'dropChancePct' },
  Gryphatrice: { secondaryAttr: 'int', bonusType: 'dropChancePct' },
};

// Overrides exatos dos 26 Lendários (conforme Planejamento Final v3.3)
const LEGENDARY_OVERRIDES = {
  'Dragon-Hydra': { primaryAttr: 'str', secondaryAttr: 'con', bonusType: 'bossDamagePct' },
  'Dragon-Veteran': { primaryAttr: 'str', secondaryAttr: 'int', bonusType: 'bossDamagePct' },
  'Wolf-Cerberus': { primaryAttr: 'str', secondaryAttr: 'int', bonusType: 'skillDamagePct' },
  'Lion-Veteran': { primaryAttr: 'str', secondaryAttr: 'con', bonusType: 'bossDamagePct' },
  'Tiger-Veteran': { primaryAttr: 'str', secondaryAttr: 'per', bonusType: 'critChancePct' },
  'Wolf-Veteran': { primaryAttr: 'str', secondaryAttr: 'per', bonusType: 'assistPct' },
  'Gryphon-RoyalPurple': { primaryAttr: 'str', secondaryAttr: 'int', bonusType: 'skillDamagePct' },

  'Phoenix-Base': { primaryAttr: 'int', secondaryAttr: 'con', bonusType: 'assistPct' },
  'MagicalBee-Base': { primaryAttr: 'int', secondaryAttr: 'per', bonusType: 'skillDamagePct' },
  'JackOLantern-Glow': { primaryAttr: 'int', secondaryAttr: 'per', bonusType: 'skillDamagePct' },
  'JackOLantern-RoyalPurple': { primaryAttr: 'int', secondaryAttr: 'str', bonusType: 'bossDamagePct' },
  'JackOLantern-Ghost': { primaryAttr: 'int', secondaryAttr: 'con', bonusType: 'staminaMitigationPct' },
  'Hippogriff-Hopeful': { primaryAttr: 'int', secondaryAttr: 'con', bonusType: 'assistPct' },

  'Mammoth-Base': { primaryAttr: 'con', secondaryAttr: 'str', bonusType: 'staminaMitigationPct' },
  'Bear-Veteran': { primaryAttr: 'con', secondaryAttr: 'str', bonusType: 'staminaMitigationPct' },
  'BearCub-Polar': { primaryAttr: 'con', secondaryAttr: 'int', bonusType: 'staminaMitigationPct' },
  'Cactus-Veteran': { primaryAttr: 'con', secondaryAttr: 'per', bonusType: 'bossDamagePct' },
  'Orca-Base': { primaryAttr: 'con', secondaryAttr: 'per', bonusType: 'dropChancePct' },
  'JackOLantern-Base': { primaryAttr: 'con', secondaryAttr: 'int', bonusType: 'goldPct' },

  'MantisShrimp-Base': { primaryAttr: 'per', secondaryAttr: 'str', bonusType: 'critChancePct' },
  'Gryphatrice-Jubilant': { primaryAttr: 'per', secondaryAttr: 'int', bonusType: 'fragmentsPct' },
  'Turkey-Gilded': { primaryAttr: 'per', secondaryAttr: 'con', bonusType: 'goldPct' },
  'Turkey-Base': { primaryAttr: 'per', secondaryAttr: 'con', bonusType: 'goldPct' },
  'Gryphon-Gryphatrice': { primaryAttr: 'per', secondaryAttr: 'int', bonusType: 'dropChancePct' },
  'Fox-Veteran': { primaryAttr: 'per', secondaryAttr: 'int', bonusType: 'critChancePct' },
  'Jackalope-RoyalPurple': { primaryAttr: 'per', secondaryAttr: 'con', bonusType: 'fragmentsPct' },
};

function getRarity(pet) {
  if (pet.category === 'drop') return 'common';
  if (pet.category === 'quest') {
    return QUEST_TIER2_SPECIES.has(pet.species) ? 'uncommon' : 'common';
  }
  if (pet.category === 'premium') {
    if (PREMIUM_TIER3_POTIONS.has(pet.potion)) return 'epic';
    if (PREMIUM_TIER2_POTIONS.has(pet.potion)) return 'rare';
    return 'uncommon';
  }
  if (pet.category === 'wacky') return 'epic';
  if (pet.category === 'special') return 'legendary';
  throw new Error(`Categoria desconhecida: ${pet.category}`);
}

const counts = { common: 0, uncommon: 0, rare: 0, epic: 0, legendary: 0 };

const enriched = rawCatalog.map((pet) => {
  const rarity = getRarity(pet);
  counts[rarity]++;

  const override = LEGENDARY_OVERRIDES[pet.id];
  const primaryAttr = override?.primaryAttr ?? SPECIES_PRIMARY_ATTR[pet.species];
  if (!primaryAttr) {
    throw new Error(`Espécie sem atributo primário: ${pet.species} (${pet.id})`);
  }

  const family = POTION_FAMILY[pet.potion];
  if (!family) {
    throw new Error(`Poção sem família: ${pet.potion} (${pet.id})`);
  }

  const secondaryAttr =
    rarity === 'common' ? null : (override?.secondaryAttr ?? family.secondaryAttr);
  const bonusType =
    rarity === 'common' || rarity === 'uncommon'
      ? null
      : (override?.bonusType ?? family.bonusType);
  const passiveId = rarity === 'legendary' ? pet.id : null;

  return {
    id: pet.id,
    name: pet.name,
    category: pet.category,
    species: pet.species,
    potion: pet.potion,
    rarity,
    primaryAttr,
    secondaryAttr,
    bonusType,
    passiveId,
  };
});

fs.writeFileSync(catalogPath, JSON.stringify(enriched, null, 2) + '\n', 'utf8');
console.log('Catálogo enriquecido com sucesso! Distribuição:', counts);
