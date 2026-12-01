-- Schema Oficial Hardened — HabitQuest: KTZ - Know The Zero (Supabase)

-- 1. Parties (Clã Global KTZ - Know The Zero + Boss Progressivo Cooperativo)
create table if not exists public.parties (
  id uuid primary key default gen_random_uuid(),
  name text unique not null,
  invite_code text unique not null default 'KTZ000',
  leader_id uuid references auth.users(id) on delete set null,
  boss_stage integer not null default 1,
  boss_instance_id uuid not null default gen_random_uuid(),
  last_transition_reason text not null default 'init',
  boss_id text not null default 'dustbunnies',
  boss_name text not null default 'Coelhos de cotão selvagens',
  boss_sprite text not null default '/sprites/quest_dustbunnies.png',
  boss_hp integer not null default 1650,
  boss_max_hp integer not null default 1650,
  boss_attack integer not null default 13,
  reward_gold integer not null default 90,
  reward_xp integer not null default 143,
  boss_vulnerable boolean not null default false,
  boss_weakened boolean not null default false,
  status_effects jsonb not null default '[]'::jsonb,
  created_at timestamptz not null default now()
);

insert into public.parties (
  name, invite_code, boss_stage, boss_id, boss_name, boss_sprite, boss_hp, boss_max_hp, boss_attack, reward_gold, reward_xp
)
values (
  'KTZ - Know The Zero', 'KTZ000', 1, 'dustbunnies', 'Coelhos de cotão selvagens', '/sprites/quest_dustbunnies.png', 1650, 1650, 13, 90, 143
)
on conflict (name) do nothing;

-- 2. Profiles (Status RPG do Jogador — protegido por coluna e trigger contra escrita direta)
create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  username text not null,
  hero_class text not null default 'apprentice',
  level integer not null default 1,
  hp integer not null default 50,
  max_hp integer not null default 50,
  mp integer not null default 30,
  max_mp integer not null default 32,
  xp integer not null default 0,
  xp_to_next integer not null default 350,
  gold integer not null default 0,
  rebirths integer not null default 0,
  allocated_stats jsonb not null default '{"str":0,"int":0,"con":0,"per":0}'::jsonb,
  buffs jsonb not null default '{"str":0,"int":0,"con":0,"per":0}'::jsonb,
  appearance jsonb not null default '{"skin":"f5a76e","bodySize":"broad","shirt":"blue","hairStyle":1,"hairBangs":1,"hairColor":"brown","hairBeard":0,"hairMustache":0,"background":"none"}'::jsonb,
  equipped jsonb not null default '{}'::jsonb,
  costume jsonb not null default '{}'::jsonb,
  use_costume boolean not null default false,
  inventory jsonb not null default '[]'::jsonb,
  stable jsonb not null default '{"eggs":0,"potions":0,"pets":{}}'::jsonb,
  metrics jsonb not null default '{"tasksCompleted":0,"bossesDefeated":0,"criticalHits":0,"totalGoldEarned":0,"armoireOpened":0,"currentBossStage":1,"currentBossDamage":0,"currentBossAssist":0,"totalBossDamage":0,"lastClaimedBossStage":0,"claimedBossDefeatIds":[],"peakLevel":1,"purchasedShopIds":[],"fragments":0,"itemEnhancements":{}}'::jsonb,
  study_entries jsonb not null default '[]'::jsonb,
  workout_entries jsonb not null default '[]'::jsonb,
  party_id uuid references public.parties(id) on delete set null,
  created_at timestamptz not null default now()
);

create unique index if not exists idx_profiles_username_lower_unique
  on public.profiles (lower(btrim(username)));

-- 3. Party Messages (Histórico de Ações e Chat da KTZ)
create table if not exists public.party_messages (
  id uuid primary key default gen_random_uuid(),
  party_id uuid not null references public.parties(id) on delete cascade,
  user_id uuid references public.profiles(id) on delete set null,
  username text not null,
  kind text not null default 'chat' check (kind in ('chat', 'system')),
  content text not null,
  created_at timestamptz not null default now()
);

create index if not exists idx_party_messages_party on public.party_messages(party_id, created_at desc);

-- 4. Histórico Autorizado de Derrotas & Contribuições em Bosses + Concessões por UUID
create table if not exists public.party_boss_defeats (
  id uuid primary key default gen_random_uuid(),
  party_id uuid not null references public.parties(id) on delete cascade,
  boss_instance_id uuid not null unique,
  boss_stage integer not null,
  boss_id text not null,
  boss_name text not null,
  boss_max_hp integer not null,
  reward_xp integer not null,
  reward_gold integer not null,
  defeated_by uuid references public.profiles(id) on delete set null,
  defeated_by_name text not null,
  defeated_at timestamptz not null default now()
);

create index if not exists idx_party_boss_defeats_party on public.party_boss_defeats(party_id, defeated_at desc);

create table if not exists public.boss_contributions (
  boss_instance_id uuid not null,
  party_id uuid not null references public.parties(id) on delete cascade,
  user_id uuid not null references public.profiles(id) on delete cascade,
  damage integer not null default 0,
  assist integer not null default 0,
  updated_at timestamptz not null default now(),
  primary key (boss_instance_id, user_id)
);

create index if not exists idx_boss_contributions_party on public.boss_contributions(party_id, boss_instance_id);

create table if not exists public.player_grants (
  user_id uuid primary key references auth.users(id) on delete cascade,
  nov2026_workout_grant boolean not null default false,
  pending_compensation jsonb,
  created_at timestamptz not null default now()
);

-- ==========================================================================
-- Catálogos Oficiais Server-Side (Gerado automaticamente dos JSONs do jogo)
-- ==========================================================================

create table if not exists public.game_boss_catalog (
  idx integer primary key,
  id text unique not null,
  name text not null,
  sprite text not null,
  max_hp integer not null,
  attack integer not null,
  reward_gold integer not null,
  reward_xp integer not null,
  drop_count integer not null
);

insert into public.game_boss_catalog (idx, id, name, sprite, max_hp, attack, reward_gold, reward_xp, drop_count) values
  (0, 'dustbunnies', 'Coelhos de cotão selvagens', '/sprites/quest_dustbunnies.png', 300, 13, 36, 95, 1),
  (1, 'basilist', 'A Basi-Lista', '/sprites/quest_basilist.png', 300, 13, 36, 95, 1),
  (2, 'atom2', 'O Monstro de Lanche Ness', 'https://habitica-assets.s3.amazonaws.com/mobileApp/images/quest_atom2.png', 300, 16, 42, 115, 1),
  (3, 'evilsanta', 'Pai Natal Caçador', 'https://habitica-assets.s3.amazonaws.com/mobileApp/images/quest_evilsanta.png', 300, 16, 42, 115, 1),
  (4, 'amber', 'Arvoresina', 'https://habitica-assets.s3.amazonaws.com/mobileApp/images/quest_amber.png', 300, 18, 45, 125, 1),
  (5, 'dolphin', 'Golfinho da Dúvida', 'https://habitica-assets.s3.amazonaws.com/mobileApp/images/quest_dolphin.png', 300, 18, 45, 125, 1),
  (6, 'sheep', 'Carneiro do Trovão', 'https://habitica-assets.s3.amazonaws.com/mobileApp/images/quest_sheep.png', 300, 19, 48, 135, 1),
  (7, 'bunny', 'Coelhinha Assasina', 'https://habitica-assets.s3.amazonaws.com/mobileApp/images/quest_bunny.png', 300, 19, 48, 135, 1),
  (8, 'turtle', 'Destroços de tarefas', 'https://habitica-assets.s3.amazonaws.com/mobileApp/images/quest_turtle.png', 300, 19, 48, 135, 1),
  (9, 'rooster', 'Galo', 'https://habitica-assets.s3.amazonaws.com/mobileApp/images/quest_rooster.png', 300, 19, 48, 135, 1),
  (10, 'dilatory_derby', 'Garanhão-Marinho', 'https://habitica-assets.s3.amazonaws.com/mobileApp/images/quest_dilatory_derby.png', 300, 19, 48, 135, 1),
  (11, 'gryphon', 'Grifo Flamejante', 'https://habitica-assets.s3.amazonaws.com/mobileApp/images/quest_gryphon.png', 300, 19, 48, 135, 1),
  (12, 'peacock', 'Pavão Puxa-Empurra', 'https://habitica-assets.s3.amazonaws.com/mobileApp/images/quest_peacock.png', 300, 19, 48, 135, 1),
  (13, 'frog', 'Rã da tralha', 'https://habitica-assets.s3.amazonaws.com/mobileApp/images/quest_frog.png', 300, 19, 48, 135, 1),
  (14, 'moon2', 'Sombra do stress', 'https://habitica-assets.s3.amazonaws.com/mobileApp/images/quest_moon2.png', 300, 19, 48, 135, 1),
  (15, 'jade', 'Enguiço de jade', 'https://habitica-assets.s3.amazonaws.com/mobileApp/images/quest_jade.png', 400, 18, 55, 150, 1),
  (16, 'hedgehog', 'Ouriçonstro', 'https://habitica-assets.s3.amazonaws.com/mobileApp/images/quest_hedgehog.png', 400, 18, 55, 150, 1),
  (17, 'spider', 'Aranha', 'https://habitica-assets.s3.amazonaws.com/mobileApp/images/quest_spider.png', 400, 19, 58, 160, 1),
  (18, 'butterfly', 'Borbofrita Flamejante', 'https://habitica-assets.s3.amazonaws.com/mobileApp/images/quest_butterfly.png', 400, 19, 58, 160, 1),
  (19, 'chameleon', 'Camaleão Caótico', 'https://habitica-assets.s3.amazonaws.com/mobileApp/images/quest_chameleon.png', 400, 19, 58, 160, 1),
  (20, 'rock', 'Colosso de Cristal', 'https://habitica-assets.s3.amazonaws.com/mobileApp/images/quest_rock.png', 400, 19, 58, 160, 1),
  (21, 'ferret', 'Furão Nefasto', 'https://habitica-assets.s3.amazonaws.com/mobileApp/images/quest_ferret.png', 400, 19, 58, 160, 1),
  (22, 'guineapig', 'Gangue dos porquinhos-da-índia', 'https://habitica-assets.s3.amazonaws.com/mobileApp/images/quest_guineapig.png', 400, 19, 58, 160, 1),
  (23, 'monkey', 'Mandril Monstruoso', 'https://habitica-assets.s3.amazonaws.com/mobileApp/images/quest_monkey.png', 400, 19, 58, 160, 1),
  (24, 'nudibranch', 'Nudibrânquio Faz-Já', 'https://habitica-assets.s3.amazonaws.com/mobileApp/images/quest_nudibranch.png', 400, 19, 58, 160, 1)
on conflict (idx) do update set id = excluded.id, name = excluded.name, sprite = excluded.sprite, max_hp = excluded.max_hp, attack = excluded.attack, reward_gold = excluded.reward_gold, reward_xp = excluded.reward_xp, drop_count = excluded.drop_count;

insert into public.game_boss_catalog (idx, id, name, sprite, max_hp, attack, reward_gold, reward_xp, drop_count) values
  (25, 'penguin', 'Pinguim Gelado', 'https://habitica-assets.s3.amazonaws.com/mobileApp/images/quest_penguin.png', 400, 19, 58, 160, 1),
  (26, 'sloth', 'Preguiça Sonolenta', 'https://habitica-assets.s3.amazonaws.com/mobileApp/images/quest_sloth.png', 400, 19, 58, 160, 1),
  (27, 'slime', 'Regente Gelatinoso', 'https://habitica-assets.s3.amazonaws.com/mobileApp/images/quest_slime.png', 400, 19, 58, 160, 1),
  (28, 'cow', 'Vaca Muutante', 'https://habitica-assets.s3.amazonaws.com/mobileApp/images/quest_cow.png', 400, 19, 58, 160, 1),
  (29, 'dilatoryDistress2', 'Enxame de caveiras aquáticas', 'https://habitica-assets.s3.amazonaws.com/mobileApp/images/quest_dilatoryDistress2.png', 500, 16, 62, 165, 1),
  (30, 'stoikalmCalamity1', 'Enxame de caveiras da terra', 'https://habitica-assets.s3.amazonaws.com/mobileApp/images/quest_stoikalmCalamity1.png', 500, 16, 62, 165, 1),
  (31, 'taskwoodsTerror1', 'Enxame de caveiras de fogo', 'https://habitica-assets.s3.amazonaws.com/mobileApp/images/quest_taskwoodsTerror1.png', 500, 16, 62, 165, 1),
  (32, 'mayhemMistiflying1', 'Enxame de caveiras do ar', 'https://habitica-assets.s3.amazonaws.com/mobileApp/images/quest_mayhemMistiflying1.png', 500, 16, 62, 165, 1),
  (33, 'owl', 'A Coruja Noturna', 'https://habitica-assets.s3.amazonaws.com/mobileApp/images/quest_owl.png', 500, 19, 68, 185, 1),
  (34, 'axolotl', 'Axolote Mágico', 'https://habitica-assets.s3.amazonaws.com/mobileApp/images/quest_axolotl.png', 500, 19, 68, 185, 1),
  (35, 'beetle', 'BUG CRÍTICO', 'https://habitica-assets.s3.amazonaws.com/mobileApp/images/quest_beetle.png', 500, 19, 68, 185, 1),
  (36, 'whale', 'Baleia Abalada', 'https://habitica-assets.s3.amazonaws.com/mobileApp/images/quest_whale.png', 500, 19, 68, 185, 1),
  (37, 'snail', 'Caracol do Lodo da Labuta', 'https://habitica-assets.s3.amazonaws.com/mobileApp/images/quest_snail.png', 500, 19, 68, 185, 1),
  (38, 'yarn', 'O Terrível Esparguete de Lã', 'https://habitica-assets.s3.amazonaws.com/mobileApp/images/quest_yarn.png', 500, 19, 68, 185, 1),
  (39, 'horse', 'Pesadelo', 'https://habitica-assets.s3.amazonaws.com/mobileApp/images/quest_horse.png', 500, 19, 68, 185, 1),
  (40, 'fungi', 'Cogumelo macambúzio', 'https://habitica-assets.s3.amazonaws.com/mobileApp/images/quest_fungi.png', 500, 22, 74, 205, 1),
  (41, 'trex_undead', 'Esqueleto de Tiranossauro', 'https://habitica-assets.s3.amazonaws.com/mobileApp/images/quest_trex_undead.png', 500, 22, 74, 205, 1),
  (42, 'alien', 'Raptor do Ânimo, o Extraterrestre', 'https://habitica-assets.s3.amazonaws.com/mobileApp/images/quest_alien.gif', 500, 22, 74, 205, 1),
  (43, 'waffle', 'Waffle Horrendo', 'https://habitica-assets.s3.amazonaws.com/mobileApp/images/quest_waffle.png', 500, 22, 74, 205, 1),
  (44, 'virtualpet', 'Wotchimon', 'https://habitica-assets.s3.amazonaws.com/mobileApp/images/quest_virtualpet.gif', 500, 22, 74, 205, 1),
  (45, 'cat', 'A Gatastrófica', 'https://habitica-assets.s3.amazonaws.com/mobileApp/images/quest_cat.png', 600, 19, 78, 210, 1),
  (46, 'unicorn', 'A Rainha Unicórnio', 'https://habitica-assets.s3.amazonaws.com/mobileApp/images/quest_unicorn.png', 600, 19, 78, 210, 1),
  (47, 'cheetah', 'Chita', 'https://habitica-assets.s3.amazonaws.com/mobileApp/images/quest_cheetah.png', 600, 19, 78, 210, 1),
  (48, 'harpy', 'Harpia', 'https://habitica-assets.s3.amazonaws.com/mobileApp/images/quest_harpy.png', 600, 19, 78, 210, 1),
  (49, 'badger', 'O Texugo Atazanante', 'https://habitica-assets.s3.amazonaws.com/mobileApp/images/quest_badger.png', 600, 19, 78, 210, 1)
on conflict (idx) do update set id = excluded.id, name = excluded.name, sprite = excluded.sprite, max_hp = excluded.max_hp, attack = excluded.attack, reward_gold = excluded.reward_gold, reward_xp = excluded.reward_xp, drop_count = excluded.drop_count;

insert into public.game_boss_catalog (idx, id, name, sprite, max_hp, attack, reward_gold, reward_xp, drop_count) values
  (50, 'dog', 'Shibero', 'https://habitica-assets.s3.amazonaws.com/mobileApp/images/quest_dog.png', 600, 19, 78, 210, 1),
  (51, 'armadillo', 'Tatu Indulgente', 'https://habitica-assets.s3.amazonaws.com/mobileApp/images/quest_armadillo.png', 600, 19, 78, 210, 1),
  (52, 'treeling', 'Árvore Emaranhada', 'https://habitica-assets.s3.amazonaws.com/mobileApp/images/quest_treeling.png', 600, 19, 78, 210, 1),
  (53, 'falcon', 'Aves de rapinastinação', 'https://habitica-assets.s3.amazonaws.com/mobileApp/images/quest_falcon.png', 700, 22, 94, 255, 1),
  (54, 'kangaroo', 'Canguru catastrófico', 'https://habitica-assets.s3.amazonaws.com/mobileApp/images/quest_kangaroo.png', 700, 22, 94, 255, 1),
  (55, 'squirrel', 'Esquila Esquiva', 'https://habitica-assets.s3.amazonaws.com/mobileApp/images/quest_squirrel.png', 700, 22, 94, 255, 1),
  (56, 'giraffe', 'Girafa Acumuladora', 'https://habitica-assets.s3.amazonaws.com/mobileApp/images/quest_giraffe.png', 700, 22, 94, 255, 1),
  (57, 'blackPearl', 'Asteroideia', 'https://habitica-assets.s3.amazonaws.com/mobileApp/images/quest_blackPearl.png', 725, 20, 94, 251, 1),
  (58, 'vice1', 'A Sombra do Vício', '/sprites/quest_vice1.png', 750, 19, 93, 248, 1),
  (59, 'atom3', 'O Lavandomante', 'https://habitica-assets.s3.amazonaws.com/mobileApp/images/quest_atom3.png', 800, 19, 98, 260, 1),
  (60, 'alpaca', 'A alpaca sobrecarregada', 'https://habitica-assets.s3.amazonaws.com/mobileApp/images/quest_alpaca.png', 800, 22, 104, 280, 1),
  (61, 'bronze', 'Escaravelho Brônzeo', 'https://habitica-assets.s3.amazonaws.com/mobileApp/images/quest_bronze.png', 800, 22, 104, 280, 1),
  (62, 'raccoon', 'Guaxinim Guloso', 'https://habitica-assets.s3.amazonaws.com/mobileApp/images/quest_raccoon.png', 800, 22, 104, 280, 1),
  (63, 'hippo', 'O Hipopócrita', 'https://habitica-assets.s3.amazonaws.com/mobileApp/images/quest_hippo.png', 800, 22, 104, 280, 1),
  (64, 'kraken', 'O Kraken de Inkompleto', 'https://habitica-assets.s3.amazonaws.com/mobileApp/images/quest_kraken.png', 800, 22, 104, 280, 1),
  (65, 'trex', 'Tiranossauro de Carne e Osso', 'https://habitica-assets.s3.amazonaws.com/mobileApp/images/quest_trex.png', 800, 22, 104, 280, 1),
  (66, 'velociraptor', 'Veloci-Rapper', 'https://habitica-assets.s3.amazonaws.com/mobileApp/images/quest_velociraptor.png', 900, 22, 114, 305, 1),
  (67, 'windup', 'Clankton', 'https://habitica-assets.s3.amazonaws.com/mobileApp/images/quest_windup.gif', 1000, 16, 112, 290, 1),
  (68, 'dilatoryDistress3', 'Adva, a Sereia Usurpadora', 'https://habitica-assets.s3.amazonaws.com/mobileApp/images/quest_dilatoryDistress3.png', 1000, 22, 124, 330, 1),
  (69, 'taskwoodsTerror3', 'Jacko da Lanterna', 'https://habitica-assets.s3.amazonaws.com/mobileApp/images/quest_taskwoodsTerror3.png', 1000, 22, 124, 330, 1),
  (70, 'moon3', 'Lua Monstruosa', 'https://habitica-assets.s3.amazonaws.com/mobileApp/images/quest_moon3.png', 1000, 22, 124, 330, 1),
  (71, 'mayhemMistiflying3', 'O Mestre dos Ventos', 'https://habitica-assets.s3.amazonaws.com/mobileApp/images/quest_mayhemMistiflying3.png', 1000, 22, 124, 330, 1),
  (72, 'platypus', 'O ornitorrinco perfecionista', 'https://habitica-assets.s3.amazonaws.com/mobileApp/images/quest_platypus.png', 1000, 22, 124, 330, 1),
  (73, 'pterodactyl', 'Pterrordáctilo', 'https://habitica-assets.s3.amazonaws.com/mobileApp/images/quest_pterodactyl.png', 1000, 22, 124, 330, 1),
  (74, 'stoikalmCalamity3', 'Rainha dos Dragões de Sincelo', 'https://habitica-assets.s3.amazonaws.com/mobileApp/images/quest_stoikalmCalamity3.png', 1000, 22, 124, 330, 1)
on conflict (idx) do update set id = excluded.id, name = excluded.name, sprite = excluded.sprite, max_hp = excluded.max_hp, attack = excluded.attack, reward_gold = excluded.reward_gold, reward_xp = excluded.reward_xp, drop_count = excluded.drop_count;

insert into public.game_boss_catalog (idx, id, name, sprite, max_hp, attack, reward_gold, reward_xp, drop_count) values
  (75, 'sabretooth', 'Tigre-dentes-de-sabre zombie', 'https://habitica-assets.s3.amazonaws.com/mobileApp/images/quest_sabretooth.png', 1000, 22, 124, 330, 1),
  (76, 'goldenknight2', 'Cavaleira Dourada', 'https://habitica-assets.s3.amazonaws.com/mobileApp/images/quest_goldenknight2.png', 1000, 28, 136, 370, 1),
  (77, 'alligator', 'Insta-Jacaré', 'https://habitica-assets.s3.amazonaws.com/mobileApp/images/quest_alligator.png', 1100, 25, 140, 375, 1),
  (78, 'snake', 'Serpente da Distração', 'https://habitica-assets.s3.amazonaws.com/mobileApp/images/quest_snake.png', 1100, 25, 140, 375, 1),
  (79, 'pinkMarble', 'Cupido', 'https://habitica-assets.s3.amazonaws.com/mobileApp/images/quest_pinkMarble.png', 1200, 22, 144, 380, 1),
  (80, 'fluorite', 'Elemental de fluorite', 'https://habitica-assets.s3.amazonaws.com/mobileApp/images/quest_fluorite.png', 1200, 22, 144, 380, 1),
  (81, 'seaserpent', 'A poderosa serpente marinha', 'https://habitica-assets.s3.amazonaws.com/mobileApp/images/quest_seaserpent.png', 1200, 25, 150, 400, 1),
  (82, 'crab', 'Caranguejo Mexilhão', 'https://habitica-assets.s3.amazonaws.com/mobileApp/images/quest_crab.png', 1200, 25, 150, 400, 1),
  (83, 'otter', 'O Planeador', 'https://habitica-assets.s3.amazonaws.com/mobileApp/images/quest_otter.png', 1200, 25, 150, 400, 1),
  (84, 'octopus', 'Octothulu', 'https://habitica-assets.s3.amazonaws.com/mobileApp/images/quest_octopus.png', 1200, 25, 150, 400, 1),
  (85, 'rat', 'Rei dos Ratos', 'https://habitica-assets.s3.amazonaws.com/mobileApp/images/quest_rat.png', 1200, 25, 150, 400, 1),
  (86, 'triceratops', 'Triceratops esmagador', 'https://habitica-assets.s3.amazonaws.com/mobileApp/images/quest_triceratops.png', 1200, 25, 150, 400, 1),
  (87, 'ghost_stag', 'Veado Fantasma', 'https://habitica-assets.s3.amazonaws.com/mobileApp/images/quest_ghost_stag.png', 1200, 25, 150, 400, 1),
  (88, 'solarSystem', 'Distraçoides', 'https://habitica-assets.s3.amazonaws.com/mobileApp/images/quest_solarSystem.gif', 1500, 25, 180, 475, 2),
  (89, 'lostMasterclasser2', 'O Evazivo', 'https://habitica-assets.s3.amazonaws.com/mobileApp/images/quest_lostMasterclasser2.png', 1500, 25, 180, 475, 2),
  (90, 'moonstone2', 'A Necromante', 'https://habitica-assets.s3.amazonaws.com/mobileApp/images/quest_moonstone2.png', 1500, 28, 186, 495, 2),
  (91, 'vice3', 'Vício, o Dragão Sombrio', '/sprites/quest_vice3.png', 1500, 28, 186, 495, 2),
  (92, 'goldenknight3', 'O Cavaleiro de Ferro', 'https://habitica-assets.s3.amazonaws.com/mobileApp/images/quest_goldenknight3.png', 1700, 31, 212, 565, 2),
  (93, 'lostMasterclasser3', 'Enxame de caveiras do vazio', 'https://habitica-assets.s3.amazonaws.com/mobileApp/images/quest_lostMasterclasser3.png', 2000, 28, 236, 620, 2),
  (94, 'moonstone3', 'Necro-Vício', 'https://habitica-assets.s3.amazonaws.com/mobileApp/images/quest_moonstone3.png', 2000, 31, 242, 640, 2),
  (95, 'lostMasterclasser4', 'Anti''zinnya', 'https://habitica-assets.s3.amazonaws.com/mobileApp/images/quest_lostMasterclasser4.gif', 3000, 34, 348, 910, 2),
  (96, 'stressbeast', 'O Abominável Monstro do Stress', 'https://habitica-assets.s3.amazonaws.com/mobileApp/images/quest_stressbeast.png', 5000, 16, 512, 1290, 2),
  (97, 'dilatory', 'O Terrível Adiadragão de Dilatória', 'https://habitica-assets.s3.amazonaws.com/mobileApp/images/quest_dilatory.png', 7500, 16, 762, 1915, 2),
  (98, 'burnout', 'Burnout', 'https://habitica-assets.s3.amazonaws.com/mobileApp/images/Pet-Phoenix-Base.png', 10000, 25, 1030, 2600, 2),
  (99, 'dysheartener', 'O Descoraçador', 'https://habitica-assets.s3.amazonaws.com/mobileApp/images/quest_dysheartener.png', 12500, 18, 1265, 3175, 2)
on conflict (idx) do update set id = excluded.id, name = excluded.name, sprite = excluded.sprite, max_hp = excluded.max_hp, attack = excluded.attack, reward_gold = excluded.reward_gold, reward_xp = excluded.reward_xp, drop_count = excluded.drop_count;

insert into public.game_boss_catalog (idx, id, name, sprite, max_hp, attack, reward_gold, reward_xp, drop_count) values
  (100, 'bewilder', 'O Desnorteador', 'https://habitica-assets.s3.amazonaws.com/mobileApp/images/quest_bewilder.png', 15000, 16, 1512, 3790, 2)
on conflict (idx) do update set id = excluded.id, name = excluded.name, sprite = excluded.sprite, max_hp = excluded.max_hp, attack = excluded.attack, reward_gold = excluded.reward_gold, reward_xp = excluded.reward_xp, drop_count = excluded.drop_count;

create table if not exists public.game_gear_catalog (
  id text primary key,
  name text not null,
  slot text not null,
  hero_class text not null,
  two_handed boolean not null default false,
  price integer not null,
  str integer not null default 0,
  int integer not null default 0,
  con integer not null default 0,
  per integer not null default 0,
  rarity text not null,
  drop_only boolean not null default false
);

insert into public.game_gear_catalog (id, name, slot, hero_class, two_handed, price, str, int, con, per, rarity, drop_only) values
  ('weapon_healer_0', 'Bastão do Noviço', 'weapon', 'healer', false, 10, 0, 0, 0, 0, 'common', false),
  ('weapon_healer_1', 'Bastão do Acólito', 'weapon', 'healer', false, 42, 0, 1, 2, 0, 'common', false),
  ('weapon_healer_2', 'Bastão de Quartzo', 'weapon', 'healer', false, 42, 0, 1, 2, 0, 'common', false),
  ('weapon_healer_3', 'Bastão de Ametista', 'weapon', 'healer', false, 56, 1, 1, 2, 0, 'common', false),
  ('weapon_healer_4', 'Bastão do Médico', 'weapon', 'healer', false, 126, 1, 3, 5, 0, 'uncommon', false),
  ('weapon_healer_5', 'Cetro Majestoso', 'weapon', 'healer', false, 168, 2, 3, 6, 1, 'uncommon', false),
  ('weapon_healer_6', 'Cetro Dourado', 'weapon', 'healer', false, 238, 3, 5, 8, 1, 'rare', false),
  ('weapon_wizard_0', 'Cajado de Aprendiz', 'weapon', 'wizard', true, 10, 0, 0, 0, 0, 'common', false),
  ('weapon_wizard_1', 'Cajado de Madeira', 'weapon', 'wizard', true, 56, 0, 2, 1, 1, 'common', false),
  ('weapon_wizard_2', 'Cajado de Joias', 'weapon', 'wizard', true, 280, 1, 10, 3, 6, 'rare', false),
  ('weapon_wizard_3', 'Cajado de Ferro', 'weapon', 'wizard', true, 322, 1, 12, 3, 7, 'rare', false),
  ('weapon_wizard_4', 'Cajado de Latão', 'weapon', 'wizard', true, 322, 1, 12, 3, 7, 'rare', false),
  ('weapon_wizard_5', 'Cajado do Arquimago', 'weapon', 'wizard', true, 322, 1, 12, 3, 7, 'rare', false),
  ('weapon_wizard_6', 'Cajado Dourado', 'weapon', 'wizard', true, 616, 2, 22, 7, 13, 'legendary', true),
  ('weapon_rogue_0', 'Adaga', 'weapon', 'rogue', false, 10, 0, 0, 0, 0, 'common', false),
  ('weapon_rogue_1', 'Espada Curta', 'weapon', 'rogue', false, 42, 1, 0, 0, 2, 'common', false),
  ('weapon_rogue_2', 'Cimitarra', 'weapon', 'rogue', false, 42, 1, 0, 0, 2, 'common', false),
  ('weapon_rogue_3', 'Kukri', 'weapon', 'rogue', false, 56, 1, 0, 1, 2, 'common', false),
  ('weapon_rogue_4', 'Nunchaku', 'weapon', 'rogue', false, 56, 1, 0, 1, 2, 'common', false),
  ('weapon_rogue_5', 'Ninjato', 'weapon', 'rogue', false, 168, 3, 1, 2, 6, 'uncommon', false),
  ('weapon_rogue_6', 'Espada Garra de Tigre', 'weapon', 'rogue', false, 238, 5, 1, 3, 8, 'rare', false),
  ('weapon_warrior_0', 'Espada de Treinamento', 'weapon', 'warrior', false, 1, 0, 0, 0, 0, 'common', false),
  ('weapon_warrior_1', 'Espada', 'weapon', 'warrior', false, 42, 2, 0, 1, 0, 'common', false),
  ('weapon_warrior_2', 'Machado', 'weapon', 'warrior', false, 56, 2, 0, 1, 1, 'common', false),
  ('weapon_warrior_3', 'Estrela da Manhã', 'weapon', 'warrior', false, 126, 5, 0, 3, 1, 'uncommon', false),
  ('weapon_warrior_4', 'Espada de Safira', 'weapon', 'warrior', false, 238, 8, 1, 5, 3, 'rare', false),
  ('weapon_warrior_5', 'Espada de Rubi', 'weapon', 'warrior', false, 252, 9, 1, 5, 3, 'rare', false),
  ('weapon_warrior_6', 'Espada Dourada', 'weapon', 'warrior', false, 420, 15, 2, 9, 4, 'legendary', true),
  ('weapon_special_0', 'Lâmina das Almas das Trevas', 'weapon', 'cosmetic', false, 150, 22, 0, 0, 0, 'epic', true),
  ('weapon_special_1', 'Lâmina de Cristal', 'weapon', 'cosmetic', false, 170, 6, 6, 5, 5, 'epic', true),
  ('weapon_special_2', 'Lança do Dragão de Stephen Weber', 'weapon', 'cosmetic', false, 200, 13, 0, 0, 12, 'legendary', true),
  ('weapon_special_3', 'Estrela da Manhã Esmagadora de Mustaine', 'weapon', 'cosmetic', false, 200, 9, 8, 8, 0, 'legendary', true),
  ('weapon_special_critical', 'Martelo da Destruição de Bugs Críticos', 'weapon', 'cosmetic', false, 200, 13, 0, 0, 12, 'legendary', true),
  ('weapon_special_takeThis', 'Espada Take This', 'weapon', 'cosmetic', false, 120, 6, 6, 5, 5, 'epic', true),
  ('weapon_special_tridentOfCrashingTides', 'Tridente da Maré Absoluta', 'weapon', 'cosmetic', false, 130, 0, 15, 0, 0, 'rare', false),
  ('weapon_special_taskwoodsLantern', 'Lanterna de Matarefa', 'weapon', 'cosmetic', true, 130, 0, 13, 0, 12, 'rare', false),
  ('weapon_special_bardInstrument', 'Alaúde Bardo', 'weapon', 'cosmetic', true, 48, 0, 4, 0, 4, 'common', false),
  ('weapon_special_lunarScythe', 'Foice Lunar', 'weapon', 'cosmetic', true, 130, 7, 0, 0, 7, 'uncommon', false),
  ('weapon_special_mammothRiderSpear', 'Lança do Cavaleiro de Mamute', 'weapon', 'cosmetic', false, 130, 0, 15, 0, 0, 'rare', false),
  ('weapon_special_roguishRainbowMessage', 'Mensagem do Pirata Arco-Íris', 'weapon', 'cosmetic', false, 130, 0, 0, 0, 15, 'rare', false),
  ('weapon_special_pageBanner', 'Banner do Web-Pajem', 'weapon', 'cosmetic', false, 96, 16, 0, 0, 0, 'rare', false),
  ('weapon_special_skeletonKey', 'A Chave Mestra', 'weapon', 'cosmetic', false, 96, 0, 0, 16, 0, 'rare', false),
  ('weapon_special_nomadsScimitar', 'Cimitarra do Nômade', 'weapon', 'cosmetic', false, 96, 0, 16, 0, 0, 'rare', false),
  ('weapon_special_fencingFoil', 'Lâmina de Esgrima', 'weapon', 'cosmetic', false, 96, 16, 0, 0, 0, 'rare', false),
  ('weapon_special_tachi', 'Tachi', 'weapon', 'cosmetic', false, 102, 17, 0, 0, 0, 'rare', false),
  ('weapon_special_aetherCrystals', 'Cristais Etéreos', 'weapon', 'cosmetic', true, 175, 11, 11, 10, 10, 'legendary', true),
  ('weapon_special_yeti', 'Lança de Domador de Iéti', 'weapon', 'warrior', false, 252, 9, 1, 5, 3, 'rare', false),
  ('weapon_special_ski', 'Bastão de Assa-ski-no', 'weapon', 'rogue', false, 168, 3, 1, 2, 6, 'uncommon', false),
  ('weapon_special_candycane', 'Cajado de Bastão Doce', 'weapon', 'wizard', true, 322, 1, 12, 3, 7, 'rare', false),
  ('weapon_special_snowflake', 'Varinha Floco de Neve', 'weapon', 'healer', false, 182, 2, 4, 6, 1, 'rare', false),
  ('weapon_special_springRogue', 'Garras de Gancho', 'weapon', 'rogue', false, 56, 1, 0, 1, 2, 'common', false),
  ('weapon_special_springWarrior', 'Espada de Cenoura', 'weapon', 'warrior', false, 252, 9, 1, 5, 3, 'rare', false),
  ('weapon_special_springMage', 'Cajado de Queijo-Suíço', 'weapon', 'wizard', true, 322, 1, 12, 3, 7, 'rare', false),
  ('weapon_special_springHealer', 'Osso Encantador', 'weapon', 'healer', false, 182, 2, 4, 6, 1, 'rare', false),
  ('weapon_special_summerRogue', 'Cutelo de Pirata', 'weapon', 'rogue', false, 56, 1, 0, 1, 2, 'common', false),
  ('weapon_special_summerWarrior', 'Fatiador dos Mares', 'weapon', 'warrior', false, 252, 9, 1, 5, 3, 'rare', false),
  ('weapon_special_summerMage', 'Apanhador de Algas', 'weapon', 'wizard', true, 350, 1, 13, 4, 7, 'rare', false),
  ('weapon_special_summerHealer', 'Varinha das Superfícies', 'weapon', 'healer', false, 182, 2, 4, 6, 1, 'rare', false),
  ('weapon_special_fallRogue', 'Estaca de Prata', 'weapon', 'rogue', false, 56, 1, 0, 1, 2, 'common', false),
  ('weapon_special_fallWarrior', 'Pinça Agarradora Científica', 'weapon', 'warrior', false, 252, 9, 1, 5, 3, 'rare', false),
  ('weapon_special_fallMage', 'Vassoura Mágica', 'weapon', 'wizard', true, 350, 1, 13, 4, 7, 'rare', false),
  ('weapon_special_fallHealer', 'Varinha do Escaravelho', 'weapon', 'healer', false, 182, 2, 4, 6, 1, 'rare', false),
  ('weapon_special_winter2015Rogue', 'Estaca de Gelo', 'weapon', 'rogue', false, 56, 1, 0, 1, 2, 'common', false),
  ('weapon_special_winter2015Warrior', 'Espada de Goma', 'weapon', 'warrior', false, 252, 9, 1, 5, 3, 'rare', false),
  ('weapon_special_winter2015Mage', 'Cajado de Inverno Iluminado', 'weapon', 'wizard', true, 350, 1, 13, 4, 7, 'rare', false),
  ('weapon_special_winter2015Healer', 'Cetro Alentador', 'weapon', 'healer', false, 182, 2, 4, 6, 1, 'rare', false),
  ('weapon_special_spring2015Rogue', 'Guinchado Explosivo', 'weapon', 'rogue', false, 70, 2, 0, 1, 2, 'common', false),
  ('weapon_special_spring2015Warrior', 'Clava de Osso', 'weapon', 'warrior', false, 252, 9, 1, 5, 3, 'rare', false),
  ('weapon_special_spring2015Mage', 'Varinha de Mágico', 'weapon', 'wizard', true, 350, 1, 13, 4, 7, 'rare', false),
  ('weapon_special_spring2015Healer', 'Matraca de Gato', 'weapon', 'healer', false, 182, 2, 4, 6, 1, 'rare', false),
  ('weapon_special_summer2015Rogue', 'Coral Atirador', 'weapon', 'rogue', false, 70, 2, 0, 1, 2, 'common', false),
  ('weapon_special_summer2015Warrior', 'Peixe-Espada Solar', 'weapon', 'warrior', false, 266, 9, 1, 6, 3, 'epic', true),
  ('weapon_special_summer2015Mage', 'Cajado do Vidente', 'weapon', 'wizard', true, 350, 1, 13, 4, 7, 'rare', false),
  ('weapon_special_summer2015Healer', 'Varinha das Ondas', 'weapon', 'healer', false, 196, 2, 4, 7, 1, 'rare', false),
  ('weapon_special_fall2015Rogue', 'Machado de Morcego', 'weapon', 'rogue', false, 70, 2, 0, 1, 2, 'common', false),
  ('weapon_special_fall2015Warrior', 'Placa de Madeira', 'weapon', 'warrior', false, 266, 9, 1, 6, 3, 'epic', true),
  ('weapon_special_fall2015Mage', 'Fio Encantado', 'weapon', 'wizard', true, 350, 1, 13, 4, 7, 'rare', false),
  ('weapon_special_fall2015Healer', 'Poção de Limo do Pântano', 'weapon', 'healer', false, 196, 2, 4, 7, 1, 'rare', false),
  ('weapon_special_winter2016Rogue', 'Caneca de Chocolate Quente', 'weapon', 'rogue', false, 70, 2, 0, 1, 2, 'common', false),
  ('weapon_special_winter2016Warrior', 'Pá Robusta', 'weapon', 'warrior', false, 266, 9, 1, 6, 3, 'epic', true),
  ('weapon_special_winter2016Mage', 'Snowboard Mágico', 'weapon', 'wizard', true, 350, 1, 13, 4, 7, 'rare', false),
  ('weapon_special_winter2016Healer', 'Canhão de Confetes', 'weapon', 'healer', false, 196, 2, 4, 7, 1, 'rare', false),
  ('weapon_special_spring2016Rogue', 'Bolas de Fogo', 'weapon', 'rogue', false, 70, 2, 0, 1, 2, 'common', false),
  ('weapon_special_spring2016Warrior', 'Marreta de Queijo', 'weapon', 'warrior', false, 280, 10, 1, 6, 3, 'epic', true),
  ('weapon_special_spring2016Mage', 'Cajado de Sinos', 'weapon', 'wizard', true, 350, 1, 13, 4, 7, 'rare', false),
  ('weapon_special_spring2016Healer', 'Varinha de Flor da Primavera', 'weapon', 'healer', false, 196, 2, 4, 7, 1, 'rare', false),
  ('weapon_special_summer2016Rogue', 'Varinha Elétrica', 'weapon', 'rogue', false, 70, 2, 0, 1, 2, 'common', false),
  ('weapon_special_summer2016Warrior', 'Espada Adunca', 'weapon', 'warrior', false, 280, 10, 1, 6, 3, 'epic', true),
  ('weapon_special_summer2016Mage', 'Bastão de Espuma do Mar', 'weapon', 'wizard', true, 350, 1, 13, 4, 7, 'rare', false),
  ('weapon_special_summer2016Healer', 'Tridente Curativo', 'weapon', 'healer', false, 196, 2, 4, 7, 1, 'rare', false),
  ('weapon_special_fall2016Rogue', 'Adaga Picada de Aranha', 'weapon', 'rogue', false, 70, 2, 0, 1, 2, 'common', false),
  ('weapon_special_fall2016Warrior', 'Raízes Atacantes', 'weapon', 'warrior', false, 280, 10, 1, 6, 3, 'epic', true),
  ('weapon_special_fall2016Mage', 'Orbe Sinistro', 'weapon', 'wizard', true, 364, 1, 13, 4, 8, 'rare', false),
  ('weapon_special_fall2016Healer', 'Serpente Venenosa', 'weapon', 'healer', false, 196, 2, 4, 7, 1, 'rare', false),
  ('weapon_special_winter2017Rogue', 'Machado de Gelo', 'weapon', 'rogue', false, 70, 2, 0, 1, 2, 'common', false),
  ('weapon_special_winter2017Warrior', 'Bastão do Poder', 'weapon', 'warrior', false, 280, 10, 1, 6, 3, 'epic', true),
  ('weapon_special_winter2017Mage', 'Cajado de Cristal do Lobo Invernal', 'weapon', 'wizard', true, 364, 1, 13, 4, 8, 'rare', false),
  ('weapon_special_winter2017Healer', 'Varinha Açucarada', 'weapon', 'healer', false, 196, 2, 4, 7, 1, 'rare', false),
  ('weapon_special_spring2017Rogue', 'Cenouspada', 'weapon', 'rogue', false, 70, 2, 0, 1, 2, 'common', false),
  ('weapon_special_spring2017Warrior', 'Chicote Emplumado', 'weapon', 'warrior', false, 280, 10, 1, 6, 3, 'epic', true),
  ('weapon_special_spring2017Mage', 'Varinha Mágica Elegante', 'weapon', 'wizard', true, 364, 1, 13, 4, 8, 'rare', false),
  ('weapon_special_spring2017Healer', 'Varinha de Ovo', 'weapon', 'healer', false, 196, 2, 4, 7, 1, 'rare', false),
  ('weapon_special_summer2017Rogue', 'Nadadeira de Dragão Marinho', 'weapon', 'rogue', false, 84, 2, 0, 1, 3, 'common', false),
  ('weapon_special_summer2017Warrior', 'Poderosíssimo Guarda-Sol', 'weapon', 'warrior', false, 280, 10, 1, 6, 3, 'epic', true),
  ('weapon_special_summer2017Mage', 'Chicotes do Turbilhão', 'weapon', 'wizard', true, 364, 1, 13, 4, 8, 'rare', false),
  ('weapon_special_summer2017Healer', 'Varinha de Pérola', 'weapon', 'healer', false, 196, 2, 4, 7, 1, 'rare', false),
  ('weapon_special_fall2017Rogue', 'Maça de Maçã Doce', 'weapon', 'rogue', false, 84, 2, 0, 1, 3, 'common', false),
  ('weapon_special_fall2017Warrior', 'Lança de Doce de Milho', 'weapon', 'warrior', false, 280, 10, 1, 6, 3, 'epic', true),
  ('weapon_special_fall2017Mage', 'Cajado Assustador', 'weapon', 'wizard', true, 364, 1, 13, 4, 8, 'rare', false),
  ('weapon_special_fall2017Healer', 'Candelabro Arrepiante', 'weapon', 'healer', false, 196, 2, 4, 7, 1, 'rare', false),
  ('weapon_special_winter2018Rogue', 'Bengala de Hortelã', 'weapon', 'rogue', false, 84, 2, 0, 1, 3, 'common', false),
  ('weapon_special_winter2018Warrior', 'Martelo Festivo', 'weapon', 'warrior', false, 294, 11, 1, 6, 3, 'epic', true),
  ('weapon_special_winter2018Mage', 'Confete de Fim de Ano', 'weapon', 'wizard', true, 392, 1, 14, 4, 9, 'epic', true),
  ('weapon_special_winter2018Healer', 'Varinha de Visco', 'weapon', 'healer', false, 196, 2, 4, 7, 1, 'rare', false),
  ('weapon_special_spring2018Rogue', 'Junco Vigoroso', 'weapon', 'rogue', false, 84, 2, 0, 1, 3, 'common', false),
  ('weapon_special_spring2018Warrior', 'Machado da Alvorada', 'weapon', 'warrior', false, 294, 11, 1, 6, 3, 'epic', true),
  ('weapon_special_spring2018Mage', 'Bastão de Tulipa', 'weapon', 'wizard', true, 392, 1, 14, 4, 9, 'epic', true),
  ('weapon_special_spring2018Healer', 'Bastão de Granada', 'weapon', 'healer', false, 196, 2, 4, 7, 1, 'rare', false),
  ('weapon_special_summer2018Rogue', 'Vara de Pescar', 'weapon', 'rogue', false, 84, 2, 0, 1, 3, 'common', false),
  ('weapon_special_summer2018Warrior', 'Lança do Peixe Betta', 'weapon', 'warrior', false, 294, 11, 1, 6, 3, 'epic', true),
  ('weapon_special_summer2018Mage', 'Barbatanas Rajadas de Leão-Maguinho', 'weapon', 'wizard', true, 392, 1, 14, 4, 9, 'epic', true),
  ('weapon_special_summer2018Healer', 'Tridente do Monarca Atlântico', 'weapon', 'healer', false, 196, 2, 4, 7, 1, 'rare', false),
  ('weapon_special_fall2018Rogue', 'Frasco da Clareza', 'weapon', 'rogue', false, 98, 2, 0, 1, 4, 'uncommon', false),
  ('weapon_special_fall2018Warrior', 'Chicote do Minotauro', 'weapon', 'warrior', false, 294, 11, 1, 6, 3, 'epic', true),
  ('weapon_special_fall2018Mage', 'Cajado da Doçura', 'weapon', 'wizard', true, 406, 1, 15, 4, 9, 'epic', true),
  ('weapon_special_fall2018Healer', 'Cajado Faminto', 'weapon', 'healer', false, 210, 2, 5, 7, 1, 'rare', false),
  ('weapon_special_winter2019Rogue', 'Buquê de Flor-do-Natal', 'weapon', 'rogue', false, 98, 2, 0, 1, 4, 'uncommon', false),
  ('weapon_special_winter2019Warrior', 'Alabarda de Floco de Neve', 'weapon', 'warrior', false, 294, 11, 1, 6, 3, 'epic', true),
  ('weapon_special_winter2019Mage', 'Cajado do Dragão Ardente', 'weapon', 'wizard', true, 406, 1, 15, 4, 9, 'epic', true),
  ('weapon_special_winter2019Healer', 'Varinha Invernal', 'weapon', 'healer', false, 210, 2, 5, 7, 1, 'rare', false),
  ('weapon_special_spring2019Rogue', 'Relâmpago', 'weapon', 'rogue', false, 98, 2, 0, 1, 4, 'uncommon', false),
  ('weapon_special_spring2019Warrior', 'Espada de Caule', 'weapon', 'warrior', false, 294, 11, 1, 6, 3, 'epic', true),
  ('weapon_special_spring2019Mage', 'Cajado de Âmbar', 'weapon', 'wizard', true, 406, 1, 15, 4, 9, 'epic', true),
  ('weapon_special_spring2019Healer', 'Canção de Primavera', 'weapon', 'healer', false, 210, 2, 5, 7, 1, 'rare', false),
  ('weapon_special_summer2019Rogue', 'Âncora Antiquada', 'weapon', 'rogue', false, 98, 2, 0, 1, 4, 'uncommon', false),
  ('weapon_special_summer2019Warrior', 'Coral Vermelho', 'weapon', 'warrior', false, 308, 11, 1, 7, 3, 'epic', true),
  ('weapon_special_summer2019Mage', 'Flor Brilhante', 'weapon', 'wizard', false, 224, 1, 8, 2, 5, 'rare', false),
  ('weapon_special_summer2019Healer', 'Varinha de Bolhas', 'weapon', 'healer', false, 210, 2, 5, 7, 1, 'rare', false),
  ('weapon_special_fall2019Rogue', 'Suporte Musical', 'weapon', 'rogue', false, 98, 2, 0, 1, 4, 'uncommon', false),
  ('weapon_special_fall2019Warrior', 'Tridente com Garras', 'weapon', 'warrior', false, 308, 11, 1, 7, 3, 'epic', true),
  ('weapon_special_fall2019Mage', 'Cajado Caolho', 'weapon', 'wizard', true, 406, 1, 15, 4, 9, 'epic', true),
  ('weapon_special_fall2019Healer', 'Filactério Assustador', 'weapon', 'healer', false, 210, 2, 5, 7, 1, 'rare', false),
  ('weapon_special_ks2019', 'Gládio do Grifo Mítico', 'weapon', 'cosmetic', false, 120, 22, 0, 0, 0, 'epic', true),
  ('weapon_special_winter2020Rogue', 'Haste de Lanterna', 'weapon', 'rogue', false, 98, 2, 0, 1, 4, 'uncommon', false),
  ('weapon_special_winter2020Warrior', 'Pinha Pontuda de Coníferas', 'weapon', 'warrior', false, 308, 11, 1, 7, 3, 'epic', true),
  ('weapon_special_winter2020Mage', 'Ondas Sonoras Vibrantes', 'weapon', 'wizard', true, 406, 1, 15, 4, 9, 'epic', true),
  ('weapon_special_winter2020Healer', 'Cetro de Cravo', 'weapon', 'healer', false, 210, 2, 5, 7, 1, 'rare', false),
  ('weapon_special_spring2020Rogue', 'Lâmina de Lazurita', 'weapon', 'rogue', false, 98, 2, 0, 1, 4, 'uncommon', false),
  ('weapon_special_spring2020Warrior', 'Asa Afiada', 'weapon', 'warrior', false, 308, 11, 1, 7, 3, 'epic', true),
  ('weapon_special_spring2020Mage', 'Pingos de Chuva', 'weapon', 'wizard', true, 420, 2, 15, 4, 9, 'epic', true)
on conflict (id) do update set name = excluded.name, slot = excluded.slot, hero_class = excluded.hero_class, two_handed = excluded.two_handed, price = excluded.price, str = excluded.str, int = excluded.int, con = excluded.con, per = excluded.per, rarity = excluded.rarity, drop_only = excluded.drop_only;

insert into public.game_gear_catalog (id, name, slot, hero_class, two_handed, price, str, int, con, per, rarity, drop_only) values
  ('weapon_special_spring2020Healer', 'Cajado de Lírios', 'weapon', 'healer', false, 210, 2, 5, 7, 1, 'rare', false),
  ('weapon_special_summer2020Rogue', 'Espada de Presa', 'weapon', 'rogue', false, 98, 2, 0, 1, 4, 'uncommon', false),
  ('weapon_special_summer2020Warrior', 'Anzol', 'weapon', 'warrior', false, 308, 11, 1, 7, 3, 'epic', true),
  ('weapon_special_summer2020Mage', 'Remo Poderoso', 'weapon', 'wizard', true, 420, 2, 15, 4, 9, 'epic', true),
  ('weapon_special_summer2020Healer', 'Vara de Vidro Fosco', 'weapon', 'healer', false, 210, 2, 5, 7, 1, 'rare', false),
  ('weapon_special_fall2020Rogue', 'Katar Afiada', 'weapon', 'rogue', false, 98, 2, 0, 1, 4, 'uncommon', false),
  ('weapon_special_fall2020Warrior', 'Espada de Espectro', 'weapon', 'warrior', false, 308, 11, 1, 7, 3, 'epic', true),
  ('weapon_special_fall2020Mage', 'Três Visões', 'weapon', 'wizard', true, 420, 2, 15, 4, 9, 'epic', true),
  ('weapon_special_fall2020Healer', 'Cano de Casulo', 'weapon', 'healer', false, 210, 2, 5, 7, 1, 'rare', false),
  ('weapon_special_winter2021Rogue', 'Mangual de Azevinho', 'weapon', 'rogue', false, 112, 2, 1, 1, 4, 'uncommon', false),
  ('weapon_special_winter2021Warrior', 'Poderosa Vara de Pesca', 'weapon', 'warrior', false, 308, 11, 1, 7, 3, 'epic', true),
  ('weapon_special_winter2021Mage', 'Fases Mágicas da Lua', 'weapon', 'wizard', true, 420, 2, 15, 4, 9, 'epic', true),
  ('weapon_special_winter2021Healer', 'Cajado Flangeado em Flocos', 'weapon', 'healer', false, 210, 2, 5, 7, 1, 'rare', false),
  ('weapon_special_spring2021Rogue', 'Desabrochar das Flores Gêmeas', 'weapon', 'rogue', false, 112, 2, 1, 1, 4, 'uncommon', false),
  ('weapon_special_spring2021Warrior', 'Martelo do Sol', 'weapon', 'warrior', false, 322, 12, 1, 7, 3, 'epic', true),
  ('weapon_special_spring2021Mage', 'Pluma de Cisne', 'weapon', 'wizard', true, 420, 2, 15, 4, 9, 'epic', true),
  ('weapon_special_spring2021Healer', 'Galho de Salgueiro', 'weapon', 'healer', false, 210, 2, 5, 7, 1, 'rare', false),
  ('weapon_special_summer2021Rogue', 'Tentáculos de Anêmona', 'weapon', 'rogue', false, 112, 2, 1, 1, 4, 'uncommon', false),
  ('weapon_special_summer2021Warrior', 'Lâmina d''Água', 'weapon', 'warrior', false, 322, 12, 1, 7, 3, 'epic', true),
  ('weapon_special_summer2021Mage', 'Cajado Nautiloide', 'weapon', 'wizard', true, 448, 2, 16, 5, 9, 'epic', true),
  ('weapon_special_summer2021Healer', 'Cajado de Milho', 'weapon', 'healer', false, 210, 2, 5, 7, 1, 'rare', false),
  ('weapon_special_fall2021Rogue', 'Gosma Gotejante', 'weapon', 'rogue', false, 112, 2, 1, 1, 4, 'uncommon', false),
  ('weapon_special_fall2021Warrior', 'Machado do Cavaleiro', 'weapon', 'warrior', false, 322, 12, 1, 7, 3, 'epic', true),
  ('weapon_special_fall2021Mage', 'Cajado de Pensamento Puro', 'weapon', 'wizard', true, 448, 2, 16, 5, 9, 'epic', true),
  ('weapon_special_fall2021Healer', 'Varinha da Invocação', 'weapon', 'healer', false, 224, 2, 5, 8, 1, 'rare', false),
  ('weapon_special_winter2022Rogue', 'Fogos de Estrela Cadente', 'weapon', 'rogue', false, 112, 2, 1, 1, 4, 'uncommon', false),
  ('weapon_special_winter2022Warrior', 'Bengala Doce Afiada', 'weapon', 'warrior', false, 322, 12, 1, 7, 3, 'epic', true),
  ('weapon_special_winter2022Mage', 'Cajado de Romã', 'weapon', 'wizard', true, 448, 2, 16, 5, 9, 'epic', true),
  ('weapon_special_winter2022Healer', 'Varinha Gelo Cristalino', 'weapon', 'healer', false, 224, 2, 5, 8, 1, 'rare', false),
  ('weapon_special_spring2022Rogue', 'Tacha de Brinco Gigante', 'weapon', 'rogue', false, 112, 2, 1, 1, 4, 'uncommon', false),
  ('weapon_special_spring2022Warrior', 'Guarda-Chuva Invertido', 'weapon', 'warrior', false, 322, 12, 1, 7, 3, 'epic', true),
  ('weapon_special_spring2022Mage', 'Cajado de Forsítea', 'weapon', 'wizard', true, 448, 2, 16, 5, 9, 'epic', true),
  ('weapon_special_spring2022Healer', 'Varinha de Peridoto', 'weapon', 'healer', false, 224, 2, 5, 8, 1, 'rare', false),
  ('weapon_special_summer2022Rogue', 'Garra de Caranguejo', 'weapon', 'rogue', false, 112, 2, 1, 1, 4, 'uncommon', false),
  ('weapon_special_summer2022Warrior', 'Ciclone Rodopiante', 'weapon', 'warrior', false, 322, 12, 1, 7, 3, 'epic', true),
  ('weapon_special_summer2022Mage', 'Bastão de Arraia', 'weapon', 'wizard', true, 448, 2, 16, 5, 9, 'epic', true),
  ('weapon_special_summer2022Healer', 'Bolhas Benéficas', 'weapon', 'healer', false, 224, 2, 5, 8, 1, 'rare', false),
  ('weapon_special_fall2022Rogue', 'Lâmina Pepino', 'weapon', 'rogue', false, 112, 2, 1, 1, 4, 'uncommon', false),
  ('weapon_special_fall2022Warrior', 'Espada Orc', 'weapon', 'warrior', false, 322, 12, 1, 7, 3, 'epic', true),
  ('weapon_special_fall2022Mage', 'Rajadas de Vento', 'weapon', 'wizard', true, 462, 2, 16, 5, 10, 'epic', true),
  ('weapon_special_fall2022Healer', 'Olho Direito Observador', 'weapon', 'healer', false, 224, 2, 5, 8, 1, 'rare', false),
  ('weapon_special_winter2023Rogue', 'Faixa de Cetim Verde', 'weapon', 'rogue', false, 112, 2, 1, 1, 4, 'uncommon', false),
  ('weapon_special_winter2023Warrior', 'Lança Presa', 'weapon', 'warrior', false, 336, 12, 1, 7, 4, 'epic', true),
  ('weapon_special_winter2023Mage', 'Rapofogo', 'weapon', 'wizard', true, 462, 2, 16, 5, 10, 'epic', true),
  ('weapon_special_winter2023Healer', 'Jogando Guirlanda', 'weapon', 'healer', false, 224, 2, 5, 8, 1, 'rare', false),
  ('weapon_special_spring2023Rogue', 'Folha Mordiscada', 'weapon', 'rogue', false, 112, 2, 1, 1, 4, 'uncommon', false),
  ('weapon_special_spring2023Warrior', 'Florete de Beija-Flor', 'weapon', 'warrior', false, 336, 12, 1, 7, 4, 'epic', true),
  ('weapon_special_spring2023Mage', 'Pedra da Lua Mágica', 'weapon', 'wizard', true, 462, 2, 16, 5, 10, 'epic', true),
  ('weapon_special_spring2023Healer', 'Pólen de Lírio', 'weapon', 'healer', false, 224, 2, 5, 8, 1, 'rare', false),
  ('weapon_special_summer2023Rogue', 'Leque Lebiste', 'weapon', 'rogue', false, 112, 2, 1, 1, 4, 'uncommon', false),
  ('weapon_special_summer2023Warrior', 'Espada Elemental da Água', 'weapon', 'warrior', false, 336, 12, 1, 7, 4, 'epic', true),
  ('weapon_special_summer2023Mage', 'Peixes', 'weapon', 'wizard', true, 462, 2, 16, 5, 10, 'epic', true),
  ('weapon_special_summer2023Healer', 'Alga Balançando', 'weapon', 'healer', false, 224, 2, 5, 8, 1, 'rare', false),
  ('weapon_special_fall2023Rogue', 'Colher Sobrenatural de Sopa', 'weapon', 'rogue', false, 112, 2, 1, 1, 4, 'uncommon', false),
  ('weapon_special_fall2023Healer', 'Martelo Gigante de Tronco', 'weapon', 'healer', false, 224, 2, 5, 8, 1, 'rare', false),
  ('weapon_special_fall2023Warrior', 'Pipoca Saborosa', 'weapon', 'warrior', false, 350, 13, 1, 7, 4, 'legendary', true),
  ('weapon_special_fall2023Mage', 'Cajado Brilhante', 'weapon', 'wizard', true, 462, 2, 16, 5, 10, 'epic', true),
  ('weapon_special_winter2024Rogue', 'Bracelete de Coruja das Neves', 'weapon', 'rogue', false, 112, 2, 1, 1, 4, 'uncommon', false),
  ('weapon_special_winter2024Healer', 'Tocha', 'weapon', 'healer', false, 224, 2, 5, 8, 1, 'rare', false),
  ('weapon_special_winter2024Warrior', 'Clava de Doces', 'weapon', 'warrior', false, 350, 13, 1, 7, 4, 'legendary', true),
  ('weapon_special_winter2024Mage', 'Varinha de Narval', 'weapon', 'wizard', true, 490, 2, 18, 5, 10, 'epic', true),
  ('weapon_special_spring2024Warrior', 'Lança de Fluorita', 'weapon', 'warrior', false, 364, 13, 1, 8, 4, 'legendary', true),
  ('weapon_special_spring2024Mage', 'Cajado de Hibisco', 'weapon', 'wizard', true, 490, 2, 18, 5, 10, 'epic', true),
  ('weapon_special_spring2024Healer', 'Varinha de Pena do Pássaro Azul', 'weapon', 'healer', false, 224, 2, 5, 8, 1, 'rare', false),
  ('weapon_special_spring2024Rogue', 'Lâmina Prateada', 'weapon', 'rogue', false, 112, 2, 1, 1, 4, 'uncommon', false),
  ('weapon_special_summer2024Warrior', 'Cortador de Dentes de Tubarão-Baleia', 'weapon', 'warrior', false, 364, 13, 1, 8, 4, 'legendary', true),
  ('weapon_special_summer2024Mage', 'Varinha da Anêmona do Mar', 'weapon', 'wizard', true, 490, 2, 18, 5, 10, 'epic', true),
  ('weapon_special_summer2024Healer', 'Cajado do Caramujo Marinho', 'weapon', 'healer', false, 224, 2, 5, 8, 1, 'rare', false),
  ('weapon_special_summer2024Rogue', 'Tridente Nudibrânquio', 'weapon', 'rogue', false, 112, 2, 1, 1, 4, 'uncommon', false),
  ('weapon_special_fall2024Warrior', 'Espada De Fogo', 'weapon', 'warrior', false, 378, 14, 1, 8, 4, 'legendary', true),
  ('weapon_special_fall2024Mage', 'Staff de Outro Mundo', 'weapon', 'wizard', true, 504, 2, 18, 5, 11, 'legendary', true),
  ('weapon_special_fall2024Healer', 'Foice Espacial', 'weapon', 'healer', false, 224, 2, 5, 8, 1, 'rare', false),
  ('weapon_special_fall2024Rogue', 'Varinha de fita', 'weapon', 'rogue', false, 112, 2, 1, 1, 4, 'uncommon', false),
  ('weapon_special_winter2025Warrior', 'Machado do Guerreiro Alce', 'weapon', 'warrior', false, 378, 14, 1, 8, 4, 'legendary', true),
  ('weapon_special_winter2025Mage', 'Exibição de luzes do norte', 'weapon', 'wizard', true, 532, 2, 19, 6, 11, 'legendary', true),
  ('weapon_special_winter2025Healer', 'Varinha de condão', 'weapon', 'healer', false, 238, 3, 5, 8, 1, 'rare', false),
  ('weapon_special_winter2025Rogue', 'Explosão de Flocos de Neve', 'weapon', 'rogue', false, 112, 2, 1, 1, 4, 'uncommon', false),
  ('weapon_special_spring2025Warrior', 'Cimitarra do Sol', 'weapon', 'warrior', false, 378, 14, 1, 8, 4, 'legendary', true),
  ('weapon_special_spring2025Rogue', 'Mangual de Ponta de Cristal', 'weapon', 'rogue', false, 112, 2, 1, 1, 4, 'uncommon', false),
  ('weapon_special_spring2025Healer', 'Cajado de Flor Pluma', 'weapon', 'healer', false, 238, 3, 5, 8, 1, 'rare', false),
  ('weapon_special_spring2025Mage', 'Cajado de Louva-a-deus', 'weapon', 'wizard', true, 532, 2, 19, 6, 11, 'legendary', true),
  ('weapon_special_summer2025Warrior', 'Lança de Conchas', 'weapon', 'warrior', false, 392, 14, 1, 9, 4, 'legendary', true),
  ('weapon_special_summer2025Rogue', 'Tentáculo de Lula', 'weapon', 'rogue', false, 112, 2, 1, 1, 4, 'uncommon', false),
  ('weapon_special_summer2025Healer', 'Remo de Asa de Anjo Marinho', 'weapon', 'healer', false, 238, 3, 5, 8, 1, 'rare', false),
  ('weapon_special_summer2025Mage', 'Ramo Coral', 'weapon', 'wizard', true, 546, 2, 19, 6, 12, 'legendary', true),
  ('weapon_special_fall2025Warrior', 'Machado de Pé Grande', 'weapon', 'warrior', false, 392, 14, 1, 9, 4, 'legendary', true),
  ('weapon_special_fall2025Mage', 'Machado do Fantasma Mascarado', 'weapon', 'wizard', true, 546, 2, 19, 6, 12, 'legendary', true),
  ('weapon_special_fall2025Healer', 'Machado Kobold', 'weapon', 'healer', false, 238, 3, 5, 8, 1, 'rare', false),
  ('weapon_special_fall2025Rogue', 'Espada Esqueleto', 'weapon', 'rogue', false, 126, 3, 0, 1, 5, 'uncommon', false),
  ('weapon_special_winter2026Warrior', 'Foice de Gelo', 'weapon', 'warrior', false, 392, 14, 1, 9, 4, 'legendary', true),
  ('weapon_special_winter2026Mage', 'Cajado Candelabro', 'weapon', 'wizard', true, 574, 2, 21, 6, 12, 'legendary', true),
  ('weapon_special_winter2026Healer', 'Cajado Polar', 'weapon', 'healer', false, 238, 3, 5, 8, 1, 'rare', false),
  ('weapon_special_winter2026Rogue', 'Bastão de Esqui', 'weapon', 'rogue', false, 126, 3, 0, 1, 5, 'uncommon', false),
  ('weapon_special_spring2026Warrior', 'Poderoso Espadim Anfíbio', 'weapon', 'warrior', false, 406, 15, 1, 9, 4, 'legendary', true),
  ('weapon_special_spring2026Rogue', 'Galho Primaveril', 'weapon', 'rogue', false, 126, 3, 0, 1, 5, 'uncommon', false),
  ('weapon_special_spring2026Healer', 'Cajado do floco de neve', 'weapon', 'healer', false, 238, 3, 5, 8, 1, 'rare', false),
  ('weapon_special_spring2026Mage', 'Guardasol de Mastro de Fitas', 'weapon', 'wizard', true, 574, 2, 21, 6, 12, 'legendary', true),
  ('weapon_special_summer2026Warrior', 'Machete de Jacaré', 'weapon', 'warrior', false, 406, 15, 1, 9, 4, 'legendary', true),
  ('weapon_special_summer2026Rogue', 'Lâmina Tsunami', 'weapon', 'rogue', false, 126, 3, 0, 1, 5, 'uncommon', false),
  ('weapon_special_summer2026Healer', 'Lança do Arau', 'weapon', 'healer', false, 238, 3, 5, 8, 1, 'rare', false),
  ('weapon_special_summer2026Mage', 'Lança Tubarão Tigre', 'weapon', 'wizard', true, 588, 2, 21, 6, 13, 'legendary', true),
  ('weapon_special_fall2026Warrior', 'Lanterna da Abóbora Fantasma', 'weapon', 'warrior', false, 406, 15, 1, 9, 4, 'legendary', true),
  ('weapon_special_fall2026Rogue', 'Cajado Corvo Esquelético', 'weapon', 'rogue', false, 126, 3, 0, 1, 5, 'uncommon', false),
  ('weapon_special_fall2026Healer', 'Pavio de Vela Místico', 'weapon', 'healer', false, 238, 3, 5, 8, 1, 'rare', false),
  ('weapon_special_fall2026Mage', 'Cajado de Cogumelo Venenoso', 'weapon', 'wizard', true, 588, 2, 21, 6, 13, 'legendary', true),
  ('weapon_special_winter2027Warrior', 'Winter Solstice Staff', 'weapon', 'warrior', false, 420, 15, 2, 9, 4, 'legendary', true),
  ('weapon_special_winter2027Rogue', 'Jingle Bells', 'weapon', 'rogue', false, 126, 3, 0, 1, 5, 'uncommon', false),
  ('weapon_special_winter2027Healer', 'Holly Berry Crook', 'weapon', 'healer', false, 238, 3, 5, 8, 1, 'rare', false),
  ('weapon_special_winter2027Mage', 'Minty Stripe Staff', 'weapon', 'wizard', true, 616, 2, 22, 7, 13, 'legendary', true),
  ('weapon_mystery_201411', 'Garfo de Banquete', 'weapon', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('weapon_mystery_201502', 'Cajado Brilhante Alado do Amor e Também da Verdade', 'weapon', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('weapon_mystery_201505', 'Lança do Cavaleiro Verde', 'weapon', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('weapon_mystery_201611', 'Cornucópia Generosa', 'weapon', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('weapon_mystery_201708', 'Espada de Lava', 'weapon', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('weapon_mystery_201811', 'Cajado do Feiticeiro Esplêndido', 'weapon', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('weapon_mystery_201911', 'Cajado de Cristal Encantado', 'weapon', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('weapon_mystery_202002', 'Amoroso guarda-sol elegante', 'weapon', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('weapon_mystery_202102', 'Varinha de Condão', 'weapon', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('weapon_mystery_202104', 'Cajado de Alcachofra Espinhosa', 'weapon', 'cosmetic', true, 25, 0, 0, 0, 0, 'common', false),
  ('weapon_mystery_202111', 'Cajado do Cronomante', 'weapon', 'cosmetic', true, 25, 0, 0, 0, 0, 'common', false),
  ('weapon_mystery_202201', 'Canhão de Confete da Meia-Noite', 'weapon', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('weapon_mystery_202209', 'Manual Mágico', 'weapon', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('weapon_mystery_202211', 'Cajado Eletromante', 'weapon', 'cosmetic', true, 25, 0, 0, 0, 0, 'common', false),
  ('weapon_mystery_202212', 'Varinha Glacial', 'weapon', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('weapon_mystery_202306', 'Guarda-Chuva Arco-Íris', 'weapon', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('weapon_mystery_202311', 'Cajado Que Tudo Vê', 'weapon', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('weapon_mystery_202403', 'Espada de Esmeralda da Sorte', 'weapon', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('weapon_mystery_202404', 'Cajado do Mago Micelial', 'weapon', 'cosmetic', true, 25, 0, 0, 0, 0, 'common', false),
  ('weapon_mystery_202408', 'Égide Arcana', 'weapon', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('weapon_mystery_202508', 'Lâmina Carmesim Brilhante', 'weapon', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('weapon_mystery_202511', 'Espada Congelada', 'weapon', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('weapon_mystery_202512', 'Lâmina do Campeão dos Biscoitos', 'weapon', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('weapon_mystery_202601', 'Égide de Inverno', 'weapon', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('weapon_mystery_202603', 'Cajado do mago das glicínias', 'weapon', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('weapon_mystery_202607', 'Familiares Peixe do Oceanomancer', 'weapon', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('weapon_mystery_202608', 'Lâmina Magenta Brilhante', 'weapon', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('weapon_mystery_202609', 'Bastão Arlequim da Colheita', 'weapon', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('weapon_mystery_202610', 'Orbe Óptico', 'weapon', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('weapon_mystery_202612', 'Sparkly Snow Globe', 'weapon', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('weapon_mystery_202701', 'Frostflame Fireball', 'weapon', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('weapon_mystery_301404', 'Bastão Steampunk', 'weapon', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('weapon_armoire_basicCrossbow', 'Besta Básica', 'weapon', 'cosmetic', false, 100, 5, 0, 5, 5, 'rare', false),
  ('weapon_armoire_lunarSceptre', 'Cetro Lunar Confortante', 'weapon', 'cosmetic', false, 100, 0, 7, 7, 0, 'rare', false),
  ('weapon_armoire_rancherLasso', 'Laço do Rancheiro', 'weapon', 'cosmetic', true, 100, 5, 5, 0, 5, 'uncommon', false),
  ('weapon_armoire_mythmakerSword', 'Espada Cria-Mitos', 'weapon', 'cosmetic', false, 100, 6, 0, 0, 6, 'uncommon', false),
  ('weapon_armoire_ironCrook', 'Báculo de Ferro', 'weapon', 'cosmetic', false, 100, 7, 0, 0, 7, 'rare', false),
  ('weapon_armoire_goldWingStaff', 'Cajado Asa de Ouro', 'weapon', 'cosmetic', false, 100, 4, 4, 4, 4, 'rare', false),
  ('weapon_armoire_batWand', 'Varinha de Morcego', 'weapon', 'cosmetic', false, 100, 0, 10, 0, 2, 'uncommon', false),
  ('weapon_armoire_shepherdsCrook', 'Cajado de Pastor', 'weapon', 'cosmetic', false, 100, 0, 0, 9, 0, 'uncommon', false),
  ('weapon_armoire_crystalCrescentStaff', 'Cajado de Cristal Crescente', 'weapon', 'cosmetic', false, 100, 7, 7, 0, 0, 'rare', false)
on conflict (id) do update set name = excluded.name, slot = excluded.slot, hero_class = excluded.hero_class, two_handed = excluded.two_handed, price = excluded.price, str = excluded.str, int = excluded.int, con = excluded.con, per = excluded.per, rarity = excluded.rarity, drop_only = excluded.drop_only;

insert into public.game_gear_catalog (id, name, slot, hero_class, two_handed, price, str, int, con, per, rarity, drop_only) values
  ('weapon_armoire_blueLongbow', 'Arco Longo Azul', 'weapon', 'cosmetic', true, 100, 7, 0, 7, 8, 'rare', false),
  ('weapon_armoire_glowingSpear', 'Lança Brilhante', 'weapon', 'cosmetic', false, 100, 15, 0, 0, 0, 'rare', false),
  ('weapon_armoire_barristerGavel', 'Martelo de Advogado', 'weapon', 'cosmetic', false, 100, 5, 0, 5, 0, 'uncommon', false),
  ('weapon_armoire_jesterBaton', 'Bastão do Bobo da Corte', 'weapon', 'cosmetic', false, 100, 0, 8, 0, 8, 'rare', false),
  ('weapon_armoire_miningPickax', 'Picareta de Mineração', 'weapon', 'cosmetic', false, 100, 0, 0, 0, 15, 'rare', false),
  ('weapon_armoire_basicLongbow', 'Arco Longo Básico', 'weapon', 'cosmetic', true, 100, 6, 0, 0, 0, 'common', false),
  ('weapon_armoire_habiticanDiploma', 'Diploma Habiticano', 'weapon', 'cosmetic', false, 100, 0, 11, 0, 0, 'uncommon', false),
  ('weapon_armoire_sandySpade', 'Pá de Areia', 'weapon', 'cosmetic', false, 100, 10, 0, 0, 0, 'uncommon', false),
  ('weapon_armoire_cannon', 'Canhão', 'weapon', 'cosmetic', false, 100, 15, 0, 0, 0, 'rare', false),
  ('weapon_armoire_vermilionArcherBow', 'Arco do Arqueiro Escarlate', 'weapon', 'cosmetic', true, 100, 15, 0, 0, 0, 'uncommon', false),
  ('weapon_armoire_ogreClub', 'Clava de Ogro', 'weapon', 'cosmetic', false, 100, 15, 0, 0, 0, 'rare', false),
  ('weapon_armoire_woodElfStaff', 'Cajado de Elfo da Floresta', 'weapon', 'cosmetic', false, 100, 0, 12, 0, 0, 'uncommon', false),
  ('weapon_armoire_wandOfHearts', 'Varinha de Copas', 'weapon', 'cosmetic', false, 100, 0, 13, 0, 0, 'rare', false),
  ('weapon_armoire_forestFungusStaff', 'Cajado de Fungo da Floresta', 'weapon', 'cosmetic', false, 100, 0, 8, 0, 9, 'rare', false),
  ('weapon_armoire_festivalFirecracker', 'Fogos de Artifício Festivos', 'weapon', 'cosmetic', false, 100, 0, 0, 0, 8, 'uncommon', false),
  ('weapon_armoire_merchantsDisplayTray', 'Bandeja de Exibição do Comerciante', 'weapon', 'cosmetic', false, 100, 0, 10, 0, 0, 'uncommon', false),
  ('weapon_armoire_battleAxe', 'Machado Antigo', 'weapon', 'cosmetic', false, 100, 0, 6, 8, 0, 'rare', false),
  ('weapon_armoire_hoofClippers', 'Cortador de Cascos', 'weapon', 'cosmetic', false, 100, 6, 6, 6, 0, 'rare', false),
  ('weapon_armoire_weaversComb', 'Pente do Tecelão', 'weapon', 'cosmetic', false, 100, 9, 0, 0, 8, 'rare', false),
  ('weapon_armoire_lamplighter', 'Acendedor de Lampiões', 'weapon', 'cosmetic', false, 100, 0, 0, 8, 6, 'rare', false),
  ('weapon_armoire_coachDriversWhip', 'Chicote de Cocheiro', 'weapon', 'cosmetic', false, 100, 6, 8, 0, 0, 'rare', false),
  ('weapon_armoire_scepterOfDiamonds', 'Cetro de Diamantes', 'weapon', 'cosmetic', false, 100, 13, 0, 0, 0, 'rare', false),
  ('weapon_armoire_flutteryArmy', 'Exército Borboleteante', 'weapon', 'cosmetic', false, 100, 5, 5, 5, 0, 'rare', false),
  ('weapon_armoire_cobblersHammer', 'Martelo do Sapateiro', 'weapon', 'cosmetic', false, 100, 7, 0, 7, 0, 'rare', false),
  ('weapon_armoire_glassblowersBlowpipe', 'Soprador do Vidreiro', 'weapon', 'cosmetic', false, 100, 6, 0, 0, 0, 'common', false),
  ('weapon_armoire_poisonedGoblet', 'Cálice Envenenado', 'weapon', 'cosmetic', false, 100, 0, 7, 0, 0, 'uncommon', false),
  ('weapon_armoire_jeweledArcherBow', 'Arco do Arqueiro Ornamentado', 'weapon', 'cosmetic', true, 100, 0, 15, 0, 0, 'uncommon', false),
  ('weapon_armoire_needleOfBookbinding', 'Agulha de Encadernação', 'weapon', 'cosmetic', false, 100, 8, 0, 0, 0, 'uncommon', false),
  ('weapon_armoire_spearOfSpades', 'Lança de Espadas', 'weapon', 'cosmetic', false, 100, 0, 0, 13, 0, 'rare', false),
  ('weapon_armoire_arcaneScroll', 'Pergaminho Arcano', 'weapon', 'cosmetic', false, 100, 0, 9, 0, 0, 'uncommon', false),
  ('weapon_armoire_chefsSpoon', 'Colher de Chef', 'weapon', 'cosmetic', false, 100, 0, 8, 0, 0, 'uncommon', false),
  ('weapon_armoire_vernalTaper', 'Vela Vernal', 'weapon', 'cosmetic', false, 100, 0, 0, 8, 0, 'uncommon', false),
  ('weapon_armoire_jugglingBalls', 'Bolas de Malabarismo', 'weapon', 'cosmetic', false, 100, 0, 10, 0, 0, 'uncommon', false),
  ('weapon_armoire_slingshot', 'Estilingue', 'weapon', 'cosmetic', false, 100, 10, 0, 0, 0, 'uncommon', false),
  ('weapon_armoire_nephriteBow', 'Arco de Nefrita', 'weapon', 'cosmetic', true, 100, 6, 7, 0, 0, 'uncommon', false),
  ('weapon_armoire_bambooCane', 'Bengala de Bambu', 'weapon', 'cosmetic', false, 100, 0, 6, 6, 6, 'rare', false),
  ('weapon_armoire_astronomersTelescope', 'Telescópio de Astrônomo', 'weapon', 'cosmetic', false, 100, 0, 0, 0, 10, 'uncommon', false),
  ('weapon_armoire_magnifyingGlass', 'Lupa', 'weapon', 'cosmetic', false, 100, 0, 0, 0, 7, 'uncommon', false),
  ('weapon_armoire_floridFan', 'Leque Florido', 'weapon', 'cosmetic', false, 100, 0, 0, 9, 0, 'uncommon', false),
  ('weapon_armoire_resplendentRapier', 'Rapieira Resplandecente', 'weapon', 'cosmetic', false, 100, 0, 0, 0, 9, 'uncommon', false),
  ('weapon_armoire_shadowMastersMace', 'Maça do Mestre das Sombras', 'weapon', 'cosmetic', false, 100, 0, 0, 0, 12, 'uncommon', false),
  ('weapon_armoire_alchemistsDistiller', 'Destilador de Alquimista', 'weapon', 'cosmetic', false, 100, 8, 5, 0, 0, 'rare', false),
  ('weapon_armoire_happyBanner', 'Banner Feliz', 'weapon', 'cosmetic', false, 100, 0, 0, 0, 7, 'uncommon', false),
  ('weapon_armoire_livelyMatch', 'Um Fogo Ardente', 'weapon', 'cosmetic', false, 100, 15, 0, 0, 0, 'rare', false),
  ('weapon_armoire_baseballBat', 'Taco de Beisebol', 'weapon', 'cosmetic', false, 100, 0, 0, 9, 0, 'uncommon', false),
  ('weapon_armoire_paperCutter', 'Cortador de Papel', 'weapon', 'cosmetic', false, 100, 9, 0, 0, 0, 'uncommon', false),
  ('weapon_armoire_fiddlersBow', 'Arco de Violinista', 'weapon', 'cosmetic', false, 100, 6, 0, 0, 0, 'common', false),
  ('weapon_armoire_beachFlag', 'Bandeira de Praia', 'weapon', 'cosmetic', false, 100, 0, 0, 0, 12, 'uncommon', false),
  ('weapon_armoire_handyHook', 'Mão Gancho', 'weapon', 'cosmetic', false, 100, 8, 0, 0, 0, 'uncommon', false),
  ('weapon_armoire_guardiansCrook', 'Cajado do Guardião', 'weapon', 'cosmetic', false, 100, 10, 0, 0, 0, 'uncommon', false),
  ('weapon_armoire_enchantersStaff', 'Cajado do Encantador', 'weapon', 'cosmetic', false, 100, 0, 0, 0, 12, 'uncommon', false),
  ('weapon_armoire_clubOfClubs', 'Clava de Paus', 'weapon', 'cosmetic', false, 100, 10, 0, 0, 0, 'uncommon', false),
  ('weapon_armoire_eveningTea', 'Xícara de chá', 'weapon', 'cosmetic', false, 100, 0, 12, 0, 0, 'uncommon', false),
  ('weapon_armoire_blueMoonSai', 'Sai Lunar Escuro', 'weapon', 'cosmetic', false, 100, 8, 0, 0, 0, 'uncommon', false),
  ('weapon_armoire_jadeGlaive', 'Lança de Jade', 'weapon', 'cosmetic', false, 100, 10, 0, 0, 0, 'uncommon', false),
  ('weapon_armoire_medievalWashboard', 'Tábua de Lavar Roupas', 'weapon', 'cosmetic', false, 100, 6, 0, 0, 0, 'common', false),
  ('weapon_armoire_buoyantBubbles', 'Bolhas Flutuantes', 'weapon', 'cosmetic', false, 100, 0, 0, 0, 5, 'common', false),
  ('weapon_armoire_heraldsBuisine', 'Trombeta do Arauto', 'weapon', 'cosmetic', false, 100, 6, 0, 0, 0, 'common', false),
  ('weapon_armoire_skullLantern', 'Lanterna de Caveira', 'weapon', 'cosmetic', false, 100, 0, 10, 0, 0, 'uncommon', false),
  ('weapon_armoire_potionBase', 'Poção Comum Decorativa', 'weapon', 'cosmetic', false, 100, 3, 3, 3, 3, 'uncommon', false),
  ('weapon_armoire_potionBlue', 'Poção Azul Algodão-Doce Decorativa', 'weapon', 'cosmetic', false, 100, 0, 4, 8, 0, 'uncommon', false),
  ('weapon_armoire_potionDesert', 'Poção do Deserto Decorativa', 'weapon', 'cosmetic', false, 100, 4, 0, 8, 0, 'uncommon', false),
  ('weapon_armoire_potionGolden', 'Poção de Cor Dourada Decorativa', 'weapon', 'cosmetic', false, 100, 6, 6, 0, 0, 'uncommon', false),
  ('weapon_armoire_potionPink', 'Poção Rosa Algodão-Doce Decorativa', 'weapon', 'cosmetic', false, 100, 0, 4, 8, 0, 'uncommon', false),
  ('weapon_armoire_potionRed', 'Poção Escarlate Decorativa', 'weapon', 'cosmetic', false, 100, 6, 0, 6, 0, 'uncommon', false),
  ('weapon_armoire_potionShade', 'Poção das Sombras Decorativa', 'weapon', 'cosmetic', false, 100, 0, 9, 0, 3, 'uncommon', false),
  ('weapon_armoire_potionSkeleton', 'Poção Esqueleto Decorativa', 'weapon', 'cosmetic', false, 100, 9, 3, 0, 0, 'uncommon', false),
  ('weapon_armoire_potionWhite', 'Poção das Neves Decorativa', 'weapon', 'cosmetic', false, 100, 0, 0, 5, 7, 'uncommon', false),
  ('weapon_armoire_potionZombie', 'Poção Zumbi Decorativa', 'weapon', 'cosmetic', false, 100, 0, 0, 4, 8, 'uncommon', false),
  ('weapon_armoire_regalSceptre', 'Cetro Régio', 'weapon', 'cosmetic', false, 100, 0, 0, 0, 7, 'uncommon', false),
  ('weapon_armoire_shootingStarSpell', 'Centelhas de Pó Estelar', 'weapon', 'cosmetic', true, 100, 5, 5, 0, 0, 'uncommon', false),
  ('weapon_armoire_pinkLongbow', 'Arco Longo Cor de Rosa', 'weapon', 'cosmetic', true, 100, 5, 0, 0, 6, 'uncommon', false),
  ('weapon_armoire_gardenersWateringCan', 'Regador', 'weapon', 'cosmetic', false, 100, 0, 8, 0, 0, 'uncommon', false),
  ('weapon_armoire_huntingHorn', 'Trompa de Caçada', 'weapon', 'cosmetic', false, 100, 5, 6, 0, 0, 'uncommon', false),
  ('weapon_armoire_blueKite', 'Pipa Azul', 'weapon', 'cosmetic', false, 100, 3, 3, 3, 3, 'uncommon', false),
  ('weapon_armoire_greenKite', 'Pipa Verde', 'weapon', 'cosmetic', false, 100, 3, 3, 3, 3, 'uncommon', false),
  ('weapon_armoire_orangeKite', 'Pipa Laranja', 'weapon', 'cosmetic', false, 100, 3, 3, 3, 3, 'uncommon', false),
  ('weapon_armoire_pinkKite', 'Pipa Rosa', 'weapon', 'cosmetic', false, 100, 3, 3, 3, 3, 'uncommon', false),
  ('weapon_armoire_yellowKite', 'Pipa Amarela', 'weapon', 'cosmetic', false, 100, 3, 3, 3, 3, 'uncommon', false),
  ('weapon_armoire_pushBroom', 'Vassoura Empurra', 'weapon', 'cosmetic', false, 100, 4, 4, 0, 0, 'uncommon', false),
  ('weapon_armoire_featherDuster', 'Espanador de Penas', 'weapon', 'cosmetic', false, 100, 0, 0, 4, 4, 'uncommon', false),
  ('weapon_armoire_magicSpatula', 'Espátula Mágica', 'weapon', 'cosmetic', false, 100, 0, 0, 0, 8, 'uncommon', false),
  ('weapon_armoire_finelyCutGem', 'Gema Finamente Cortada', 'weapon', 'cosmetic', false, 100, 0, 0, 10, 0, 'uncommon', false),
  ('weapon_armoire_paintbrush', 'Pincel', 'weapon', 'cosmetic', false, 100, 0, 8, 0, 0, 'uncommon', false),
  ('weapon_armoire_mop', 'Esfregão', 'weapon', 'cosmetic', false, 100, 0, 0, 4, 4, 'uncommon', false),
  ('weapon_armoire_cleaningCloth', 'Pano de Limpeza', 'weapon', 'cosmetic', false, 100, 4, 0, 4, 0, 'uncommon', false),
  ('weapon_armoire_ridingBroom', 'Vassoura Voadora', 'weapon', 'cosmetic', false, 100, 5, 3, 0, 0, 'uncommon', false),
  ('weapon_armoire_rollingPin', 'Rolo de Massa', 'weapon', 'cosmetic', false, 100, 10, 0, 0, 0, 'uncommon', false),
  ('weapon_armoire_scholarlyTextbooks', 'Livros Didáticos', 'weapon', 'cosmetic', false, 100, 0, 10, 0, 0, 'uncommon', false),
  ('weapon_armoire_hattersShears', 'Tesoura afiada', 'weapon', 'cosmetic', false, 100, 10, 0, 0, 0, 'uncommon', false),
  ('weapon_armoire_optimistsClover', 'Trevo-de-Quatro-Folhas', 'weapon', 'cosmetic', false, 100, 4, 0, 4, 0, 'uncommon', false),
  ('weapon_armoire_pottersWheel', 'Roda de Oleiro', 'weapon', 'cosmetic', false, 100, 0, 0, 0, 8, 'uncommon', false),
  ('weapon_armoire_shadyBeachUmbrella', 'Guarda-Sol', 'weapon', 'cosmetic', false, 100, 0, 0, 0, 12, 'uncommon', false),
  ('weapon_armoire_corsairsBlade', 'Lâmina do Corsário', 'weapon', 'cosmetic', false, 100, 7, 0, 0, 0, 'uncommon', false),
  ('weapon_armoire_dragonKnightsLance', 'Lança do Cavaleiro-Dragão', 'weapon', 'cosmetic', false, 100, 0, 0, 8, 0, 'uncommon', false),
  ('weapon_armoire_funnyFoolBaton', 'Bastão de Bobo Engraçado', 'weapon', 'cosmetic', false, 100, 13, 0, 12, 0, 'legendary', true),
  ('weapon_armoire_spookyCandyBucket', 'Balde de Doces Assustador', 'weapon', 'cosmetic', false, 100, 0, 10, 0, 0, 'uncommon', false),
  ('weapon_armoire_stormKnightAxe', 'Machado do Cavaleiro da Tempestade', 'weapon', 'cosmetic', false, 100, 11, 0, 0, 0, 'uncommon', false),
  ('weapon_armoire_gildedKnightsSpear', 'Lança de Cavaleiro Dourado', 'weapon', 'cosmetic', false, 100, 11, 0, 0, 0, 'uncommon', false),
  ('weapon_armoire_beekeepersSmoker', 'Fumante', 'weapon', 'cosmetic', false, 100, 0, 12, 0, 0, 'uncommon', false),
  ('weapon_armoire_blacksmithsHammer', 'Martelo de Ferreiro', 'weapon', 'cosmetic', false, 100, 11, 0, 0, 0, 'uncommon', false),
  ('weapon_armoire_bambooFlute', 'Flauta de Bambu', 'weapon', 'cosmetic', false, 100, 0, 6, 6, 0, 'uncommon', false),
  ('weapon_armoire_prettyPinkParasol', 'Belo Guarda-sol Rosa', 'weapon', 'cosmetic', false, 100, 2, 2, 2, 2, 'uncommon', false),
  ('weapon_armoire_brightRainbowKite', 'Pipa Arco-íris', 'weapon', 'cosmetic', false, 100, 3, 3, 3, 3, 'uncommon', false),
  ('weapon_armoire_pastelRainbowKite', 'Pipa Arco-Íris Pastel', 'weapon', 'cosmetic', false, 100, 3, 3, 3, 3, 'uncommon', false),
  ('weapon_armoire_kendoShinai', 'Shinai de Kendo', 'weapon', 'cosmetic', false, 100, 7, 0, 0, 0, 'uncommon', false),
  ('weapon_armoire_gardenRake', 'Rastelo de Jardim', 'weapon', 'cosmetic', false, 100, 0, 0, 8, 0, 'uncommon', false),
  ('weapon_armoire_hammerOfHonor', 'Martelo da Honra', 'weapon', 'cosmetic', false, 100, 9, 0, 0, 0, 'uncommon', false),
  ('armor_healer_1', 'Túnica do Acólita', 'armor', 'healer', false, 56, 1, 1, 2, 0, 'common', false),
  ('armor_healer_2', 'Túnica do Médico', 'armor', 'healer', false, 126, 1, 3, 5, 0, 'uncommon', false),
  ('armor_healer_3', 'Túnica do Defensor', 'armor', 'healer', false, 238, 3, 5, 8, 1, 'rare', false),
  ('armor_healer_4', 'Manto do Médico', 'armor', 'healer', false, 252, 3, 5, 9, 1, 'rare', false),
  ('armor_healer_5', 'Manto Real', 'armor', 'healer', false, 420, 5, 9, 15, 1, 'legendary', true),
  ('armor_wizard_1', 'Túnica de Mágico', 'armor', 'wizard', false, 42, 0, 2, 0, 1, 'common', false),
  ('armor_wizard_2', 'Túnica do Feiticeiro', 'armor', 'wizard', false, 56, 0, 2, 1, 1, 'common', false),
  ('armor_wizard_3', 'Túnica dos Mistérios', 'armor', 'wizard', false, 56, 0, 2, 1, 1, 'common', false),
  ('armor_wizard_4', 'Túnica do Arquimago', 'armor', 'wizard', false, 140, 1, 5, 1, 3, 'uncommon', false),
  ('armor_wizard_5', 'Túnica do Mago Real', 'armor', 'wizard', false, 224, 1, 8, 2, 5, 'rare', false),
  ('armor_rogue_1', 'Couro Oleado', 'armor', 'rogue', false, 56, 1, 0, 1, 2, 'common', false),
  ('armor_rogue_2', 'Couro Preto', 'armor', 'rogue', false, 168, 3, 1, 2, 6, 'uncommon', false),
  ('armor_rogue_3', 'Colete de Camuflagem', 'armor', 'rogue', false, 238, 5, 1, 3, 8, 'rare', false),
  ('armor_rogue_4', 'Armadura Penumbral', 'armor', 'rogue', false, 252, 5, 1, 3, 9, 'rare', false),
  ('armor_rogue_5', 'Armadura Umbral', 'armor', 'rogue', false, 420, 9, 2, 4, 15, 'legendary', true),
  ('armor_warrior_1', 'Armadura de Couro', 'armor', 'warrior', false, 42, 2, 0, 1, 0, 'common', false),
  ('armor_warrior_2', 'Malha de Aço', 'armor', 'warrior', false, 42, 2, 0, 1, 0, 'common', false),
  ('armor_warrior_3', 'Armadura de Chapa Metálica', 'armor', 'warrior', false, 56, 2, 0, 1, 1, 'common', false),
  ('armor_warrior_4', 'Armadura Vermelha', 'armor', 'warrior', false, 168, 6, 1, 3, 2, 'uncommon', false),
  ('armor_warrior_5', 'Armadura Dourada', 'armor', 'warrior', false, 238, 8, 1, 5, 3, 'rare', false),
  ('armor_special_0', 'Armadura Sombria', 'armor', 'cosmetic', false, 150, 0, 0, 22, 0, 'epic', true),
  ('armor_special_1', 'Armadura de Cristal', 'armor', 'cosmetic', false, 170, 6, 6, 5, 5, 'epic', true),
  ('armor_special_2', 'Nobre Túnica de Jean Chalard', 'armor', 'cosmetic', false, 200, 0, 13, 12, 0, 'legendary', true),
  ('armor_special_takeThis', 'Armadura Take This', 'armor', 'cosmetic', false, 120, 6, 6, 5, 5, 'epic', true),
  ('armor_special_heroicTunic', 'Túnica Heroica', 'armor', 'cosmetic', false, 175, 7, 6, 6, 6, 'legendary', true),
  ('armor_special_finnedOceanicArmor', 'Armadura Oceânica com Barbatanas', 'armor', 'cosmetic', false, 130, 15, 0, 0, 0, 'rare', false),
  ('armor_special_pyromancersRobes', 'Túnica do Piromante', 'armor', 'cosmetic', false, 130, 0, 0, 15, 0, 'rare', false),
  ('armor_special_bardRobes', 'Mantos Bárdicos', 'armor', 'cosmetic', false, 18, 0, 0, 0, 3, 'common', false),
  ('armor_special_lunarWarriorArmor', 'Armadura de Guerreiro Lunar', 'armor', 'cosmetic', false, 130, 7, 0, 7, 0, 'rare', false),
  ('armor_special_mammothRiderArmor', 'Armadura do Cavaleiro de Mamute', 'armor', 'cosmetic', false, 130, 0, 0, 15, 0, 'rare', false),
  ('armor_special_roguishRainbowMessengerRobes', 'Túnica do Mensageiro do Arco-Íris Maroto', 'armor', 'cosmetic', false, 130, 15, 0, 0, 0, 'rare', false),
  ('armor_special_pageArmor', 'Armadura de Página', 'armor', 'cosmetic', false, 96, 0, 0, 16, 0, 'rare', false),
  ('armor_special_sneakthiefRobes', 'Túnica do Ladrão Sorrateiro', 'armor', 'cosmetic', false, 96, 0, 16, 0, 0, 'rare', false),
  ('armor_special_snowSovereignRobes', 'Túnica do Soberano da Neve', 'armor', 'cosmetic', false, 102, 0, 0, 0, 17, 'rare', false),
  ('armor_special_dandySuit', 'Traje Elegante', 'armor', 'cosmetic', false, 102, 0, 0, 0, 17, 'rare', false),
  ('armor_special_nomadsCuirass', 'Couraça Nômade', 'armor', 'cosmetic', false, 102, 0, 0, 17, 0, 'rare', false),
  ('armor_special_samuraiArmor', 'Armadura do Samurai', 'armor', 'cosmetic', false, 102, 0, 0, 0, 17, 'rare', false),
  ('armor_special_turkeyArmorBase', 'Armadura de Peru', 'armor', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('armor_special_yeti', 'Túnica de Domador de Iéti', 'armor', 'warrior', false, 168, 6, 1, 3, 2, 'uncommon', false),
  ('armor_special_ski', 'Casaco Assa-esqui-no', 'armor', 'rogue', false, 252, 5, 1, 3, 9, 'rare', false),
  ('armor_special_candycane', 'Túnica de Bastão Doce', 'armor', 'wizard', false, 140, 1, 5, 1, 3, 'uncommon', false),
  ('armor_special_snowflake', 'Túnica Floco de Neve', 'armor', 'healer', false, 252, 3, 5, 9, 1, 'rare', false)
on conflict (id) do update set name = excluded.name, slot = excluded.slot, hero_class = excluded.hero_class, two_handed = excluded.two_handed, price = excluded.price, str = excluded.str, int = excluded.int, con = excluded.con, per = excluded.per, rarity = excluded.rarity, drop_only = excluded.drop_only;

insert into public.game_gear_catalog (id, name, slot, hero_class, two_handed, price, str, int, con, per, rarity, drop_only) values
  ('armor_special_birthday', 'Túnica Festiva Absurda', 'armor', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('armor_special_springRogue', 'Traje Elegante de Gato', 'armor', 'rogue', false, 252, 5, 1, 3, 9, 'rare', false),
  ('armor_special_springWarrior', 'Armadura de Trevo Metálico', 'armor', 'warrior', false, 168, 6, 1, 3, 2, 'uncommon', false),
  ('armor_special_springMage', 'Túnica de Roedor', 'armor', 'wizard', false, 140, 1, 5, 1, 3, 'uncommon', false),
  ('armor_special_springHealer', 'Túnica de Filhote Felpudo', 'armor', 'healer', false, 252, 3, 5, 9, 1, 'rare', false),
  ('armor_special_summerRogue', 'Túnica de Pirata', 'armor', 'rogue', false, 252, 5, 1, 3, 9, 'rare', false),
  ('armor_special_summerWarrior', 'Vestes de Marujo', 'armor', 'warrior', false, 182, 6, 1, 4, 2, 'rare', false),
  ('armor_special_summerMage', 'Cauda de Esmeralda', 'armor', 'wizard', false, 140, 1, 5, 1, 3, 'uncommon', false),
  ('armor_special_summerHealer', 'Cauda de Curandeiro dos Mares', 'armor', 'healer', false, 252, 3, 5, 9, 1, 'rare', false),
  ('armor_special_fallRogue', 'Túnica Vermelho-Sangue', 'armor', 'rogue', false, 252, 5, 1, 3, 9, 'rare', false),
  ('armor_special_fallWarrior', 'Jaleco de Laboratório Científico', 'armor', 'warrior', false, 182, 6, 1, 4, 2, 'rare', false),
  ('armor_special_fallMage', 'Túnica de Bruxo Bruxólico', 'armor', 'wizard', false, 140, 1, 5, 1, 3, 'uncommon', false),
  ('armor_special_fallHealer', 'Vestimenta de Gaze', 'armor', 'healer', false, 252, 3, 5, 9, 1, 'rare', false),
  ('armor_special_winter2015Rogue', 'Armadura de Dragão de Gelo', 'armor', 'rogue', false, 252, 5, 1, 3, 9, 'rare', false),
  ('armor_special_winter2015Warrior', 'Armadura de Biscoito de Gengibre', 'armor', 'warrior', false, 182, 6, 1, 4, 2, 'rare', false),
  ('armor_special_winter2015Mage', 'Túnica Boreal', 'armor', 'wizard', false, 140, 1, 5, 1, 3, 'uncommon', false),
  ('armor_special_winter2015Healer', 'Roupa de Patinação', 'armor', 'healer', false, 252, 3, 5, 9, 1, 'rare', false),
  ('armor_special_birthday2015', 'Túnica Festiva Boba', 'armor', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('armor_special_spring2015Rogue', 'Túnicas Guinchantes', 'armor', 'rogue', false, 266, 6, 1, 3, 9, 'epic', true),
  ('armor_special_spring2015Warrior', 'Cuidado: Armadura', 'armor', 'warrior', false, 182, 6, 1, 4, 2, 'rare', false),
  ('armor_special_spring2015Mage', 'Fantasia de Coelho do Mágico', 'armor', 'wizard', false, 140, 1, 5, 1, 3, 'uncommon', false),
  ('armor_special_spring2015Healer', 'Fantasia Confortante de Gato', 'armor', 'healer', false, 266, 3, 6, 9, 1, 'epic', true),
  ('armor_special_summer2015Rogue', 'Cauda de Rubi', 'armor', 'rogue', false, 266, 6, 1, 3, 9, 'epic', true),
  ('armor_special_summer2015Warrior', 'Cauda Dourada', 'armor', 'warrior', false, 182, 6, 1, 4, 2, 'rare', false),
  ('armor_special_summer2015Mage', 'Túnica do Vidente', 'armor', 'wizard', false, 140, 1, 5, 1, 3, 'uncommon', false),
  ('armor_special_summer2015Healer', 'Armadura de Marinheiro(a)', 'armor', 'healer', false, 266, 3, 6, 9, 1, 'epic', true),
  ('armor_special_fall2015Rogue', 'Armadura de Morcego', 'armor', 'rogue', false, 266, 6, 1, 3, 9, 'epic', true),
  ('armor_special_fall2015Warrior', 'Armadura de Espantalho', 'armor', 'warrior', false, 182, 6, 1, 4, 2, 'rare', false),
  ('armor_special_fall2015Mage', 'Túnica Costurada', 'armor', 'wizard', false, 140, 1, 5, 1, 3, 'uncommon', false),
  ('armor_special_fall2015Healer', 'Túnica de Criador de Poções', 'armor', 'healer', false, 266, 3, 6, 9, 1, 'epic', true),
  ('armor_special_gaymerx', 'Armadura do Guerreiro Arco-Íris', 'armor', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('armor_special_winter2016Rogue', 'Armadura de Chocolate Quente', 'armor', 'rogue', false, 280, 6, 1, 3, 10, 'epic', true),
  ('armor_special_winter2016Warrior', 'Traje de Boneco de Neve', 'armor', 'warrior', false, 196, 7, 1, 4, 2, 'rare', false),
  ('armor_special_winter2016Mage', 'Jaqueta de Snowboard', 'armor', 'wizard', false, 154, 1, 5, 2, 3, 'uncommon', false),
  ('armor_special_winter2016Healer', 'Manto de Fada Festivo', 'armor', 'healer', false, 266, 3, 6, 9, 1, 'epic', true),
  ('armor_special_birthday2016', 'Túnica Festiva Ridícula', 'armor', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('armor_special_spring2016Rogue', 'Traje Camuflado Canino', 'armor', 'rogue', false, 280, 6, 1, 3, 10, 'epic', true),
  ('armor_special_spring2016Warrior', 'Armadura Poderosa', 'armor', 'warrior', false, 196, 7, 1, 4, 2, 'rare', false),
  ('armor_special_spring2016Mage', 'Túnica do Imponente Malkin', 'armor', 'wizard', false, 154, 1, 5, 2, 3, 'uncommon', false),
  ('armor_special_spring2016Healer', 'Calções de Coelhinho Fofinho', 'armor', 'healer', false, 280, 3, 6, 10, 1, 'epic', true),
  ('armor_special_summer2016Rogue', 'Cauda de Enguia', 'armor', 'rogue', false, 280, 6, 1, 3, 10, 'epic', true),
  ('armor_special_summer2016Warrior', 'Cauda de Tubarão', 'armor', 'warrior', false, 196, 7, 1, 4, 2, 'rare', false),
  ('armor_special_summer2016Mage', 'Cauda de Golfinho', 'armor', 'wizard', false, 154, 1, 5, 2, 3, 'uncommon', false),
  ('armor_special_summer2016Healer', 'Cauda de Cavalo-Marinho', 'armor', 'healer', false, 280, 3, 6, 10, 1, 'epic', true),
  ('armor_special_fall2016Rogue', 'Armadura Viúva Negra', 'armor', 'rogue', false, 280, 6, 1, 3, 10, 'epic', true),
  ('armor_special_fall2016Warrior', 'Armadura de Lodo Listrada', 'armor', 'warrior', false, 196, 7, 1, 4, 2, 'rare', false),
  ('armor_special_fall2016Mage', 'Capa da Loucura', 'armor', 'wizard', false, 154, 1, 5, 2, 3, 'uncommon', false),
  ('armor_special_fall2016Healer', 'Mantos da Medusa', 'armor', 'healer', false, 280, 3, 6, 10, 1, 'epic', true),
  ('armor_special_winter2017Rogue', 'Armadura Gelada', 'armor', 'rogue', false, 280, 6, 1, 3, 10, 'epic', true),
  ('armor_special_winter2017Warrior', 'Armadura de Hóquei no Gelo', 'armor', 'warrior', false, 196, 7, 1, 4, 2, 'rare', false),
  ('armor_special_winter2017Mage', 'Armadura de Lobo', 'armor', 'wizard', false, 154, 1, 5, 2, 3, 'uncommon', false),
  ('armor_special_winter2017Healer', 'Armadura de Pétala Brilhante', 'armor', 'healer', false, 280, 3, 6, 10, 1, 'epic', true),
  ('armor_special_birthday2017', 'Túnica Festiva Espalhafatosa', 'armor', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('armor_special_spring2017Rogue', 'Traje de Coelhinho Sorrateiro', 'armor', 'rogue', false, 280, 6, 1, 3, 10, 'epic', true),
  ('armor_special_spring2017Warrior', 'Armadura Fofincrível', 'armor', 'warrior', false, 196, 7, 1, 4, 2, 'rare', false),
  ('armor_special_spring2017Mage', 'Túnicas de Ilusionista Canino', 'armor', 'wizard', false, 154, 1, 5, 2, 3, 'uncommon', false),
  ('armor_special_spring2017Healer', 'Túnica do Descanso', 'armor', 'healer', false, 280, 3, 6, 10, 1, 'epic', true),
  ('armor_special_summer2017Rogue', 'Cauda de Dragão do Mar', 'armor', 'rogue', false, 280, 6, 1, 3, 10, 'epic', true),
  ('armor_special_summer2017Warrior', 'Armadura de Areia', 'armor', 'warrior', false, 196, 7, 1, 4, 2, 'rare', false),
  ('armor_special_summer2017Mage', 'Roupão do Turbilhão', 'armor', 'wizard', false, 154, 1, 5, 2, 3, 'uncommon', false),
  ('armor_special_summer2017Healer', 'Roupão de Sereia Prateada', 'armor', 'healer', false, 280, 3, 6, 10, 1, 'epic', true),
  ('armor_special_fall2017Rogue', 'Túnica de Abóbora', 'armor', 'rogue', false, 294, 6, 1, 3, 11, 'epic', true),
  ('armor_special_fall2017Warrior', 'Armadura Doce e Forte', 'armor', 'warrior', false, 196, 7, 1, 4, 2, 'rare', false),
  ('armor_special_fall2017Mage', 'Túnica da Festa à Fantasia', 'armor', 'wizard', false, 154, 1, 5, 2, 3, 'uncommon', false),
  ('armor_special_fall2017Healer', 'Armadura Casa Assombrada', 'armor', 'healer', false, 280, 3, 6, 10, 1, 'epic', true),
  ('armor_special_winter2018Rogue', 'Fantasia de Rena', 'armor', 'rogue', false, 294, 6, 1, 3, 11, 'epic', true),
  ('armor_special_winter2018Warrior', 'Armadura de Papel', 'armor', 'warrior', false, 196, 7, 1, 4, 2, 'rare', false),
  ('armor_special_winter2018Mage', 'Smoking Elegante', 'armor', 'wizard', false, 154, 1, 5, 2, 3, 'uncommon', false),
  ('armor_special_winter2018Healer', 'Bata de Visco', 'armor', 'healer', false, 294, 3, 6, 11, 1, 'epic', true),
  ('armor_special_birthday2018', 'Túnica Festiva Fantasiosa', 'armor', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('armor_special_spring2018Rogue', 'Traje de Penas', 'armor', 'rogue', false, 294, 6, 1, 3, 11, 'epic', true),
  ('armor_special_spring2018Warrior', 'Armadura da Alvorada', 'armor', 'warrior', false, 196, 7, 1, 4, 2, 'rare', false),
  ('armor_special_spring2018Mage', 'Túnica de Tulipa', 'armor', 'wizard', false, 154, 1, 5, 2, 3, 'uncommon', false),
  ('armor_special_spring2018Healer', 'Armadura Escarlate', 'armor', 'healer', false, 294, 3, 6, 11, 1, 'epic', true),
  ('armor_special_summer2018Rogue', 'Colete de Pesca (com bolsos!)', 'armor', 'rogue', false, 294, 6, 1, 3, 11, 'epic', true),
  ('armor_special_summer2018Warrior', 'Armadura Cauda Betta', 'armor', 'warrior', false, 196, 7, 1, 4, 2, 'rare', false),
  ('armor_special_summer2018Mage', 'Armadura de Escamas de Leão-Maguinho', 'armor', 'wizard', false, 154, 1, 5, 2, 3, 'uncommon', false),
  ('armor_special_summer2018Healer', 'Robes do Monarca Atlântico', 'armor', 'healer', false, 294, 3, 6, 11, 1, 'epic', true),
  ('armor_special_fall2018Rogue', 'Sobretudo do Alter Ego', 'armor', 'rogue', false, 294, 6, 1, 3, 11, 'epic', true),
  ('armor_special_fall2018Warrior', 'Armadura do Minotauro', 'armor', 'warrior', false, 196, 7, 1, 4, 2, 'rare', false),
  ('armor_special_fall2018Mage', 'Túnica do Docemago', 'armor', 'wizard', false, 154, 1, 5, 2, 3, 'uncommon', false),
  ('armor_special_fall2018Healer', 'Roupas Carnívoras', 'armor', 'healer', false, 294, 3, 6, 11, 1, 'epic', true),
  ('armor_special_turkeyArmorGilded', 'Armadura de Peru Dourado', 'armor', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('armor_special_winter2019Rogue', 'Armadura de Flor-Do-Natal', 'armor', 'rogue', false, 294, 6, 1, 3, 11, 'epic', true),
  ('armor_special_winter2019Warrior', 'Armadura Glacial', 'armor', 'warrior', false, 210, 8, 1, 4, 2, 'rare', false),
  ('armor_special_winter2019Mage', 'Vestes de Inspiração Ardente', 'armor', 'wizard', false, 154, 1, 5, 2, 3, 'uncommon', false),
  ('armor_special_winter2019Healer', 'Vestes da Meia-Noite', 'armor', 'healer', false, 294, 3, 6, 11, 1, 'epic', true),
  ('armor_special_birthday2019', 'Túnica Festiva Estranha', 'armor', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('armor_special_spring2019Rogue', 'Armadura de Nuvem', 'armor', 'rogue', false, 294, 6, 1, 3, 11, 'epic', true),
  ('armor_special_spring2019Warrior', 'Armadura de Orquídea', 'armor', 'warrior', false, 210, 8, 1, 4, 2, 'rare', false),
  ('armor_special_spring2019Mage', 'Vestes de Âmbar', 'armor', 'wizard', false, 154, 1, 5, 2, 3, 'uncommon', false),
  ('armor_special_spring2019Healer', 'Traje de Robin', 'armor', 'healer', false, 294, 3, 6, 11, 1, 'epic', true),
  ('armor_special_summer2019Rogue', 'Cauda de Tubarão-Martelo', 'armor', 'rogue', false, 308, 7, 1, 3, 11, 'epic', true),
  ('armor_special_summer2019Warrior', 'Armadura carapaça', 'armor', 'warrior', false, 210, 8, 1, 4, 2, 'rare', false),
  ('armor_special_summer2019Mage', 'Vestido Floral', 'armor', 'wizard', false, 168, 1, 6, 2, 3, 'uncommon', false),
  ('armor_special_summer2019Healer', 'Cauda das Marés Tropicais', 'armor', 'healer', false, 308, 3, 7, 11, 1, 'epic', true),
  ('armor_special_fall2019Rogue', 'Casaco de Ópera com Capuz', 'armor', 'rogue', false, 308, 7, 1, 3, 11, 'epic', true),
  ('armor_special_fall2019Warrior', 'Asas Noturnas', 'armor', 'warrior', false, 210, 8, 1, 4, 2, 'rare', false),
  ('armor_special_fall2019Mage', 'Roupão de Polifemo', 'armor', 'wizard', false, 168, 1, 6, 2, 3, 'uncommon', false),
  ('armor_special_fall2019Healer', 'Vestes das Trevas', 'armor', 'healer', false, 308, 3, 7, 11, 1, 'epic', true),
  ('armor_special_ks2019', 'Armadura do Grifo Mítico', 'armor', 'cosmetic', false, 120, 0, 0, 22, 0, 'epic', true),
  ('armor_special_winter2020Rogue', 'Jaqueta Aerada', 'armor', 'rogue', false, 308, 7, 1, 3, 11, 'epic', true),
  ('armor_special_winter2020Warrior', 'Armadura de Cortiça', 'armor', 'warrior', false, 210, 8, 1, 4, 2, 'rare', false),
  ('armor_special_winter2020Mage', 'Casaco Curvo', 'armor', 'wizard', false, 168, 1, 6, 2, 3, 'uncommon', false),
  ('armor_special_winter2020Healer', 'Vestido de casca de laranja', 'armor', 'healer', false, 308, 3, 7, 11, 1, 'epic', true),
  ('armor_special_birthday2020', 'Túnicas Festivas Ultrajantes', 'armor', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('armor_special_spring2020Rogue', 'Armadura Ultramarina', 'armor', 'rogue', false, 308, 7, 1, 3, 11, 'epic', true),
  ('armor_special_spring2020Warrior', 'Armadura de Exoesqueleto', 'armor', 'warrior', false, 210, 8, 1, 4, 2, 'rare', false),
  ('armor_special_spring2020Mage', 'Vestido de Redemoinho', 'armor', 'wizard', false, 168, 1, 6, 2, 3, 'uncommon', false),
  ('armor_special_spring2020Healer', 'Pétalas de Proteção', 'armor', 'healer', false, 308, 3, 7, 11, 1, 'epic', true),
  ('armor_special_summer2020Rogue', 'Disfarce de Crocodilo', 'armor', 'rogue', false, 308, 7, 1, 3, 11, 'epic', true),
  ('armor_special_summer2020Warrior', 'Cauda de Truta Arco-íris', 'armor', 'warrior', false, 210, 8, 1, 4, 2, 'rare', false),
  ('armor_special_summer2020Mage', 'Armadura do Regaleco', 'armor', 'wizard', false, 168, 1, 6, 2, 3, 'uncommon', false),
  ('armor_special_summer2020Healer', 'Regalia de Ondas Quebradas', 'armor', 'healer', false, 308, 3, 7, 11, 1, 'epic', true),
  ('armor_special_fall2020Rogue', 'Armadura Estatuária', 'armor', 'rogue', false, 308, 7, 1, 3, 11, 'epic', true),
  ('armor_special_fall2020Warrior', 'Manto do Regressado', 'armor', 'warrior', false, 210, 8, 1, 4, 2, 'rare', false),
  ('armor_special_fall2020Mage', 'Elevado Pela Iluminação', 'armor', 'wizard', false, 168, 1, 6, 2, 3, 'uncommon', false),
  ('armor_special_fall2020Healer', 'Asas de Mariposa-Esfinge', 'armor', 'healer', false, 308, 3, 7, 11, 1, 'epic', true),
  ('armor_special_winter2021Rogue', 'Traje Hera-Verde', 'armor', 'rogue', false, 308, 7, 1, 3, 11, 'epic', true),
  ('armor_special_winter2021Warrior', 'Jaqueta Térmica', 'armor', 'warrior', false, 210, 8, 1, 4, 2, 'rare', false),
  ('armor_special_winter2021Mage', 'Túnica do Luar Fluente', 'armor', 'wizard', false, 168, 1, 6, 2, 3, 'uncommon', false),
  ('armor_special_winter2021Healer', 'Jaqueta Ártica', 'armor', 'healer', false, 308, 3, 7, 11, 1, 'epic', true),
  ('armor_special_birthday2021', 'Traje de Festa Extravagante', 'armor', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('armor_special_spring2021Rogue', 'Caule Flores Gêmeas', 'armor', 'rogue', false, 322, 7, 1, 3, 12, 'epic', true),
  ('armor_special_spring2021Warrior', 'Armadura do Sol', 'armor', 'warrior', false, 210, 8, 1, 4, 2, 'rare', false),
  ('armor_special_spring2021Mage', 'Esplendor do Cisne Branco', 'armor', 'wizard', false, 182, 1, 6, 2, 4, 'rare', false),
  ('armor_special_spring2021Healer', 'Manto de Casca de Salgueiro', 'armor', 'healer', false, 322, 3, 7, 12, 1, 'epic', true),
  ('armor_special_summer2021Rogue', 'Cauda de Peixe-Palhaço', 'armor', 'rogue', false, 322, 7, 1, 3, 12, 'epic', true),
  ('armor_special_summer2021Warrior', 'Armadura de Peixe-Voador', 'armor', 'warrior', false, 210, 8, 1, 4, 2, 'rare', false),
  ('armor_special_summer2021Mage', 'Concha Espiralada de Nautilus', 'armor', 'wizard', false, 182, 1, 6, 2, 4, 'rare', false),
  ('armor_special_summer2021Healer', 'Plumagem de Papagaio', 'armor', 'healer', false, 322, 3, 7, 12, 1, 'epic', true),
  ('armor_special_fall2021Rogue', 'Armadura Infelizmente Não à Prova de Lodo', 'armor', 'rogue', false, 322, 7, 1, 3, 12, 'epic', true),
  ('armor_special_fall2021Warrior', 'Terno Formal de Lã', 'armor', 'warrior', false, 210, 8, 1, 4, 2, 'rare', false),
  ('armor_special_fall2021Mage', 'Túnica da Escuridão Profunda', 'armor', 'wizard', false, 182, 1, 6, 2, 4, 'rare', false),
  ('armor_special_fall2021Healer', 'Túnica do Conjurador', 'armor', 'healer', false, 322, 3, 7, 12, 1, 'epic', true),
  ('armor_special_winter2022Rogue', 'Explosão Ofuscante', 'armor', 'rogue', false, 322, 7, 1, 3, 12, 'epic', true),
  ('armor_special_winter2022Warrior', 'Meia Felpuda', 'armor', 'warrior', false, 210, 8, 1, 4, 2, 'rare', false),
  ('armor_special_winter2022Mage', 'Proteção de Romã', 'armor', 'wizard', false, 182, 1, 6, 2, 4, 'rare', false),
  ('armor_special_winter2022Healer', 'Armadura de Gelo Cristalino', 'armor', 'healer', false, 322, 3, 7, 12, 1, 'epic', true),
  ('armor_special_spring2022Rogue', 'Fantasia de Gralha', 'armor', 'rogue', false, 322, 7, 1, 3, 12, 'epic', true),
  ('armor_special_spring2022Warrior', 'Capa de Chuva', 'armor', 'warrior', false, 224, 8, 1, 5, 2, 'rare', false),
  ('armor_special_spring2022Mage', 'Túnica de Forsítia', 'armor', 'wizard', false, 182, 1, 6, 2, 4, 'rare', false),
  ('armor_special_spring2022Healer', 'Armadura de Peridoto', 'armor', 'healer', false, 322, 3, 7, 12, 1, 'epic', true),
  ('armor_special_birthday2022', 'Túnica de Festa Absurda', 'armor', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('armor_special_summer2022Rogue', 'Armadura de Caranguejo', 'armor', 'rogue', false, 322, 7, 1, 3, 12, 'epic', true),
  ('armor_special_summer2022Warrior', 'Armadura Tromba D''água', 'armor', 'warrior', false, 224, 8, 1, 5, 2, 'rare', false),
  ('armor_special_summer2022Mage', 'Armadura de Arraia', 'armor', 'wizard', false, 196, 1, 7, 2, 4, 'rare', false),
  ('armor_special_summer2022Healer', 'Cauda de Peixe-Anjo', 'armor', 'healer', false, 322, 3, 7, 12, 1, 'epic', true),
  ('armor_special_fall2022Rogue', 'Armadura Kappa', 'armor', 'rogue', false, 322, 7, 1, 3, 12, 'epic', true),
  ('armor_special_fall2022Warrior', 'Armadura Orc', 'armor', 'warrior', false, 224, 8, 1, 5, 2, 'rare', false)
on conflict (id) do update set name = excluded.name, slot = excluded.slot, hero_class = excluded.hero_class, two_handed = excluded.two_handed, price = excluded.price, str = excluded.str, int = excluded.int, con = excluded.con, per = excluded.per, rarity = excluded.rarity, drop_only = excluded.drop_only;

insert into public.game_gear_catalog (id, name, slot, hero_class, two_handed, price, str, int, con, per, rarity, drop_only) values
  ('armor_special_fall2022Mage', 'Armadura Harpia', 'armor', 'wizard', false, 196, 1, 7, 2, 4, 'rare', false),
  ('armor_special_fall2022Healer', 'Extravagância da Casca do Observador', 'armor', 'healer', false, 322, 3, 7, 12, 1, 'epic', true),
  ('armor_special_winter2023Rogue', 'Fita Enrolada', 'armor', 'rogue', false, 336, 7, 1, 4, 12, 'epic', true),
  ('armor_special_winter2023Warrior', 'Traje Morsa', 'armor', 'warrior', false, 224, 8, 1, 5, 2, 'rare', false),
  ('armor_special_winter2023Mage', 'Vestido Claro de Fada', 'armor', 'wizard', false, 196, 1, 7, 2, 4, 'rare', false),
  ('armor_special_winter2023Healer', 'Terno Cardeal', 'armor', 'healer', false, 336, 4, 7, 12, 1, 'epic', true),
  ('armor_special_birthday2023', 'Túnica Festiva Fabulosa', 'armor', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('armor_special_spring2023Rogue', 'Capa de Lagarta', 'armor', 'rogue', false, 336, 7, 1, 4, 12, 'epic', true),
  ('armor_special_spring2023Warrior', 'Armadura de Beija-flor', 'armor', 'warrior', false, 224, 8, 1, 5, 2, 'rare', false),
  ('armor_special_spring2023Mage', 'Terno Pedra da Lua', 'armor', 'wizard', false, 196, 1, 7, 2, 4, 'rare', false),
  ('armor_special_spring2023Healer', 'Vestido de Folha de Lírio', 'armor', 'healer', false, 336, 4, 7, 12, 1, 'epic', true),
  ('armor_special_summer2023Rogue', 'Manto Lebiste', 'armor', 'rogue', false, 336, 7, 1, 4, 12, 'epic', true),
  ('armor_special_summer2023Warrior', 'Armadura de Peixe Dourado', 'armor', 'warrior', false, 224, 8, 1, 5, 2, 'rare', false),
  ('armor_special_summer2023Mage', 'Túnica Coral', 'armor', 'wizard', false, 196, 1, 7, 2, 4, 'rare', false),
  ('armor_special_summer2023Healer', 'Vestido de Alga', 'armor', 'healer', false, 336, 4, 7, 12, 1, 'epic', true),
  ('armor_special_fall2023Warrior', 'Armadura Reprodutor de Vídeo', 'armor', 'warrior', false, 224, 8, 1, 5, 2, 'rare', false),
  ('armor_special_fall2023Healer', 'Corpo da Criatura do Pântano', 'armor', 'healer', false, 350, 4, 8, 12, 1, 'legendary', true),
  ('armor_special_fall2023Mage', 'Manto do Bruxo Escarlate', 'armor', 'wizard', false, 196, 1, 7, 2, 4, 'rare', false),
  ('armor_special_fall2023Rogue', 'Caldeirão Amaldiçoado', 'armor', 'rogue', false, 350, 8, 1, 4, 12, 'legendary', true),
  ('armor_special_winter2024Warrior', 'Armadura de Casca de Hortelã', 'armor', 'warrior', false, 224, 8, 1, 5, 2, 'rare', false),
  ('armor_special_winter2024Mage', 'Vestes de Mago Narval', 'armor', 'wizard', false, 196, 1, 7, 2, 4, 'rare', false),
  ('armor_special_winter2024Healer', 'Armadura Congelada', 'armor', 'healer', false, 350, 4, 8, 12, 1, 'legendary', true),
  ('armor_special_winter2024Rogue', 'Túnica de Coruja das Neves', 'armor', 'rogue', false, 364, 8, 1, 4, 13, 'legendary', true),
  ('armor_special_birthday2024', 'Túnica de Festa Ridículas', 'armor', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('armor_special_spring2024Warrior', 'Armadura de Fluorita', 'armor', 'warrior', false, 224, 8, 1, 5, 2, 'rare', false),
  ('armor_special_spring2024Mage', 'Vestes de Hibisco', 'armor', 'wizard', false, 196, 1, 7, 2, 4, 'rare', false),
  ('armor_special_spring2024Healer', 'Traje de Pássaro Azul', 'armor', 'healer', false, 364, 4, 8, 13, 1, 'legendary', true),
  ('armor_special_spring2024Rogue', 'Manto Derrete Neves', 'armor', 'rogue', false, 364, 8, 1, 4, 13, 'legendary', true),
  ('armor_special_summer2024Warrior', 'Cauda de Tubarão-Baleia', 'armor', 'warrior', false, 224, 8, 1, 5, 2, 'rare', false),
  ('armor_special_summer2024Mage', 'Cauda de Anêmona', 'armor', 'wizard', false, 210, 1, 8, 2, 4, 'rare', false),
  ('armor_special_summer2024Healer', 'Armadura de Lesma-do-mar', 'armor', 'healer', false, 364, 4, 8, 13, 1, 'legendary', true),
  ('armor_special_summer2024Rogue', 'Cauda de Nudibrânquio', 'armor', 'rogue', false, 364, 8, 1, 4, 13, 'legendary', true),
  ('armor_special_fall2024Warrior', 'Armadura de Diabinho Flamejante', 'armor', 'warrior', false, 224, 8, 1, 5, 2, 'rare', false),
  ('armor_special_fall2024Mage', 'Armadura do Feiticeiro do Submundo', 'armor', 'wizard', false, 210, 1, 8, 2, 4, 'rare', false),
  ('armor_special_fall2024Healer', 'Armadura de Invasor Espacial', 'armor', 'healer', false, 378, 4, 8, 14, 1, 'legendary', true),
  ('armor_special_fall2024Rogue', 'Armadura de Gato Negro', 'armor', 'rogue', false, 378, 8, 1, 4, 14, 'legendary', true),
  ('armor_special_winter2025Warrior', 'Armadura do Guerreiro Alce', 'armor', 'warrior', false, 224, 8, 1, 5, 2, 'rare', false),
  ('armor_special_winter2025Mage', 'Capa da Aurora', 'armor', 'wizard', false, 210, 1, 8, 2, 4, 'rare', false),
  ('armor_special_winter2025Healer', 'Manto de Cordões de Luz', 'armor', 'healer', false, 378, 4, 8, 14, 1, 'legendary', true),
  ('armor_special_winter2025Rogue', 'Fantasia de Neve', 'armor', 'rogue', false, 378, 8, 1, 4, 14, 'legendary', true),
  ('armor_special_spring2025Warrior', 'Armadura do Brilho Solar', 'armor', 'warrior', false, 238, 8, 1, 5, 3, 'rare', false),
  ('armor_special_spring2025Rogue', 'Capa Pontas de Cristal', 'armor', 'rogue', false, 378, 8, 1, 4, 14, 'legendary', true),
  ('armor_special_spring2025Healer', 'Manto de Pluméria', 'armor', 'healer', false, 378, 4, 8, 14, 1, 'legendary', true),
  ('armor_special_spring2025Mage', 'Uniforme Louva-a-deus', 'armor', 'wizard', false, 210, 1, 8, 2, 4, 'rare', false),
  ('armor_special_summer2025Warrior', 'Armadura de Concha', 'armor', 'warrior', false, 238, 8, 1, 5, 3, 'rare', false),
  ('armor_special_summer2025Rogue', 'Traje de Lula', 'armor', 'rogue', false, 392, 9, 1, 4, 14, 'legendary', true),
  ('armor_special_summer2025Healer', 'Traje de Anjo-do-mar', 'armor', 'healer', false, 392, 4, 9, 14, 1, 'legendary', true),
  ('armor_special_summer2025Mage', 'Traje de Bodião-fada', 'armor', 'wizard', false, 210, 1, 8, 2, 4, 'rare', false),
  ('armor_special_fall2025Warrior', 'Armadura de Pé Grande', 'armor', 'warrior', false, 238, 8, 1, 5, 3, 'rare', false),
  ('armor_special_fall2025Mage', 'Armadura do Fantasma Mascarado', 'armor', 'wizard', false, 210, 1, 8, 2, 4, 'rare', false),
  ('armor_special_fall2025Healer', 'Armadura de Kobold', 'armor', 'healer', false, 392, 4, 9, 14, 1, 'legendary', true),
  ('armor_special_fall2025Rogue', 'Armadura de Esqueleto', 'armor', 'rogue', false, 392, 9, 1, 4, 14, 'legendary', true),
  ('armor_special_winter2026Warrior', 'Traje do Ceifador de Geadas', 'armor', 'warrior', false, 238, 8, 1, 5, 3, 'rare', false),
  ('armor_special_winter2026Mage', 'Traje de Candelabro Invernal', 'armor', 'wizard', false, 210, 1, 8, 2, 4, 'rare', false),
  ('armor_special_winter2026Healer', 'Manto Polar', 'armor', 'healer', false, 392, 4, 9, 14, 1, 'legendary', true),
  ('armor_special_winter2026Rogue', 'Traje e Esquis de Esquiador', 'armor', 'rogue', false, 392, 9, 1, 4, 14, 'legendary', true),
  ('armor_special_spring2026Warrior', 'Armadura de Sapo', 'armor', 'warrior', false, 238, 8, 1, 5, 3, 'rare', false),
  ('armor_special_spring2026Rogue', 'Armadura de Casca de Bétula', 'armor', 'rogue', false, 406, 9, 1, 4, 15, 'legendary', true),
  ('armor_special_spring2026Healer', 'Traje de Floco de Neve', 'armor', 'healer', false, 406, 4, 9, 15, 1, 'legendary', true),
  ('armor_special_spring2026Mage', 'Roupa do Dançarino do Mastro de Maio', 'armor', 'wizard', false, 210, 1, 8, 2, 4, 'rare', false),
  ('armor_special_summer2026Warrior', 'Traje de Jacaré', 'armor', 'warrior', false, 238, 8, 1, 5, 3, 'rare', false),
  ('armor_special_summer2026Rogue', 'Traje de Tsunami', 'armor', 'rogue', false, 406, 9, 1, 4, 15, 'legendary', true),
  ('armor_special_summer2026Healer', 'Traje de Papagaio-do-Mar', 'armor', 'healer', false, 406, 4, 9, 15, 1, 'legendary', true),
  ('armor_special_summer2026Mage', 'Traje de Tubarão Tigre', 'armor', 'wizard', false, 210, 1, 8, 2, 4, 'rare', false),
  ('armor_special_fall2026Warrior', 'Ghost Pumpkin Attire', 'armor', 'warrior', false, 238, 8, 1, 5, 3, 'rare', false),
  ('armor_special_fall2026Rogue', 'Skeletal Raven Suit', 'armor', 'rogue', false, 406, 9, 1, 4, 15, 'legendary', true),
  ('armor_special_fall2026Healer', 'Mystic Candle Cloak', 'armor', 'healer', false, 406, 4, 9, 15, 1, 'legendary', true),
  ('armor_special_fall2026Mage', 'Manto de Cogumelo Venenoso', 'armor', 'wizard', false, 224, 1, 8, 2, 5, 'rare', false),
  ('armor_special_winter2027Warrior', 'Winter Solstice Armor', 'armor', 'warrior', false, 238, 8, 1, 5, 3, 'rare', false),
  ('armor_special_winter2027Rogue', 'Jingle Bell Suit', 'armor', 'rogue', false, 420, 9, 2, 4, 15, 'legendary', true),
  ('armor_special_winter2027Healer', 'Holly Berry Cloak', 'armor', 'healer', false, 420, 5, 9, 15, 1, 'legendary', true),
  ('armor_special_winter2027Mage', 'Minty Stripe Robes', 'armor', 'wizard', false, 224, 1, 8, 2, 5, 'rare', false),
  ('armor_mystery_201402', 'Túnica do Mensageiro', 'armor', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('armor_mystery_201403', 'Armadura de Caminhante da Floresta', 'armor', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('armor_mystery_201405', 'Chamas do Coração', 'armor', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('armor_mystery_201406', 'Túnica de Polvo', 'armor', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('armor_mystery_201407', 'Traje de Exploração Submarina', 'armor', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('armor_mystery_201408', 'Túnica Solar', 'armor', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('armor_mystery_201409', 'Vestimenta do Andarilho', 'armor', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('armor_mystery_201410', 'Equipamento de Goblin', 'armor', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('armor_mystery_201412', 'Traje de Pinguim', 'armor', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('armor_mystery_201501', 'Armadura Estrelada', 'armor', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('armor_mystery_201503', 'Armadura Água-marinha', 'armor', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('armor_mystery_201504', 'Túnica de Abelhinha Ocupada', 'armor', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('armor_mystery_201506', 'Traje de Snorkel', 'armor', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('armor_mystery_201508', 'Fantasia de Guepardo', 'armor', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('armor_mystery_201509', 'Fantasia de Lobisomem', 'armor', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('armor_mystery_201511', 'Armadura de Madeira', 'armor', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('armor_mystery_201512', 'Armadura de Fogo Frio', 'armor', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('armor_mystery_201603', 'Traje da Sorte', 'armor', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('armor_mystery_201604', 'Armadura de Folhas', 'armor', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('armor_mystery_201605', 'Uniforme de Bardo Marcial', 'armor', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('armor_mystery_201606', 'Cauda de Sereia', 'armor', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('armor_mystery_201607', 'Armadura de Ladino das Profundezas', 'armor', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('armor_mystery_201609', 'Armadura Bovina', 'armor', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('armor_mystery_201610', 'Armadura Espectral', 'armor', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('armor_mystery_201612', 'Armadura Quebra-Nozes', 'armor', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('armor_mystery_201703', 'Armadura Brilhante', 'armor', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('armor_mystery_201704', 'Armadura dos Contos de Fadas', 'armor', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('armor_mystery_201707', 'Armadura do Medusomante', 'armor', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('armor_mystery_201710', 'Traje de Diabrete Imperioso', 'armor', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('armor_mystery_201711', 'Traje do Cavaleiro do Carpete', 'armor', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('armor_mystery_201712', 'Armadura de Velamante', 'armor', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('armor_mystery_201802', 'Armadura Bug do Amor', 'armor', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('armor_mystery_201806', 'Cauda do Peixe-Pescador Atraente', 'armor', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('armor_mystery_201807', 'Cauda da Serpente Marinha', 'armor', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('armor_mystery_201808', 'Armadura Dragão de Lava', 'armor', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('armor_mystery_201809', 'Armadura de Folhas Outonais', 'armor', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('armor_mystery_201810', 'Túnica da Floresta Negra', 'armor', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('armor_mystery_201903', 'Armadura Celebr-ovo-ção', 'armor', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('armor_mystery_201904', 'Roupa Opalescente', 'armor', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('armor_mystery_201906', 'Cauda de Koi Adorável', 'armor', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('armor_mystery_201907', 'Camisa Floral', 'armor', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('armor_mystery_201908', 'Fantasia do Fauno Descomprometido', 'armor', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('armor_mystery_201909', 'Armadura de Bolota Afável', 'armor', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('armor_mystery_201910', 'Armadura Críptica', 'armor', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('armor_mystery_202006', 'Cauda multicolorida de tritão/sereia', 'armor', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('armor_mystery_202007', 'Esplêndido Traje Orca', 'armor', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('armor_mystery_202101', 'Terno Elegante de Leopardo das Neves', 'armor', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('armor_mystery_202102', 'Vestido Encantador', 'armor', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('armor_mystery_202103', 'Túnica para Observar as Flores', 'armor', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('armor_mystery_202104', 'Armadura de Alcachofra Macia', 'armor', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('armor_mystery_202106', 'Cauda do Pôr do Sol', 'armor', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('armor_mystery_202110', 'Armadura de Gárgula Musgosa', 'armor', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('armor_mystery_202112', 'Cauda de Ondina Antártica', 'armor', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('armor_mystery_202204', 'Cápsula do Aventureiro Virtual', 'armor', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('armor_mystery_202207', 'Armadura Água Viva', 'armor', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('armor_mystery_202210', 'Armadura Serpente Sinistra', 'armor', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('armor_mystery_202212', 'Vestido Glacial', 'armor', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('armor_mystery_202304', 'Armadura Bule Tiptop', 'armor', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('armor_mystery_202306', 'Casaco Arco-íris', 'armor', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('armor_mystery_202307', 'Tentáculos de Kraken', 'armor', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('armor_mystery_202310', 'Túnica do Espectro', 'armor', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('armor_mystery_202401', 'Vestes do Encantador das Neves', 'armor', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('armor_mystery_202406', 'Traje do Bucaneiro Fantasma', 'armor', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('armor_mystery_202407', 'Traje de Salamandra Simpática', 'armor', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('armor_mystery_202412', 'Casaco de Coelho de Bengala Doce', 'armor', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('armor_mystery_202502', 'Traje de Amável Arlequim', 'armor', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('armor_mystery_202504', 'Armadura de Yeti Elusivo', 'armor', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('armor_mystery_202509', 'Manto do Andarilho dos Ventos', 'armor', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('armor_mystery_202512', 'Armadura do Campeão dos Biscoitos', 'armor', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('armor_mystery_202604', 'Traje Espacial de Astronauta Audacioso', 'armor', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('armor_mystery_202609', 'Harvest Harlequin Suit', 'armor', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('armor_mystery_202611', 'Frost Dragon Armor', 'armor', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('armor_mystery_301404', 'Traje Steampunk', 'armor', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('armor_mystery_301703', 'Vestido de Pavão Steampunk', 'armor', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('armor_mystery_301704', 'Vestido de Faisão Steampunk', 'armor', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('armor_armoire_lunarArmor', 'Armadura Lunar Calmante', 'armor', 'cosmetic', false, 100, 7, 7, 0, 0, 'rare', false),
  ('armor_armoire_gladiatorArmor', 'Armadura de Gladiador', 'armor', 'cosmetic', false, 100, 7, 0, 0, 7, 'rare', false),
  ('armor_armoire_rancherRobes', 'Túnica de Rancheiro', 'armor', 'cosmetic', false, 100, 5, 5, 0, 5, 'rare', false)
on conflict (id) do update set name = excluded.name, slot = excluded.slot, hero_class = excluded.hero_class, two_handed = excluded.two_handed, price = excluded.price, str = excluded.str, int = excluded.int, con = excluded.con, per = excluded.per, rarity = excluded.rarity, drop_only = excluded.drop_only;

insert into public.game_gear_catalog (id, name, slot, hero_class, two_handed, price, str, int, con, per, rarity, drop_only) values
  ('armor_armoire_goldenToga', 'Toga Dourada', 'armor', 'cosmetic', false, 100, 8, 0, 8, 0, 'rare', false),
  ('armor_armoire_hornedIronArmor', 'Armadura de Ferro Encurvado', 'armor', 'cosmetic', false, 100, 0, 0, 9, 7, 'rare', false),
  ('armor_armoire_plagueDoctorOvercoat', 'Sobretudo de Médico da Peste', 'armor', 'cosmetic', false, 100, 5, 6, 6, 0, 'rare', false),
  ('armor_armoire_shepherdRobes', 'Túnica de Pastor', 'armor', 'cosmetic', false, 100, 9, 0, 0, 9, 'rare', false),
  ('armor_armoire_royalRobes', 'Túnica Real', 'armor', 'cosmetic', false, 100, 0, 5, 5, 5, 'rare', false),
  ('armor_armoire_crystalCrescentRobes', 'Túnica de Cristal Crescente', 'armor', 'cosmetic', false, 100, 0, 0, 7, 7, 'rare', false),
  ('armor_armoire_dragonTamerArmor', 'Armadura de Domador de Dragões', 'armor', 'cosmetic', false, 100, 0, 0, 15, 0, 'rare', false),
  ('armor_armoire_barristerRobes', 'Túnica de Advogado', 'armor', 'cosmetic', false, 100, 0, 0, 10, 0, 'uncommon', false),
  ('armor_armoire_jesterCostume', 'Traje de Bobo da Corte', 'armor', 'cosmetic', false, 100, 0, 15, 0, 0, 'rare', false),
  ('armor_armoire_minerOveralls', 'Macacão de Minerador', 'armor', 'cosmetic', false, 100, 0, 0, 10, 0, 'uncommon', false),
  ('armor_armoire_basicArcherArmor', 'Armadura Básica de Arqueiro', 'armor', 'cosmetic', false, 100, 0, 0, 0, 12, 'uncommon', false),
  ('armor_armoire_graduateRobe', 'Beca de Formatura', 'armor', 'cosmetic', false, 100, 0, 10, 0, 0, 'uncommon', false),
  ('armor_armoire_stripedSwimsuit', 'Roupa de Banho Listrada', 'armor', 'cosmetic', false, 100, 0, 0, 13, 0, 'rare', false),
  ('armor_armoire_cannoneerRags', 'Trapos de Artilheiro', 'armor', 'cosmetic', false, 100, 0, 0, 15, 0, 'rare', false),
  ('armor_armoire_falconerArmor', 'Armadura de Treinadores de Falcões', 'armor', 'cosmetic', false, 100, 0, 0, 10, 0, 'uncommon', false),
  ('armor_armoire_vermilionArcherArmor', 'Armadura de Arqueiro Escarlate', 'armor', 'cosmetic', false, 100, 0, 0, 0, 15, 'rare', false),
  ('armor_armoire_ogreArmor', 'Armadura de Ogro', 'armor', 'cosmetic', false, 100, 0, 0, 15, 0, 'rare', false),
  ('armor_armoire_ironBlueArcherArmor', 'Armadura de Arqueiro de Ferro Azul', 'armor', 'cosmetic', false, 100, 12, 0, 0, 0, 'uncommon', false),
  ('armor_armoire_redPartyDress', 'Túnica Vermelha Festiva', 'armor', 'cosmetic', false, 100, 8, 7, 7, 0, 'epic', true),
  ('armor_armoire_woodElfArmor', 'Armadura de Elfo da Floresta', 'armor', 'cosmetic', false, 100, 0, 0, 0, 12, 'uncommon', false),
  ('armor_armoire_ramFleeceRobes', 'Roupas de Lã de Carneiro', 'armor', 'cosmetic', false, 100, 7, 0, 9, 0, 'rare', false),
  ('armor_armoire_gownOfHearts', 'Vestido de Copas', 'armor', 'cosmetic', false, 100, 0, 0, 13, 0, 'rare', false),
  ('armor_armoire_mushroomDruidArmor', 'Armadura Druida de Cogumelo', 'armor', 'cosmetic', false, 100, 0, 0, 7, 8, 'rare', false),
  ('armor_armoire_greenFestivalYukata', 'Festival de Yukata Verde', 'armor', 'cosmetic', false, 100, 0, 0, 8, 8, 'rare', false),
  ('armor_armoire_merchantTunic', 'Túnica do Comerciante', 'armor', 'cosmetic', false, 100, 0, 0, 0, 10, 'uncommon', false),
  ('armor_armoire_vikingTunic', 'Túnica Viking', 'armor', 'cosmetic', false, 100, 8, 0, 6, 0, 'rare', false),
  ('armor_armoire_swanDancerTutu', 'Conjunto da Dança do Cisne', 'armor', 'cosmetic', false, 100, 8, 8, 0, 0, 'rare', false),
  ('armor_armoire_yellowPartyDress', 'Túnica Amarela Festiva', 'armor', 'cosmetic', false, 100, 8, 7, 0, 7, 'epic', true),
  ('armor_armoire_antiProcrastinationArmor', 'Armadura Anti-Procrastinação', 'armor', 'cosmetic', false, 100, 15, 0, 0, 0, 'rare', false),
  ('armor_armoire_farrierOutfit', 'Roupas do Tratador de Cavalos', 'armor', 'cosmetic', false, 100, 0, 6, 6, 6, 'rare', false),
  ('armor_armoire_candlestickMakerOutfit', 'Traje do Criador de Castiçais', 'armor', 'cosmetic', false, 100, 0, 0, 12, 0, 'uncommon', false),
  ('armor_armoire_wovenRobes', 'Túnica Tecida', 'armor', 'cosmetic', false, 100, 0, 9, 8, 0, 'rare', false),
  ('armor_armoire_lamplightersGreatcoat', 'Sobretudo do Acendedor de Lampiões', 'armor', 'cosmetic', false, 100, 0, 0, 0, 14, 'rare', false),
  ('armor_armoire_coachDriverLivery', 'Terno do Cocheiro', 'armor', 'cosmetic', false, 100, 12, 0, 0, 0, 'uncommon', false),
  ('armor_armoire_robeOfDiamonds', 'Túnica de Diamantes', 'armor', 'cosmetic', false, 100, 0, 0, 0, 13, 'rare', false),
  ('armor_armoire_flutteryFrock', 'Vestido Borboletante', 'armor', 'cosmetic', false, 100, 5, 0, 5, 5, 'rare', false),
  ('armor_armoire_cobblersCoveralls', 'Macacão de Sapateiro', 'armor', 'cosmetic', false, 100, 7, 0, 0, 7, 'rare', false),
  ('armor_armoire_glassblowersCoveralls', 'Macacão do Vidreiro', 'armor', 'cosmetic', false, 100, 0, 0, 8, 0, 'uncommon', false),
  ('armor_armoire_bluePartyDress', 'Vestido de Festa Azul', 'armor', 'cosmetic', false, 100, 8, 0, 7, 7, 'epic', true),
  ('armor_armoire_piraticalPrincessGown', 'Vestido da Princesa Pirática', 'armor', 'cosmetic', false, 100, 0, 0, 0, 7, 'uncommon', false),
  ('armor_armoire_jeweledArcherArmor', 'Armadura de Arqueiro Ornamentado', 'armor', 'cosmetic', false, 100, 0, 0, 15, 0, 'rare', false),
  ('armor_armoire_coverallsOfBookbinding', 'Macacão de Encadernador', 'armor', 'cosmetic', false, 100, 0, 0, 10, 5, 'rare', false),
  ('armor_armoire_robeOfSpades', 'Túnica de Espadas', 'armor', 'cosmetic', false, 100, 13, 0, 0, 0, 'rare', false),
  ('armor_armoire_softBlueSuit', 'Traje Azul Suave', 'armor', 'cosmetic', false, 100, 0, 10, 0, 5, 'rare', false),
  ('armor_armoire_softGreenSuit', 'Traje Verde Suave', 'armor', 'cosmetic', false, 100, 0, 7, 7, 0, 'rare', false),
  ('armor_armoire_softRedSuit', 'Traje Vermelho Suave', 'armor', 'cosmetic', false, 100, 5, 8, 0, 0, 'rare', false),
  ('armor_armoire_scribesRobe', 'Vestes do Escriba', 'armor', 'cosmetic', false, 100, 0, 7, 0, 7, 'rare', false),
  ('armor_armoire_chefsJacket', 'Casaco do Chef', 'armor', 'cosmetic', false, 100, 0, 10, 0, 0, 'uncommon', false),
  ('armor_armoire_vernalVestment', 'Vestimenta Vernal', 'armor', 'cosmetic', false, 100, 6, 6, 0, 0, 'uncommon', false),
  ('armor_armoire_nephriteArmor', 'Armadura de Nefrita', 'armor', 'cosmetic', false, 100, 7, 0, 0, 6, 'rare', false),
  ('armor_armoire_boatingJacket', 'Jaqueta de Barco', 'armor', 'cosmetic', false, 100, 6, 6, 0, 6, 'rare', false),
  ('armor_armoire_astronomersRobe', 'Roupão de Astrônomo', 'armor', 'cosmetic', false, 100, 0, 0, 8, 8, 'rare', false),
  ('armor_armoire_invernessCape', 'Capa de Detetive', 'armor', 'cosmetic', false, 100, 0, 7, 0, 7, 'rare', false),
  ('armor_armoire_shadowMastersRobe', 'Vestes do(a) Mestre das Sombras', 'armor', 'cosmetic', false, 100, 0, 0, 12, 0, 'uncommon', false),
  ('armor_armoire_alchemistsRobe', 'Vestes de Alquimista', 'armor', 'cosmetic', false, 100, 0, 0, 8, 5, 'rare', false),
  ('armor_armoire_duffleCoat', 'Casaco de lã', 'armor', 'cosmetic', false, 100, 0, 0, 7, 7, 'rare', false),
  ('armor_armoire_layerCakeArmor', 'Armadura Bolo de Camada', 'armor', 'cosmetic', false, 100, 0, 0, 13, 0, 'rare', false),
  ('armor_armoire_matchMakersApron', 'Avental de Fabricante de Fósforos', 'armor', 'cosmetic', false, 100, 8, 7, 7, 0, 'epic', true),
  ('armor_armoire_baseballUniform', 'Uniforme de Beisebol', 'armor', 'cosmetic', false, 100, 11, 0, 11, 0, 'epic', true),
  ('armor_armoire_boxArmor', 'Armadura de Caixa de Papelão', 'armor', 'cosmetic', false, 100, 0, 0, 5, 5, 'uncommon', false),
  ('armor_armoire_fiddlersCoat', 'Casaco do(a) violinista', 'armor', 'cosmetic', false, 100, 0, 0, 6, 0, 'common', false),
  ('armor_armoire_pirateOutfit', 'Roupa de Pirata', 'armor', 'cosmetic', false, 100, 0, 4, 4, 0, 'uncommon', false),
  ('armor_armoire_heroicHerbalistRobe', 'Manto do Herbalista Heróico', 'armor', 'cosmetic', false, 100, 0, 7, 7, 0, 'rare', false),
  ('armor_armoire_guardiansGown', 'Vestido da Guardiã', 'armor', 'cosmetic', false, 100, 0, 7, 0, 0, 'uncommon', false),
  ('armor_armoire_autumnEnchantersCloak', 'Manto do(a) Encantador(a) de Outono', 'armor', 'cosmetic', false, 100, 0, 12, 0, 0, 'uncommon', false),
  ('armor_armoire_doubletOfClubs', 'Gibão de Paus', 'armor', 'cosmetic', false, 100, 0, 0, 10, 0, 'uncommon', false),
  ('armor_armoire_dressingGown', 'Roupão confortável', 'armor', 'cosmetic', false, 100, 0, 0, 12, 0, 'uncommon', false),
  ('armor_armoire_blueMoonShozoku', 'Armadura Lua Azul', 'armor', 'cosmetic', false, 100, 0, 0, 8, 0, 'uncommon', false),
  ('armor_armoire_softPinkSuit', 'Traje Rosa Suave', 'armor', 'cosmetic', false, 100, 0, 0, 0, 12, 'uncommon', false),
  ('armor_armoire_jadeArmor', 'Armadura de Jade', 'armor', 'cosmetic', false, 100, 0, 0, 0, 8, 'uncommon', false),
  ('armor_armoire_clownsMotley', 'Roupa Colorida de Palhaço', 'armor', 'cosmetic', false, 100, 7, 0, 0, 0, 'uncommon', false),
  ('armor_armoire_medievalLaundryOutfit', 'Vestimenta de Lavar Roupas', 'armor', 'cosmetic', false, 100, 0, 0, 6, 0, 'common', false),
  ('armor_armoire_medievalLaundryDress', 'Avental de Lavar Roupas', 'armor', 'cosmetic', false, 100, 0, 0, 6, 0, 'common', false),
  ('armor_armoire_bathtub', 'Banheira', 'armor', 'cosmetic', false, 100, 0, 0, 8, 0, 'uncommon', false),
  ('armor_armoire_bagpipersKilt', 'Kilt do Gaiteiro', 'armor', 'cosmetic', false, 100, 0, 0, 6, 0, 'common', false),
  ('armor_armoire_heraldsTunic', 'Túnica do Arauto', 'armor', 'cosmetic', false, 100, 0, 0, 6, 0, 'common', false),
  ('armor_armoire_softBlackSuit', 'Traje Preto Macio', 'armor', 'cosmetic', false, 100, 0, 0, 7, 7, 'rare', false),
  ('armor_armoire_shootingStarCostume', 'Vestes de Estrela', 'armor', 'cosmetic', false, 100, 0, 0, 10, 0, 'uncommon', false),
  ('armor_armoire_softVioletSuit', 'Traje Violeta Macio', 'armor', 'cosmetic', false, 100, 7, 0, 7, 0, 'rare', false),
  ('armor_armoire_gardenersOveralls', 'Macacão de Jardineiro', 'armor', 'cosmetic', false, 100, 0, 0, 7, 0, 'uncommon', false),
  ('armor_armoire_strawRaincoat', 'Capa de Chuva de Palha', 'armor', 'cosmetic', false, 100, 0, 0, 9, 0, 'uncommon', false),
  ('armor_armoire_fancyPirateSuit', 'Jaqueta Pirata Chique', 'armor', 'cosmetic', false, 100, 0, 4, 4, 0, 'uncommon', false),
  ('armor_armoire_sheetGhostCostume', 'Fantasia Fantasma do Lençol', 'armor', 'cosmetic', false, 100, 0, 0, 10, 0, 'uncommon', false),
  ('armor_armoire_jewelersApron', 'Avental de Joalheiro', 'armor', 'cosmetic', false, 100, 0, 10, 0, 0, 'uncommon', false),
  ('armor_armoire_shawlCollarCoat', 'Casaco Gola Xale', 'armor', 'cosmetic', false, 100, 0, 0, 8, 0, 'uncommon', false),
  ('armor_armoire_teaGown', 'Vestido de Chá', 'armor', 'cosmetic', false, 100, 5, 5, 0, 0, 'uncommon', false),
  ('armor_armoire_basketballUniform', 'Uniforme de Basquete', 'armor', 'cosmetic', false, 100, 0, 0, 0, 10, 'uncommon', false),
  ('armor_armoire_paintersApron', 'Avental de Pintor', 'armor', 'cosmetic', false, 100, 0, 0, 10, 0, 'uncommon', false),
  ('armor_armoire_stripedRainbowShirt', 'Camisa Arco-íris Listrada', 'armor', 'cosmetic', false, 100, 7, 7, 0, 0, 'rare', false),
  ('armor_armoire_diagonalRainbowShirt', 'Camisa Arco-íris Diagonal', 'armor', 'cosmetic', false, 100, 0, 0, 7, 7, 'rare', false),
  ('armor_armoire_admiralsUniform', 'Uniforme de Almirante', 'armor', 'cosmetic', false, 100, 7, 0, 7, 0, 'rare', false),
  ('armor_armoire_karateGi', 'Karategi', 'armor', 'cosmetic', false, 100, 10, 0, 0, 0, 'uncommon', false),
  ('armor_armoire_greenFluffTrimmedCoat', 'Casaco com Acabamento em Pelúcia Verde', 'armor', 'cosmetic', false, 100, 8, 8, 0, 0, 'rare', false),
  ('armor_armoire_schoolUniformSkirt', 'Uniforme Escolar com Saia', 'armor', 'cosmetic', false, 100, 0, 5, 0, 0, 'common', false),
  ('armor_armoire_schoolUniformPants', 'Uniforme Escolar com Calças', 'armor', 'cosmetic', false, 100, 0, 5, 0, 0, 'common', false),
  ('armor_armoire_softWhiteSuit', 'Traje Branco Suave', 'armor', 'cosmetic', false, 100, 0, 0, 7, 10, 'rare', false),
  ('armor_armoire_hattersSuit', 'Traje de Chapeleiro', 'armor', 'cosmetic', false, 100, 0, 0, 9, 0, 'uncommon', false),
  ('armor_armoire_smileyShirt', 'Camiseta do Rosto Sorridente', 'armor', 'cosmetic', false, 100, 0, 4, 0, 4, 'uncommon', false),
  ('armor_armoire_pottersApron', 'Avental de Oleiro', 'armor', 'cosmetic', false, 100, 8, 0, 0, 0, 'uncommon', false),
  ('armor_armoire_yellowStripedSwimsuit', 'Traje de Banho com Listras Amarelas', 'armor', 'cosmetic', false, 100, 0, 0, 13, 0, 'rare', false),
  ('armor_armoire_blueStripedSwimsuit', 'Traje de Banho com Listras Azuis', 'armor', 'cosmetic', false, 100, 0, 0, 13, 0, 'rare', false),
  ('armor_armoire_corsairsCoatAndCape', 'Casaco e Capa de Corsário', 'armor', 'cosmetic', false, 100, 0, 0, 14, 0, 'rare', false),
  ('armor_armoire_dragonKnightsArmor', 'Armadura do Cavaleiro-Dragão', 'armor', 'cosmetic', false, 100, 8, 0, 0, 0, 'uncommon', false),
  ('armor_armoire_funnyFoolCostume', 'Fantasia Engraçada de Bobo', 'armor', 'cosmetic', false, 100, 15, 0, 0, 0, 'rare', false),
  ('armor_armoire_stormKnightArmor', 'Armadura do Cavaleiro da Tempestade', 'armor', 'cosmetic', false, 100, 0, 0, 0, 11, 'uncommon', false),
  ('armor_armoire_festiveHelperOveralls', 'Macacão de Ajudante Festivo', 'armor', 'cosmetic', false, 100, 0, 0, 12, 0, 'uncommon', false),
  ('armor_armoire_snowyFluffTrimmedCoat', 'Casaco de Penugem Nevada', 'armor', 'cosmetic', false, 100, 6, 6, 0, 0, 'uncommon', false),
  ('armor_armoire_springPetalYukata', 'Yukata de Pétalas de Primavera', 'armor', 'cosmetic', false, 100, 8, 0, 8, 0, 'rare', false),
  ('armor_armoire_sillyOrangeTuxedo', 'smoking laranja bobo', 'armor', 'cosmetic', false, 100, 0, 0, 12, 0, 'uncommon', false),
  ('armor_armoire_sillierBlueTuxedo', 'Smoking Azul Mais Ridículo', 'armor', 'cosmetic', false, 100, 12, 0, 0, 0, 'uncommon', false),
  ('armor_armoire_gildedKnightsPlate', 'Armadura do Cavaleiro Dourado', 'armor', 'cosmetic', false, 100, 0, 0, 0, 11, 'uncommon', false),
  ('armor_armoire_beekeepersSuit', 'Traje de Apicultor', 'armor', 'cosmetic', false, 100, 0, 0, 12, 0, 'uncommon', false),
  ('armor_armoire_flyFishingWaders', 'Calças de pesca com mosca', 'armor', 'cosmetic', false, 100, 7, 0, 7, 0, 'rare', false),
  ('armor_armoire_redWaistcoat', 'Jaleco Vermelho', 'armor', 'cosmetic', false, 100, 8, 0, 8, 0, 'rare', false),
  ('armor_armoire_softOrangeSuit', 'Terno laranja claro', 'armor', 'cosmetic', false, 100, 8, 0, 8, 0, 'rare', false),
  ('armor_armoire_blackPartyDress', 'Vestido de Festa Preto', 'armor', 'cosmetic', false, 100, 8, 7, 7, 0, 'epic', true),
  ('armor_armoire_blacksmithsApron', 'Avental de Ferreiro', 'armor', 'cosmetic', false, 100, 0, 0, 11, 0, 'uncommon', false),
  ('armor_armoire_loneCowpokeOutfit', 'Traje de Vaqueiro Solitário', 'armor', 'cosmetic', false, 100, 0, 0, 10, 0, 'uncommon', false),
  ('armor_armoire_softYellowSuit', 'Traje Amarelo Macio', 'armor', 'cosmetic', false, 100, 9, 0, 9, 0, 'rare', false),
  ('armor_armoire_handstandOutfit', 'Parada de mão', 'armor', 'cosmetic', false, 100, 0, 0, 0, 10, 'uncommon', false),
  ('armor_armoire_kendoBogu', 'Kendōgu', 'armor', 'cosmetic', false, 100, 0, 0, 7, 0, 'uncommon', false),
  ('armor_armoire_secretsCloak', 'Secrets Cloak', 'armor', 'cosmetic', false, 100, 0, 5, 0, 5, 'uncommon', false),
  ('head_healer_1', 'Tiara de Quartzo', 'head', 'healer', false, 42, 0, 1, 2, 0, 'common', false),
  ('head_healer_2', 'Tiara de Ametista', 'head', 'healer', false, 42, 0, 1, 2, 0, 'common', false),
  ('head_healer_3', 'Tiara de Safira', 'head', 'healer', false, 42, 0, 1, 2, 0, 'common', false),
  ('head_healer_4', 'Diadema de Esmeralda', 'head', 'healer', false, 56, 1, 1, 2, 0, 'common', false),
  ('head_healer_5', 'Diadema Real', 'head', 'healer', false, 168, 2, 3, 6, 1, 'uncommon', false),
  ('head_wizard_1', 'Chapéu de Mágico', 'head', 'wizard', false, 42, 0, 2, 0, 1, 'common', false),
  ('head_wizard_2', 'Cornuthaum', 'head', 'wizard', false, 42, 0, 2, 0, 1, 'common', false),
  ('head_wizard_3', 'Chapéu do Astrólogo', 'head', 'wizard', false, 56, 0, 2, 1, 1, 'common', false),
  ('head_wizard_4', 'Chapéu do Arquimago', 'head', 'wizard', false, 56, 0, 2, 1, 1, 'common', false),
  ('head_wizard_5', 'Chapéu do Mago Real', 'head', 'wizard', false, 224, 1, 8, 2, 5, 'rare', false),
  ('head_rogue_1', 'Capuz de Couro', 'head', 'rogue', false, 42, 1, 0, 0, 2, 'common', false),
  ('head_rogue_2', 'Capuz de Couro Preto', 'head', 'rogue', false, 42, 1, 0, 0, 2, 'common', false),
  ('head_rogue_3', 'Capuz de Camuflagem', 'head', 'rogue', false, 56, 1, 0, 1, 2, 'common', false),
  ('head_rogue_4', 'Capuz Penumbral', 'head', 'rogue', false, 168, 3, 1, 2, 6, 'uncommon', false),
  ('head_rogue_5', 'Capuz Umbral', 'head', 'rogue', false, 238, 5, 1, 3, 8, 'rare', false),
  ('head_warrior_1', 'Elmo de Couro', 'head', 'warrior', false, 42, 2, 0, 1, 0, 'common', false),
  ('head_warrior_2', 'Coifa de Malha de Aço', 'head', 'warrior', false, 42, 2, 0, 1, 0, 'common', false),
  ('head_warrior_3', 'Elmo de Placa Metálica', 'head', 'warrior', false, 56, 2, 0, 1, 1, 'common', false),
  ('head_warrior_4', 'Elmo Vermelho', 'head', 'warrior', false, 126, 5, 0, 3, 1, 'uncommon', false),
  ('head_warrior_5', 'Elmo Dourado', 'head', 'warrior', false, 238, 8, 1, 5, 3, 'rare', false),
  ('head_special_0', 'Elmo Sombrio', 'head', 'cosmetic', false, 150, 0, 22, 0, 0, 'epic', true),
  ('head_special_1', 'Elmo de Cristal', 'head', 'cosmetic', false, 170, 6, 6, 5, 5, 'epic', true),
  ('head_special_2', 'Elmo Inominável', 'head', 'cosmetic', false, 200, 13, 12, 0, 0, 'legendary', true),
  ('head_special_takeThis', 'Elmo Take This', 'head', 'cosmetic', false, 120, 6, 6, 5, 5, 'epic', true),
  ('head_special_fireCoralCirclet', 'Tiara do Coral de Fogo', 'head', 'cosmetic', false, 130, 0, 0, 0, 15, 'rare', false),
  ('head_special_pyromancersTurban', 'Turbante do Piromante', 'head', 'cosmetic', false, 130, 15, 0, 0, 0, 'rare', false),
  ('head_special_bardHat', 'Boina de Bardo', 'head', 'cosmetic', false, 18, 0, 3, 0, 0, 'common', false),
  ('head_special_lunarWarriorHelm', 'Elmo de Guerreiro Lunar', 'head', 'cosmetic', false, 130, 7, 7, 0, 0, 'rare', false)
on conflict (id) do update set name = excluded.name, slot = excluded.slot, hero_class = excluded.hero_class, two_handed = excluded.two_handed, price = excluded.price, str = excluded.str, int = excluded.int, con = excluded.con, per = excluded.per, rarity = excluded.rarity, drop_only = excluded.drop_only;

insert into public.game_gear_catalog (id, name, slot, hero_class, two_handed, price, str, int, con, per, rarity, drop_only) values
  ('head_special_mammothRiderHelm', 'Elmo de Cavaleiros de Mamute', 'head', 'cosmetic', false, 130, 0, 0, 0, 15, 'rare', false),
  ('head_special_roguishRainbowMessengerHood', 'Capuz do Mensageiro do Arco-íris Maroto', 'head', 'cosmetic', false, 130, 0, 0, 15, 0, 'rare', false),
  ('head_special_pageHelm', 'Elmo da Página', 'head', 'cosmetic', false, 96, 0, 0, 0, 16, 'rare', false),
  ('head_special_clandestineCowl', 'Capuz do Clandestino', 'head', 'cosmetic', false, 96, 0, 0, 0, 16, 'rare', false),
  ('head_special_snowSovereignCrown', 'Coroa do Soberano da Neve', 'head', 'cosmetic', false, 96, 0, 0, 16, 0, 'rare', false),
  ('head_special_spikedHelm', 'Elmo Espinhado', 'head', 'cosmetic', false, 96, 16, 0, 0, 0, 'rare', false),
  ('head_special_dandyHat', 'Chapéu Elegante', 'head', 'cosmetic', false, 102, 0, 0, 17, 0, 'rare', false),
  ('head_special_kabuto', 'Kabuto', 'head', 'cosmetic', false, 102, 0, 17, 0, 0, 'rare', false),
  ('head_special_nye', 'Chapéu Festivo Absurdo', 'head', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('head_special_turkeyHelmBase', 'Elmo de Peru', 'head', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('head_special_yeti', 'Elmo de Domador de Yeti', 'head', 'warrior', false, 126, 5, 0, 3, 1, 'uncommon', false),
  ('head_special_ski', 'Elmo Assa-esqui-no', 'head', 'rogue', false, 182, 4, 1, 2, 6, 'rare', false),
  ('head_special_candycane', 'Chapéu de Bastão Doce', 'head', 'wizard', false, 56, 0, 2, 1, 1, 'common', false),
  ('head_special_snowflake', 'Coroa Floco de Neve', 'head', 'healer', false, 56, 1, 1, 2, 0, 'common', false),
  ('head_special_springRogue', 'Máscara Furtiva de Gatinho', 'head', 'rogue', false, 182, 4, 1, 2, 6, 'rare', false),
  ('head_special_springWarrior', 'Capacete de Trevo Metálico', 'head', 'warrior', false, 126, 5, 0, 3, 1, 'uncommon', false),
  ('head_special_springMage', 'Chapéu de Queijo-Suíço', 'head', 'wizard', false, 56, 0, 2, 1, 1, 'common', false),
  ('head_special_springHealer', 'Coroa da Amizade', 'head', 'healer', false, 56, 1, 1, 2, 0, 'common', false),
  ('head_special_summerRogue', 'Chapéu de Pirata', 'head', 'rogue', false, 182, 4, 1, 2, 6, 'rare', false),
  ('head_special_summerWarrior', 'Bandana de Marujo', 'head', 'warrior', false, 126, 5, 0, 3, 1, 'uncommon', false),
  ('head_special_summerMage', 'Chapéu Envolto em Algas', 'head', 'wizard', false, 56, 0, 2, 1, 1, 'common', false),
  ('head_special_summerHealer', 'Coroa de Coral', 'head', 'healer', false, 56, 1, 1, 2, 0, 'common', false),
  ('head_special_fallRogue', 'Capuz Vermelho-Sangue', 'head', 'rogue', false, 182, 4, 1, 2, 6, 'rare', false),
  ('head_special_fallWarrior', 'Couro Cabeludo de Monstro da Ciência', 'head', 'warrior', false, 126, 5, 0, 3, 1, 'uncommon', false),
  ('head_special_fallMage', 'Chapéu Pontudo', 'head', 'wizard', false, 56, 0, 2, 1, 1, 'common', false),
  ('head_special_fallHealer', 'Capacete de Gaze', 'head', 'healer', false, 56, 1, 1, 2, 0, 'common', false),
  ('head_special_winter2015Rogue', 'Máscara de Dragão de Gelo', 'head', 'rogue', false, 182, 4, 1, 2, 6, 'rare', false),
  ('head_special_winter2015Warrior', 'Capacete de Biscoito de Gengibre', 'head', 'warrior', false, 126, 5, 0, 3, 1, 'uncommon', false),
  ('head_special_winter2015Mage', 'Chapéu de Aurora', 'head', 'wizard', false, 70, 0, 3, 1, 1, 'common', false),
  ('head_special_winter2015Healer', 'Aquecedores de Orelhas Fofinhos', 'head', 'healer', false, 56, 1, 1, 2, 0, 'common', false),
  ('head_special_nye2014', 'Chapéu Festivo Bobo', 'head', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('head_special_spring2015Rogue', 'Elmo à Prova de Fogo', 'head', 'rogue', false, 182, 4, 1, 2, 6, 'rare', false),
  ('head_special_spring2015Warrior', 'Cuidado: Elmo', 'head', 'warrior', false, 126, 5, 0, 3, 1, 'uncommon', false),
  ('head_special_spring2015Mage', 'Chapéu de Ilusionista', 'head', 'wizard', false, 70, 0, 3, 1, 1, 'common', false),
  ('head_special_spring2015Healer', 'Coroa Confortante', 'head', 'healer', false, 70, 1, 2, 2, 0, 'common', false),
  ('head_special_summer2015Rogue', 'Chapéu dos Renegados', 'head', 'rogue', false, 196, 4, 1, 2, 7, 'rare', false),
  ('head_special_summer2015Warrior', 'Elmo Ocêanico com Jóias', 'head', 'warrior', false, 126, 5, 0, 3, 1, 'uncommon', false),
  ('head_special_summer2015Mage', 'Cachecol de Vidente', 'head', 'wizard', false, 70, 0, 3, 1, 1, 'common', false),
  ('head_special_summer2015Healer', 'Quepe de Marinheiro', 'head', 'healer', false, 70, 1, 2, 2, 0, 'common', false),
  ('head_special_fall2015Rogue', 'Asas de Morcego', 'head', 'rogue', false, 196, 4, 1, 2, 7, 'rare', false),
  ('head_special_fall2015Warrior', 'Chapéu de Espantalho', 'head', 'warrior', false, 126, 5, 0, 3, 1, 'uncommon', false),
  ('head_special_fall2015Mage', 'Chapéu Costurado', 'head', 'wizard', false, 70, 0, 3, 1, 1, 'common', false),
  ('head_special_fall2015Healer', 'Chapéu de Sapo', 'head', 'healer', false, 70, 1, 2, 2, 0, 'common', false),
  ('head_special_gaymerx', 'Elmo dos Guerreiros Arco-Íris', 'head', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('head_special_winter2016Rogue', 'Capacete de Chocolate Quente', 'head', 'rogue', false, 196, 4, 1, 2, 7, 'rare', false),
  ('head_special_winter2016Warrior', 'Boné-co de Neve', 'head', 'warrior', false, 126, 5, 0, 3, 1, 'uncommon', false),
  ('head_special_winter2016Mage', 'Capa de Snowboarder', 'head', 'wizard', false, 70, 0, 3, 1, 1, 'common', false),
  ('head_special_winter2016Healer', 'Elmo Alado de Fada', 'head', 'healer', false, 70, 1, 2, 2, 0, 'common', false),
  ('head_special_nye2015', 'Chapéu Festivo Ridículo', 'head', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('head_special_spring2016Rogue', 'Máscara de Cachorrinho Bonitinho', 'head', 'rogue', false, 196, 4, 1, 2, 7, 'rare', false),
  ('head_special_spring2016Warrior', 'Elmo de Rato Guarda', 'head', 'warrior', false, 126, 5, 0, 3, 1, 'uncommon', false),
  ('head_special_spring2016Mage', 'Grande Chapéu de Malkin', 'head', 'wizard', false, 70, 0, 3, 1, 1, 'common', false),
  ('head_special_spring2016Healer', 'Diadema de Flores', 'head', 'healer', false, 70, 1, 2, 2, 0, 'common', false),
  ('head_special_summer2016Rogue', 'Capacete de Enguia', 'head', 'rogue', false, 196, 4, 1, 2, 7, 'rare', false),
  ('head_special_summer2016Warrior', 'Capacete de Tubarão', 'head', 'warrior', false, 140, 5, 1, 3, 1, 'uncommon', false),
  ('head_special_summer2016Mage', 'Chapéu de Esguicho', 'head', 'wizard', false, 70, 0, 3, 1, 1, 'common', false),
  ('head_special_summer2016Healer', 'Capacete de Cavalo-Marinho', 'head', 'healer', false, 70, 1, 2, 2, 0, 'common', false),
  ('head_special_fall2016Rogue', 'Elmo Viúva Negra', 'head', 'rogue', false, 196, 4, 1, 2, 7, 'rare', false),
  ('head_special_fall2016Warrior', 'Elmo Retorcido', 'head', 'warrior', false, 140, 5, 1, 3, 1, 'uncommon', false),
  ('head_special_fall2016Mage', 'Capuz da Maldade', 'head', 'wizard', false, 84, 0, 3, 1, 2, 'common', false),
  ('head_special_fall2016Healer', 'Coroa da Medusa', 'head', 'healer', false, 70, 1, 2, 2, 0, 'common', false),
  ('head_special_winter2017Rogue', 'Elmo Gelado', 'head', 'rogue', false, 196, 4, 1, 2, 7, 'rare', false),
  ('head_special_winter2017Warrior', 'Elmo de Hóquei', 'head', 'warrior', false, 140, 5, 1, 3, 1, 'uncommon', false),
  ('head_special_winter2017Mage', 'Elmo de Lodo do Inverno', 'head', 'wizard', false, 84, 0, 3, 1, 2, 'common', false),
  ('head_special_winter2017Healer', 'Elmo Champagne', 'head', 'healer', false, 70, 1, 2, 2, 0, 'common', false),
  ('head_special_nye2016', 'Chapéu de Festa Espalhafatoso', 'head', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('head_special_spring2017Rogue', 'Elmo de Coelhinho Sorrateiro', 'head', 'rogue', false, 196, 4, 1, 2, 7, 'rare', false),
  ('head_special_spring2017Warrior', 'Elmo Felino', 'head', 'warrior', false, 140, 5, 1, 3, 1, 'uncommon', false),
  ('head_special_spring2017Mage', 'Chapéu de Conjurador Canino', 'head', 'wizard', false, 84, 0, 3, 1, 2, 'common', false),
  ('head_special_spring2017Healer', 'Tiara de Pétalas', 'head', 'healer', false, 70, 1, 2, 2, 0, 'common', false),
  ('head_special_summer2017Rogue', 'Elmo de Dragão do Mar', 'head', 'rogue', false, 196, 4, 1, 2, 7, 'rare', false),
  ('head_special_summer2017Warrior', 'Elmo do Castelo de Areia', 'head', 'warrior', false, 140, 5, 1, 3, 1, 'uncommon', false),
  ('head_special_summer2017Mage', 'Chapéu do Turbilhão', 'head', 'wizard', false, 84, 0, 3, 1, 2, 'common', false),
  ('head_special_summer2017Healer', 'Coroa das Criaturas do Mar', 'head', 'healer', false, 70, 1, 2, 2, 0, 'common', false),
  ('head_special_namingDay2017', 'Elmo de Grifo Roxo Real', 'head', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('head_special_fall2017Rogue', 'Elmo Lanterna de Abóbora', 'head', 'rogue', false, 196, 4, 1, 2, 7, 'rare', false),
  ('head_special_fall2017Warrior', 'Elmo de Doce de Milho', 'head', 'warrior', false, 140, 5, 1, 3, 1, 'uncommon', false),
  ('head_special_fall2017Mage', 'Chapéu da Festa à Fantasia', 'head', 'wizard', false, 98, 0, 4, 1, 2, 'uncommon', false),
  ('head_special_fall2017Healer', 'Elmo da Casa Assombrada', 'head', 'healer', false, 84, 1, 2, 3, 0, 'common', false),
  ('head_special_nye2017', 'Chapéu Festivo Fantasioso', 'head', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('head_special_winter2018Rogue', 'Elmo de Rena', 'head', 'rogue', false, 196, 4, 1, 2, 7, 'rare', false),
  ('head_special_winter2018Warrior', 'Elmo Caixa de Presente', 'head', 'warrior', false, 140, 5, 1, 3, 1, 'uncommon', false),
  ('head_special_winter2018Mage', 'Cartola Brilhante', 'head', 'wizard', false, 98, 0, 4, 1, 2, 'uncommon', false),
  ('head_special_winter2018Healer', 'Capuz de Visco', 'head', 'healer', false, 84, 1, 2, 3, 0, 'common', false),
  ('head_special_spring2018Rogue', 'Elmo Bico de Pato', 'head', 'rogue', false, 196, 4, 1, 2, 7, 'rare', false),
  ('head_special_spring2018Warrior', 'Elmo de Raios', 'head', 'warrior', false, 140, 5, 1, 3, 1, 'uncommon', false),
  ('head_special_spring2018Mage', 'Elmo Tulipa', 'head', 'wizard', false, 98, 0, 4, 1, 2, 'uncommon', false),
  ('head_special_spring2018Healer', 'Tiara Escarlate', 'head', 'healer', false, 84, 1, 2, 3, 0, 'common', false),
  ('head_special_summer2018Rogue', 'Chapéu de Pesca', 'head', 'rogue', false, 196, 4, 1, 2, 7, 'rare', false),
  ('head_special_summer2018Warrior', 'Barbatana Betta', 'head', 'warrior', false, 140, 5, 1, 3, 1, 'uncommon', false),
  ('head_special_summer2018Mage', 'Crista do Leão-Maguinho', 'head', 'wizard', false, 98, 0, 4, 1, 2, 'uncommon', false),
  ('head_special_summer2018Healer', 'Coroa do Monarca Atlântico', 'head', 'healer', false, 84, 1, 2, 3, 0, 'common', false),
  ('head_special_fall2018Rogue', 'Face do Alter Ego', 'head', 'rogue', false, 210, 5, 1, 2, 7, 'rare', false),
  ('head_special_fall2018Warrior', 'Face do Minotauro', 'head', 'warrior', false, 140, 5, 1, 3, 1, 'uncommon', false),
  ('head_special_fall2018Mage', 'Chapéu do Docemago', 'head', 'wizard', false, 98, 0, 4, 1, 2, 'uncommon', false),
  ('head_special_fall2018Healer', 'Elmo Faminto', 'head', 'healer', false, 84, 1, 2, 3, 0, 'common', false),
  ('head_special_turkeyHelmGilded', 'Elmo de Peru Dourado', 'head', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('head_special_winter2019Rogue', 'Elmo de Flor-Do-Natal', 'head', 'rogue', false, 210, 5, 1, 2, 7, 'rare', false),
  ('head_special_winter2019Warrior', 'Elmo Glacial', 'head', 'warrior', false, 140, 5, 1, 3, 1, 'uncommon', false),
  ('head_special_winter2019Mage', 'Fogos de Artifício Flamejantes', 'head', 'wizard', false, 98, 0, 4, 1, 2, 'uncommon', false),
  ('head_special_winter2019Healer', 'Coroa Estrelada', 'head', 'healer', false, 98, 1, 2, 4, 0, 'uncommon', false),
  ('head_special_nye2018', 'Chapéu Festivo Estranho', 'head', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('head_special_piDay', 'Chapéu Pi', 'head', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('head_special_spring2019Rogue', 'Elmo de Nuvem', 'head', 'rogue', false, 210, 5, 1, 2, 7, 'rare', false),
  ('head_special_spring2019Warrior', 'Elmo de Orquídea', 'head', 'warrior', false, 140, 5, 1, 3, 1, 'uncommon', false),
  ('head_special_spring2019Mage', 'Chapéu de Âmbar', 'head', 'wizard', false, 98, 0, 4, 1, 2, 'uncommon', false),
  ('head_special_spring2019Healer', 'Elmo de Robin', 'head', 'healer', false, 98, 1, 2, 4, 0, 'uncommon', false),
  ('head_special_summer2019Rogue', 'Elmo de Tubarão-Martelo', 'head', 'rogue', false, 210, 5, 1, 2, 7, 'rare', false),
  ('head_special_summer2019Warrior', 'Elmo Tartaruga', 'head', 'warrior', false, 140, 5, 1, 3, 1, 'uncommon', false),
  ('head_special_summer2019Mage', 'Chapéu de Lírio', 'head', 'wizard', false, 112, 1, 4, 1, 2, 'uncommon', false),
  ('head_special_summer2019Healer', 'Coroa de Concha', 'head', 'healer', false, 98, 1, 2, 4, 0, 'uncommon', false),
  ('head_special_fall2019Rogue', 'Chapéu de Ópera Antiquado', 'head', 'rogue', false, 210, 5, 1, 2, 7, 'rare', false),
  ('head_special_fall2019Warrior', 'Capacete de Caveira Obsidiana', 'head', 'warrior', false, 140, 5, 1, 3, 1, 'uncommon', false),
  ('head_special_fall2019Mage', 'Máscara do Ciclope', 'head', 'wizard', false, 112, 1, 4, 1, 2, 'uncommon', false),
  ('head_special_fall2019Healer', 'Mitra Sombria', 'head', 'healer', false, 98, 1, 2, 4, 0, 'uncommon', false),
  ('head_special_ks2019', 'Elmo do Grifo Mítico', 'head', 'cosmetic', false, 120, 0, 22, 0, 0, 'epic', true),
  ('head_special_winter2020Rogue', 'Touca Fofinha', 'head', 'rogue', false, 210, 5, 1, 2, 7, 'rare', false),
  ('head_special_winter2020Warrior', 'Cocar de poeira de neve', 'head', 'warrior', false, 140, 5, 1, 3, 1, 'uncommon', false),
  ('head_special_winter2020Mage', 'Coroa de Sino', 'head', 'wizard', false, 112, 1, 4, 1, 2, 'uncommon', false),
  ('head_special_winter2020Healer', 'Emblema de Estrela-de-anis', 'head', 'healer', false, 98, 1, 2, 4, 0, 'uncommon', false),
  ('head_special_nye2019', 'Chapéu de Festa Escandaloso', 'head', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('head_special_spring2020Rogue', 'Kabuto Lazulita', 'head', 'rogue', false, 210, 5, 1, 2, 7, 'rare', false),
  ('head_special_spring2020Warrior', 'Elmo de besouro', 'head', 'warrior', false, 140, 5, 1, 3, 1, 'uncommon', false),
  ('head_special_spring2020Mage', 'Chapéu de Goteira', 'head', 'wizard', false, 112, 1, 4, 1, 2, 'uncommon', false),
  ('head_special_spring2020Healer', 'Fascinador da íris', 'head', 'healer', false, 98, 1, 2, 4, 0, 'uncommon', false),
  ('head_special_summer2020Rogue', 'Capacete do Crocodilo', 'head', 'rogue', false, 210, 5, 1, 2, 7, 'rare', false),
  ('head_special_summer2020Warrior', 'Boné do Peixe Cintilante', 'head', 'warrior', false, 140, 5, 1, 3, 1, 'uncommon', false),
  ('head_special_summer2020Mage', 'Crista do Regaleco', 'head', 'wizard', false, 112, 1, 4, 1, 2, 'uncommon', false),
  ('head_special_summer2020Healer', 'Capacete Cravejado de Vidro', 'head', 'healer', false, 98, 1, 2, 4, 0, 'uncommon', false),
  ('head_special_fall2020Rogue', 'Máscara de Pedra de Duas Cabeças', 'head', 'rogue', false, 210, 5, 1, 2, 7, 'rare', false),
  ('head_special_fall2020Warrior', 'Capuz Assustador', 'head', 'warrior', false, 140, 5, 1, 3, 1, 'uncommon', false),
  ('head_special_fall2020Mage', 'Clareza Desperta', 'head', 'wizard', false, 112, 1, 4, 1, 2, 'uncommon', false),
  ('head_special_fall2020Healer', 'Máscara da Morte', 'head', 'healer', false, 98, 1, 2, 4, 0, 'uncommon', false),
  ('head_special_winter2021Rogue', 'Máscara de Hera', 'head', 'rogue', false, 210, 5, 1, 2, 7, 'rare', false),
  ('head_special_winter2021Warrior', 'Capuz Isolado', 'head', 'warrior', false, 154, 5, 1, 3, 2, 'uncommon', false),
  ('head_special_winter2021Mage', 'Capuz Sombra do Luar', 'head', 'wizard', false, 112, 1, 4, 1, 2, 'uncommon', false),
  ('head_special_winter2021Healer', 'Capacete de Explorador(a) do Ártico', 'head', 'healer', false, 98, 1, 2, 4, 0, 'uncommon', false),
  ('head_special_nye2020', 'Chapéu de Festa Extravagante', 'head', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('head_special_spring2021Rogue', 'Chapéu Flores Gêmeas', 'head', 'rogue', false, 210, 5, 1, 2, 7, 'rare', false),
  ('head_special_spring2021Warrior', 'Elmo do Sol', 'head', 'warrior', false, 154, 5, 1, 3, 2, 'uncommon', false),
  ('head_special_spring2021Mage', 'Coroa do Filhote de Cisne', 'head', 'wizard', false, 112, 1, 4, 1, 2, 'uncommon', false),
  ('head_special_spring2021Healer', 'Guirlanda de Salgueiro', 'head', 'healer', false, 112, 1, 2, 4, 1, 'uncommon', false),
  ('head_special_summer2021Rogue', 'Capuz de Peixe-Palhaço', 'head', 'rogue', false, 210, 5, 1, 2, 7, 'rare', false),
  ('head_special_summer2021Warrior', 'Elmo de Peixe-Voador', 'head', 'warrior', false, 154, 5, 1, 3, 2, 'uncommon', false),
  ('head_special_summer2021Mage', 'Crista de Nautilus', 'head', 'wizard', false, 112, 1, 4, 1, 2, 'uncommon', false),
  ('head_special_summer2021Healer', 'Máscara de Papagaio', 'head', 'healer', false, 112, 1, 2, 4, 1, 'uncommon', false),
  ('head_special_fall2021Rogue', 'Engolido pelo Cubo Gelatinoso', 'head', 'rogue', false, 210, 5, 1, 2, 7, 'rare', false),
  ('head_special_fall2021Warrior', 'Gravata sem Cabeça', 'head', 'warrior', false, 154, 5, 1, 3, 2, 'uncommon', false),
  ('head_special_fall2021Mage', 'Máscara Devora Cérebro', 'head', 'wizard', false, 112, 1, 4, 1, 2, 'uncommon', false),
  ('head_special_fall2021Healer', 'Máscara do Invocador', 'head', 'healer', false, 112, 1, 2, 4, 1, 'uncommon', false)
on conflict (id) do update set name = excluded.name, slot = excluded.slot, hero_class = excluded.hero_class, two_handed = excluded.two_handed, price = excluded.price, str = excluded.str, int = excluded.int, con = excluded.con, per = excluded.per, rarity = excluded.rarity, drop_only = excluded.drop_only;

insert into public.game_gear_catalog (id, name, slot, hero_class, two_handed, price, str, int, con, per, rarity, drop_only) values
  ('head_special_winter2022Rogue', 'Final Trovejante', 'head', 'rogue', false, 224, 5, 1, 2, 8, 'rare', false),
  ('head_special_winter2022Warrior', 'Touca Felpuda', 'head', 'warrior', false, 154, 5, 1, 3, 2, 'uncommon', false),
  ('head_special_winter2022Mage', 'Capacete de Romã', 'head', 'wizard', false, 112, 1, 4, 1, 2, 'uncommon', false),
  ('head_special_winter2022Healer', 'Coroa Cristalina de Gelo', 'head', 'healer', false, 112, 1, 2, 4, 1, 'uncommon', false),
  ('head_special_nye2021', 'Chapéu de Festa Absurdo', 'head', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('head_special_spring2022Rogue', 'Máscara de Gralha', 'head', 'rogue', false, 224, 5, 1, 2, 8, 'rare', false),
  ('head_special_spring2022Warrior', 'Capuz Capa de Chuva', 'head', 'warrior', false, 154, 5, 1, 3, 2, 'uncommon', false),
  ('head_special_spring2022Mage', 'Capacete Forsítia', 'head', 'wizard', false, 112, 1, 4, 1, 2, 'uncommon', false),
  ('head_special_spring2022Healer', 'Capacete Peridoto', 'head', 'healer', false, 112, 1, 2, 4, 1, 'uncommon', false),
  ('head_special_summer2022Rogue', 'Elmo de Caranguejo', 'head', 'rogue', false, 224, 5, 1, 2, 8, 'rare', false),
  ('head_special_summer2022Warrior', 'Elmo de Tromba D''água', 'head', 'warrior', false, 154, 5, 1, 3, 2, 'uncommon', false),
  ('head_special_summer2022Mage', 'Elmo de Arraia', 'head', 'wizard', false, 112, 1, 4, 1, 2, 'uncommon', false),
  ('head_special_summer2022Healer', 'Barbatanas de Orelha de Peixe-anjo', 'head', 'healer', false, 112, 1, 2, 4, 1, 'uncommon', false),
  ('head_special_fall2022Rogue', 'Máscara Kappa', 'head', 'rogue', false, 224, 5, 1, 2, 8, 'rare', false),
  ('head_special_fall2022Warrior', 'Máscara Orc', 'head', 'warrior', false, 154, 5, 1, 3, 2, 'uncommon', false),
  ('head_special_fall2022Mage', 'Máscara Harpia', 'head', 'wizard', false, 126, 0, 5, 1, 3, 'uncommon', false),
  ('head_special_fall2022Healer', 'Máscara Observador', 'head', 'healer', false, 112, 1, 2, 4, 1, 'uncommon', false),
  ('head_special_winter2023Rogue', 'Arco de Presente', 'head', 'rogue', false, 224, 5, 1, 2, 8, 'rare', false),
  ('head_special_winter2023Warrior', 'Capacete de Morsa', 'head', 'warrior', false, 154, 5, 1, 3, 2, 'uncommon', false),
  ('head_special_winter2023Mage', 'Tiara Iluminada por Fadas', 'head', 'wizard', false, 126, 0, 5, 1, 3, 'uncommon', false),
  ('head_special_winter2023Healer', 'Capacete Cardeal', 'head', 'healer', false, 112, 1, 2, 4, 1, 'uncommon', false),
  ('head_special_nye2022', 'Chapéu de Festa Fabuloso', 'head', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('head_special_spring2023Rogue', 'Capuz de Lagarta', 'head', 'rogue', false, 224, 5, 1, 2, 8, 'rare', false),
  ('head_special_spring2023Warrior', 'Capacete de Beija-flor', 'head', 'warrior', false, 154, 5, 1, 3, 2, 'uncommon', false),
  ('head_special_spring2023Mage', 'Viseira Pedra da Lua', 'head', 'wizard', false, 126, 0, 5, 1, 3, 'uncommon', false),
  ('head_special_spring2023Healer', 'Flor de Lírio', 'head', 'healer', false, 112, 1, 2, 4, 1, 'uncommon', false),
  ('head_special_summer2023Rogue', 'Chapéu Lebiste', 'head', 'rogue', false, 224, 5, 1, 2, 8, 'rare', false),
  ('head_special_summer2023Warrior', 'Barbatana peixe-dourado', 'head', 'warrior', false, 154, 5, 1, 3, 2, 'uncommon', false),
  ('head_special_summer2023Mage', 'Chifres de Coral', 'head', 'wizard', false, 126, 0, 5, 1, 3, 'uncommon', false),
  ('head_special_summer2023Healer', 'Coroa de Algas', 'head', 'healer', false, 112, 1, 2, 4, 1, 'uncommon', false),
  ('head_special_fall2023Healer', 'Máscara de Criatura do Pântano', 'head', 'healer', false, 112, 1, 2, 4, 1, 'uncommon', false),
  ('head_special_fall2023Mage', 'Máscara de Feiticeiro Escarlate', 'head', 'wizard', false, 126, 0, 5, 1, 3, 'uncommon', false),
  ('head_special_fall2023Rogue', 'Visagem Encantada', 'head', 'rogue', false, 224, 5, 1, 2, 8, 'rare', false),
  ('head_special_fall2023Warrior', 'Tela Assombrada', 'head', 'warrior', false, 154, 5, 1, 3, 2, 'uncommon', false),
  ('head_special_winter2024Healer', 'Capacete Congelado', 'head', 'healer', false, 112, 1, 2, 4, 1, 'uncommon', false),
  ('head_special_winter2024Rogue', 'Capuz de Coruja das Neves', 'head', 'rogue', false, 224, 5, 1, 2, 8, 'rare', false),
  ('head_special_winter2024Warrior', 'Capacete de Casca de Hortelã', 'head', 'warrior', false, 154, 5, 1, 3, 2, 'uncommon', false),
  ('head_special_winter2024Mage', 'Capuz Mágico de Narval', 'head', 'wizard', false, 126, 0, 5, 1, 3, 'uncommon', false),
  ('head_special_nye2023', 'Chapéu de Festa Ridículo', 'head', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('head_special_spring2024Warrior', 'Touca de Fluorita', 'head', 'warrior', false, 154, 5, 1, 3, 2, 'uncommon', false),
  ('head_special_spring2024Mage', 'Chapéu de Hibisco', 'head', 'wizard', false, 126, 0, 5, 1, 3, 'uncommon', false),
  ('head_special_spring2024Healer', 'Elmo de Pássaro Azul', 'head', 'healer', false, 112, 1, 2, 4, 1, 'uncommon', false),
  ('head_special_spring2024Rogue', 'Capuz de Neve Derretida', 'head', 'rogue', false, 224, 5, 1, 2, 8, 'rare', false),
  ('head_special_summer2024Warrior', 'Capacete de Tubarão Baleia', 'head', 'warrior', false, 154, 5, 1, 3, 2, 'uncommon', false),
  ('head_special_summer2024Mage', 'Chapéu de Anêmona do Mar', 'head', 'wizard', false, 126, 0, 5, 1, 3, 'uncommon', false),
  ('head_special_summer2024Healer', 'Concha de Caracol Marinho', 'head', 'healer', false, 112, 1, 2, 4, 1, 'uncommon', false),
  ('head_special_summer2024Rogue', 'Capacete Nudibrânquio', 'head', 'rogue', false, 224, 5, 1, 2, 8, 'rare', false),
  ('head_special_fall2024Warrior', 'Máscara de Diabinho Flamejante', 'head', 'warrior', false, 154, 5, 1, 3, 2, 'uncommon', false),
  ('head_special_fall2024Mage', 'Máscara do Feiticeiro do Submundo', 'head', 'wizard', false, 126, 0, 5, 1, 3, 'uncommon', false),
  ('head_special_fall2024Healer', 'Máscara de Invasor do Espaço', 'head', 'healer', false, 112, 1, 2, 4, 1, 'uncommon', false),
  ('head_special_fall2024Rogue', 'Máscara de Gato Preto', 'head', 'rogue', false, 224, 5, 1, 2, 8, 'rare', false),
  ('head_special_winter2025Warrior', 'Capacete de Guerreiro Alce', 'head', 'warrior', false, 154, 5, 1, 3, 2, 'uncommon', false),
  ('head_special_winter2025Mage', 'Touca de Aurora', 'head', 'wizard', false, 126, 0, 5, 1, 3, 'uncommon', false),
  ('head_special_winter2025Healer', 'Emaranhado de pisca-pisca', 'head', 'healer', false, 112, 1, 2, 4, 1, 'uncommon', false),
  ('head_special_winter2025Rogue', 'Máscara de Neve', 'head', 'rogue', false, 238, 5, 1, 3, 8, 'rare', false),
  ('head_special_spring2025Warrior', 'Capacete do Brilho Solar', 'head', 'warrior', false, 154, 5, 1, 3, 2, 'uncommon', false),
  ('head_special_spring2025Rogue', 'Chapéu Ponta de Cristal', 'head', 'rogue', false, 238, 5, 1, 3, 8, 'rare', false),
  ('head_special_spring2025Healer', 'Cocar de Jasmim-manga', 'head', 'healer', false, 112, 1, 2, 4, 1, 'uncommon', false),
  ('head_special_spring2025Mage', 'Máscara Mantis', 'head', 'wizard', false, 126, 0, 5, 1, 3, 'uncommon', false),
  ('head_special_summer2025Warrior', 'Elmo de Conchas', 'head', 'warrior', false, 168, 6, 1, 3, 2, 'uncommon', false),
  ('head_special_summer2025Rogue', 'Máscara de Lula', 'head', 'rogue', false, 238, 5, 1, 3, 8, 'rare', false),
  ('head_special_summer2025Healer', 'Capacete Anjo do Mar', 'head', 'healer', false, 112, 1, 2, 4, 1, 'uncommon', false),
  ('head_special_summer2025Mage', 'Adereço de Bodião-Fada', 'head', 'wizard', false, 126, 0, 5, 1, 3, 'uncommon', false),
  ('head_special_fall2025Warrior', 'Máscara de Pé Grande', 'head', 'warrior', false, 168, 6, 1, 3, 2, 'uncommon', false),
  ('head_special_fall2025Mage', 'Máscara de Fantasma Mascarado', 'head', 'wizard', false, 126, 0, 5, 1, 3, 'uncommon', false),
  ('head_special_fall2025Healer', 'Máscara de Kobold', 'head', 'healer', false, 126, 1, 3, 5, 0, 'uncommon', false),
  ('head_special_fall2025Rogue', 'Máscara de Esqueleto', 'head', 'rogue', false, 238, 5, 1, 3, 8, 'rare', false),
  ('head_special_winter2026Warrior', 'Capacete do Ceifador de Gelo', 'head', 'warrior', false, 168, 6, 1, 3, 2, 'uncommon', false),
  ('head_special_winter2026Mage', 'Chapéu de Vela do Meio Inverno', 'head', 'wizard', false, 126, 0, 5, 1, 3, 'uncommon', false),
  ('head_special_winter2026Healer', 'Máscara de urso polar', 'head', 'healer', false, 126, 1, 3, 5, 0, 'uncommon', false),
  ('head_special_winter2026Rogue', 'Máscara e Óculos de Esqui', 'head', 'rogue', false, 238, 5, 1, 3, 8, 'rare', false),
  ('head_special_spring2026Warrior', 'Capacete do Sapo Guerreiro', 'head', 'warrior', false, 168, 6, 1, 3, 2, 'uncommon', false),
  ('head_special_spring2026Rogue', 'Capacete Galho da Primavera', 'head', 'rogue', false, 238, 5, 1, 3, 8, 'rare', false),
  ('head_special_spring2026Healer', 'Capacete Campainha-de-Inverno', 'head', 'healer', false, 126, 1, 3, 5, 0, 'uncommon', false),
  ('head_special_spring2026Mage', 'Coroa de Flor-de-Maio', 'head', 'wizard', false, 140, 1, 5, 1, 3, 'uncommon', false),
  ('head_special_summer2026Warrior', 'Elmo do Jacaré', 'head', 'warrior', false, 168, 6, 1, 3, 2, 'uncommon', false),
  ('head_special_summer2026Rogue', 'Elmo do Tsunami', 'head', 'rogue', false, 238, 5, 1, 3, 8, 'rare', false),
  ('head_special_summer2026Healer', 'Elmo do Papagaio-do-mar', 'head', 'healer', false, 126, 1, 3, 5, 0, 'uncommon', false),
  ('head_special_summer2026Mage', 'Tiger Shark Helm', 'head', 'wizard', false, 140, 1, 5, 1, 3, 'uncommon', false),
  ('head_special_fall2026Warrior', 'Ghost Pumpkin Head', 'head', 'warrior', false, 168, 6, 1, 3, 2, 'uncommon', false),
  ('head_special_fall2026Rogue', 'Skeletal Raven Skull', 'head', 'rogue', false, 238, 5, 1, 3, 8, 'rare', false),
  ('head_special_fall2026Healer', 'Mystic Candle Flame', 'head', 'healer', false, 126, 1, 3, 5, 0, 'uncommon', false),
  ('head_special_fall2026Mage', 'Poison Mushroom Cap', 'head', 'wizard', false, 140, 1, 5, 1, 3, 'uncommon', false),
  ('head_special_winter2027Warrior', 'Winter Solstice Helm', 'head', 'warrior', false, 168, 6, 1, 3, 2, 'uncommon', false),
  ('head_special_winter2027Rogue', 'Jingle Bell Mask', 'head', 'rogue', false, 238, 5, 1, 3, 8, 'rare', false),
  ('head_special_winter2027Healer', 'Holly Berry Headdress', 'head', 'healer', false, 126, 1, 3, 5, 0, 'uncommon', false),
  ('head_special_winter2027Mage', 'Minty Stripe Hat', 'head', 'wizard', false, 140, 1, 5, 1, 3, 'uncommon', false),
  ('head_mystery_201402', 'Elmo Alado', 'head', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('head_mystery_201405', 'Chamas da Mente', 'head', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('head_mystery_201406', 'Coroa de Tentáculos', 'head', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('head_mystery_201407', 'Elmo de Exploração Submarina', 'head', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('head_mystery_201408', 'Coroa Solar', 'head', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('head_mystery_201411', 'Elmo Esportivo de Aço', 'head', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('head_mystery_201412', 'Chapéu de Pinguim', 'head', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('head_mystery_201501', 'Elmo Estrelado', 'head', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('head_mystery_201505', 'Elmo de Cavaleiros Verdes', 'head', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('head_mystery_201508', 'Chapéu de Guepardo', 'head', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('head_mystery_201509', 'Máscara de Lobisomem', 'head', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('head_mystery_201511', 'Coroa de Tora', 'head', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('head_mystery_201512', 'Chama de Inverno', 'head', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('head_mystery_201601', 'Elmo da Verdadeira Determinação', 'head', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('head_mystery_201602', 'Capuz de Destruidores de Corações', 'head', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('head_mystery_201603', 'Chapéu da Sorte', 'head', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('head_mystery_201604', 'Coroa d'' Flores', 'head', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('head_mystery_201605', 'Chapéu de Bardos Marciais', 'head', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('head_mystery_201606', 'Chapéu de Sereia', 'head', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('head_mystery_201607', 'Elmo do Ladino das Profundezas', 'head', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('head_mystery_201608', 'Elmo do Relâmpago', 'head', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('head_mystery_201609', 'Chapéu Bovino', 'head', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('head_mystery_201610', 'Chama Espectral', 'head', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('head_mystery_201611', 'Chapéu Chique de Banquete', 'head', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('head_mystery_201612', 'Elmo Quebra-Nozes', 'head', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('head_mystery_201702', 'Capuz Ladrões de Corações', 'head', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('head_mystery_201703', 'Elmo Brilhante', 'head', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('head_mystery_201705', 'Elmo Emplumado do Guerreiro', 'head', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('head_mystery_201707', 'Elmo do Medusomante', 'head', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('head_mystery_201710', 'Elmo de Diabrete Imperioso', 'head', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('head_mystery_201712', 'Coroa do Velamante', 'head', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('head_mystery_201802', 'Elmo Bug do Amor', 'head', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('head_mystery_201803', 'Ousada Tiara de Libélula', 'head', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('head_mystery_201805', 'Elmo do Pavão Fenomenal', 'head', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('head_mystery_201806', 'Elmo do Peixe-Pescador Atraente', 'head', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('head_mystery_201807', 'Elmo da Serpente Marinha', 'head', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('head_mystery_201808', 'Capuz Dragão de Lava', 'head', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('head_mystery_201809', 'Coroa de Folhas Outonais', 'head', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('head_mystery_201810', 'Elmo da Floresta Negra', 'head', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('head_mystery_201811', 'Chapéu do Feiticeiro Esplêndido', 'head', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('head_mystery_201901', 'Elmo Polaris', 'head', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('head_mystery_201903', 'Elmo Ensolarado', 'head', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('head_mystery_201904', 'Anel de Opala Luxuriante', 'head', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('head_mystery_201907', 'Chapéu para trás', 'head', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('head_mystery_201909', 'Chapéu de Bolota Afável', 'head', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('head_mystery_201910', 'Chama Críptica', 'head', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('head_mystery_201911', 'Chapéu de Cristal Encantado', 'head', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('head_mystery_201912', 'Coroa do(a) Duende Polar', 'head', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('head_mystery_202001', 'Orelhas da Raposa Fabulosa', 'head', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('head_mystery_202003', 'Elmo farpado', 'head', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('head_mystery_202006', 'Argola de Sugilite', 'head', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('head_mystery_202007', 'Esplêndido Capacete Orca', 'head', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('head_mystery_202008', 'Cocar do Oráculo Coruja', 'head', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('head_mystery_202010', 'Orelhas de Morcego', 'head', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('head_mystery_202011', 'Chapéu de Mago Folheado', 'head', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('head_mystery_202012', 'Máscara da Fênix de Gelo', 'head', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('head_mystery_202101', 'Elmo Elegante de Leopardo das Neves', 'head', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('head_mystery_202103', 'Diadema para Observar as Flores', 'head', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('head_mystery_202106', 'Coroa do Pôr do Sol', 'head', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('head_mystery_202107', 'Chapéu de Sol Sublime', 'head', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('head_mystery_202108', 'Cabelo Ardente Shounen', 'head', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('head_mystery_202110', 'Elmo Gárgula Mossy', 'head', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('head_mystery_202111', 'Chapéu Cronovisão', 'head', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false)
on conflict (id) do update set name = excluded.name, slot = excluded.slot, hero_class = excluded.hero_class, two_handed = excluded.two_handed, price = excluded.price, str = excluded.str, int = excluded.int, con = excluded.con, per = excluded.per, rarity = excluded.rarity, drop_only = excluded.drop_only;

insert into public.game_gear_catalog (id, name, slot, hero_class, two_handed, price, str, int, con, per, rarity, drop_only) values
  ('head_mystery_202112', 'Coroa Ondina Antártica', 'head', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('head_mystery_202202', 'Cachinhos Turquesa', 'head', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('head_mystery_202206', 'Coroa da Sílfide do Mar', 'head', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('head_mystery_202207', 'Capacete Água Viva', 'head', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('head_mystery_202208', 'Rabo de Cavalo Jeitoso', 'head', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('head_mystery_202210', 'Capacete Serpente Sinistra', 'head', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('head_mystery_202211', 'Chapéu Eletromante', 'head', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('head_mystery_202301', 'Orelhas Vulpinas Valentes', 'head', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('head_mystery_202303', 'Cabelo do Tipo Juba', 'head', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('head_mystery_202304', 'Tampa Bule Tiptop', 'head', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('head_mystery_202308', 'Cabelo Roxo Protagonista', 'head', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('head_mystery_202310', 'Capuz do Espectro', 'head', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('head_mystery_202311', 'Chapéu do Encantador', 'head', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('head_mystery_202312', 'Cabelos Azuis Invernais', 'head', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('head_mystery_202402', 'Cabelo Rosa Paraíso', 'head', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('head_mystery_202403', 'Boné Água-marinha da Sorte', 'head', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('head_mystery_202404', 'Chapéu de Mago Micelial', 'head', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('head_mystery_202406', 'Chapéu do Bucaneiro Fantasma', 'head', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('head_mystery_202407', 'Capuz de Salamandra Simpática', 'head', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('head_mystery_202409', 'Chapéu de Mago Heliotrópio', 'head', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('head_mystery_202411', 'Capacete com Cerdas', 'head', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('head_mystery_202412', 'Capuz de Coelho Bengala Doce', 'head', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('head_mystery_202501', 'Chapéu do Gelidificador', 'head', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('head_mystery_202502', 'Chapéu de Amável Arlequim', 'head', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('head_mystery_202503', 'Cabelo do Lendário Super Guerreiro Jade', 'head', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('head_mystery_202504', 'Capuz de Yeti Esquivo', 'head', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('head_mystery_202507', 'Boné de Skatista Destemido', 'head', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('head_mystery_202512', 'Elmo do Campeão dos Biscoitos', 'head', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('head_mystery_202602', 'Orelhas de Raposa Sakura', 'head', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('head_mystery_202603', 'Wisteria Wizard Hat', 'head', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('head_mystery_202604', 'Audacious Astronaut Helmet', 'head', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('head_mystery_202606', 'Holiday Hat', 'head', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('head_mystery_202609', 'Harvest Harlequin Hat', 'head', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('head_mystery_202610', 'Optical Illusionist Mask', 'head', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('head_mystery_202611', 'Frost Dragon Cowl', 'head', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('head_mystery_301404', 'Cartola Chique', 'head', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('head_mystery_301405', 'Cartola Básica', 'head', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('head_mystery_301703', 'Chapéu Chique de Penas', 'head', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('head_mystery_301704', 'Chapéu Pluma de Faisão', 'head', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('head_armoire_lunarCrown', 'Coroa Lunar Calmante', 'head', 'cosmetic', false, 100, 0, 0, 7, 7, 'rare', false),
  ('head_armoire_redHairbow', 'Laço de Cabelo Vermelho', 'head', 'cosmetic', false, 100, 5, 5, 5, 0, 'rare', false),
  ('head_armoire_violetFloppyHat', 'Chapéu Macio Violeta', 'head', 'cosmetic', false, 100, 0, 5, 5, 5, 'rare', false),
  ('head_armoire_gladiatorHelm', 'Elmo de Gladiadores', 'head', 'cosmetic', false, 100, 0, 7, 0, 7, 'rare', false),
  ('head_armoire_rancherHat', 'Chapéu de Rancheiros', 'head', 'cosmetic', false, 100, 5, 5, 0, 5, 'rare', false),
  ('head_armoire_royalCrown', 'Coroa Real', 'head', 'cosmetic', false, 100, 10, 0, 0, 0, 'uncommon', false),
  ('head_armoire_blueHairbow', 'Laço de Cabelo Azul', 'head', 'cosmetic', false, 100, 0, 5, 5, 5, 'rare', false),
  ('head_armoire_goldenLaurels', 'Louros Dourados', 'head', 'cosmetic', false, 100, 0, 0, 8, 8, 'rare', false),
  ('head_armoire_hornedIronHelm', 'Elmo de Ferro Encurvado', 'head', 'cosmetic', false, 100, 7, 0, 9, 0, 'rare', false),
  ('head_armoire_yellowHairbow', 'Laço Amarelo de Cabelo', 'head', 'cosmetic', false, 100, 5, 5, 0, 5, 'rare', false),
  ('head_armoire_redFloppyHat', 'Chapéu Macio Vermelho', 'head', 'cosmetic', false, 100, 0, 6, 6, 6, 'rare', false),
  ('head_armoire_plagueDoctorHat', 'Chapéu de Médico da Peste', 'head', 'cosmetic', false, 100, 6, 5, 5, 0, 'rare', false),
  ('head_armoire_blackCat', 'Chapéu de Gato Preto', 'head', 'cosmetic', false, 100, 0, 9, 0, 9, 'rare', false),
  ('head_armoire_orangeCat', 'Chapéu de Gato Laranja', 'head', 'cosmetic', false, 100, 9, 0, 9, 0, 'rare', false),
  ('head_armoire_blueFloppyHat', 'Chapéu Macio Azul', 'head', 'cosmetic', false, 100, 0, 8, 7, 7, 'epic', true),
  ('head_armoire_shepherdHeaddress', 'Touca de Pastor', 'head', 'cosmetic', false, 100, 0, 9, 0, 0, 'uncommon', false),
  ('head_armoire_crystalCrescentHat', 'Chapéu de Cristal Crescente', 'head', 'cosmetic', false, 100, 0, 7, 0, 7, 'rare', false),
  ('head_armoire_dragonTamerHelm', 'Elmo de Domadores de Dragões', 'head', 'cosmetic', false, 100, 0, 15, 0, 0, 'rare', false),
  ('head_armoire_barristerWig', 'Peruca de Advogado', 'head', 'cosmetic', false, 100, 10, 0, 0, 0, 'uncommon', false),
  ('head_armoire_jesterCap', 'Touca de Bobo da Corte', 'head', 'cosmetic', false, 100, 0, 0, 0, 15, 'rare', false),
  ('head_armoire_minerHelmet', 'Elmo de Mineradores', 'head', 'cosmetic', false, 100, 0, 5, 0, 0, 'common', false),
  ('head_armoire_basicArcherCap', 'Boina Básica de Arqueiros', 'head', 'cosmetic', false, 100, 0, 0, 0, 6, 'common', false),
  ('head_armoire_graduateCap', 'Capelo de Formatura', 'head', 'cosmetic', false, 100, 0, 9, 0, 0, 'uncommon', false),
  ('head_armoire_greenFloppyHat', 'Chapéu Macio Verde', 'head', 'cosmetic', false, 100, 0, 8, 7, 7, 'epic', true),
  ('head_armoire_cannoneerBandanna', 'Bandana de Artilheiros', 'head', 'cosmetic', false, 100, 0, 13, 0, 12, 'legendary', true),
  ('head_armoire_falconerCap', 'Boina de Treinadores de Falcões', 'head', 'cosmetic', false, 100, 0, 10, 0, 0, 'uncommon', false),
  ('head_armoire_vermilionArcherHelm', 'Elmo de Arqueiro Escarlate', 'head', 'cosmetic', false, 100, 0, 0, 0, 12, 'uncommon', false),
  ('head_armoire_ogreMask', 'Máscara de Ogro', 'head', 'cosmetic', false, 100, 7, 0, 7, 0, 'rare', false),
  ('head_armoire_ironBlueArcherHelm', 'Elmo de Ferro Azul do Arqueiro', 'head', 'cosmetic', false, 100, 0, 0, 9, 0, 'uncommon', false),
  ('head_armoire_woodElfHelm', 'Coroa Protetora dos Elfos da Floresta', 'head', 'cosmetic', false, 100, 0, 0, 12, 0, 'uncommon', false),
  ('head_armoire_ramHeaddress', 'Cabeça de Carneiro', 'head', 'cosmetic', false, 100, 0, 0, 9, 7, 'rare', false),
  ('head_armoire_crownOfHearts', 'Coroa de Copas', 'head', 'cosmetic', false, 100, 13, 0, 0, 0, 'rare', false),
  ('head_armoire_mushroomDruidCap', 'Chapéu Druida de Cogumelo', 'head', 'cosmetic', false, 100, 7, 6, 0, 0, 'rare', false),
  ('head_armoire_merchantChaperon', 'Capuz de Mercador', 'head', 'cosmetic', false, 100, 0, 7, 0, 7, 'rare', false),
  ('head_armoire_vikingHelm', 'Elmo Viking', 'head', 'cosmetic', false, 100, 6, 0, 0, 8, 'rare', false),
  ('head_armoire_swanFeatherCrown', 'Coroa de Pena de Ganso', 'head', 'cosmetic', false, 100, 0, 8, 0, 0, 'uncommon', false),
  ('head_armoire_antiProcrastinationHelm', 'Elmo Anti-Procrastinação', 'head', 'cosmetic', false, 100, 0, 0, 0, 15, 'rare', false),
  ('head_armoire_candlestickMakerHat', 'Chapéu do Criador de Castiçais', 'head', 'cosmetic', false, 100, 0, 6, 0, 6, 'uncommon', false),
  ('head_armoire_lamplightersTopHat', 'Cartola do Acendedor de Lampiões', 'head', 'cosmetic', false, 100, 0, 0, 14, 0, 'rare', false),
  ('head_armoire_coachDriversHat', 'Chapéu do Carroceiro', 'head', 'cosmetic', false, 100, 0, 12, 0, 0, 'uncommon', false),
  ('head_armoire_crownOfDiamonds', 'Coroa de Diamantes', 'head', 'cosmetic', false, 100, 0, 13, 0, 0, 'rare', false),
  ('head_armoire_flutteryWig', 'Peruca Borboletante', 'head', 'cosmetic', false, 100, 5, 5, 0, 5, 'rare', false),
  ('head_armoire_bigWig', 'Grande Peruca', 'head', 'cosmetic', false, 100, 10, 0, 0, 0, 'uncommon', false),
  ('head_armoire_paperBag', 'Sacola de Papel', 'head', 'cosmetic', false, 100, 0, 0, 10, 0, 'uncommon', false),
  ('head_armoire_birdsNest', 'Ninho de Pássaro', 'head', 'cosmetic', false, 100, 0, 10, 0, 0, 'uncommon', false),
  ('head_armoire_glassblowersHat', 'Chapéu do Vidreiro', 'head', 'cosmetic', false, 100, 0, 0, 0, 8, 'uncommon', false),
  ('head_armoire_piraticalPrincessHeaddress', 'Chapéu da Princesa Pirática', 'head', 'cosmetic', false, 100, 0, 8, 0, 8, 'rare', false),
  ('head_armoire_jeweledArcherHelm', 'Elmo do Arqueiro Ornamentado', 'head', 'cosmetic', false, 100, 0, 15, 0, 0, 'rare', false),
  ('head_armoire_veilOfSpades', 'Manto de Espadas', 'head', 'cosmetic', false, 100, 0, 0, 0, 13, 'rare', false),
  ('head_armoire_toqueBlanche', 'Toque Branco', 'head', 'cosmetic', false, 100, 0, 0, 0, 10, 'uncommon', false),
  ('head_armoire_vernalHennin', 'Hennin Vernal', 'head', 'cosmetic', false, 100, 0, 0, 0, 12, 'uncommon', false),
  ('head_armoire_tricornHat', 'Chapéu de Três pontas', 'head', 'cosmetic', false, 100, 0, 0, 0, 10, 'uncommon', false),
  ('head_armoire_nephriteHelm', 'Elmo de Nefrita', 'head', 'cosmetic', false, 100, 0, 6, 0, 7, 'rare', false),
  ('head_armoire_boaterHat', 'Chapéu do Barqueiro', 'head', 'cosmetic', false, 100, 6, 0, 6, 6, 'rare', false),
  ('head_armoire_astronomersHat', 'Chapéu do Astrônomo', 'head', 'cosmetic', false, 100, 0, 0, 10, 0, 'uncommon', false),
  ('head_armoire_deerstalkerCap', 'Chapéu de Detetive', 'head', 'cosmetic', false, 100, 0, 14, 0, 0, 'rare', false),
  ('head_armoire_shadowMastersHood', 'Capuz do(a) Mestre(a) das Sombras', 'head', 'cosmetic', false, 100, 0, 0, 5, 5, 'uncommon', false),
  ('head_armoire_alchemistsHat', 'Chapéu de Alquimista', 'head', 'cosmetic', false, 100, 0, 0, 0, 7, 'uncommon', false),
  ('head_armoire_earflapHat', 'Toca com aba', 'head', 'cosmetic', false, 100, 7, 7, 0, 0, 'rare', false),
  ('head_armoire_frostedHelm', 'Elmo polvilhado', 'head', 'cosmetic', false, 100, 0, 13, 0, 0, 'rare', false),
  ('head_armoire_matchMakersBeret', 'Boina do(a) fabricante de fósforos', 'head', 'cosmetic', false, 100, 0, 0, 15, 0, 'rare', false),
  ('head_armoire_baseballCap', 'Chapéu de beisebol', 'head', 'cosmetic', false, 100, 8, 0, 8, 0, 'rare', false),
  ('head_armoire_fiddlersCap', 'Chapéu do(a) violonista', 'head', 'cosmetic', false, 100, 0, 0, 0, 6, 'common', false),
  ('head_armoire_heroicHerbalistCrispinette', 'Adorno do Herbalista Heróico', 'head', 'cosmetic', false, 100, 0, 9, 0, 0, 'uncommon', false),
  ('head_armoire_guardiansBonnet', 'Boina do Guardião', 'head', 'cosmetic', false, 100, 0, 0, 8, 0, 'uncommon', false),
  ('head_armoire_hornsOfAutumn', 'Chifres de Outono', 'head', 'cosmetic', false, 100, 12, 0, 0, 0, 'uncommon', false),
  ('head_armoire_capOfClubs', 'Chapéu de Paus', 'head', 'cosmetic', false, 100, 0, 10, 0, 0, 'uncommon', false),
  ('head_armoire_nightcap', 'Touca de dormir', 'head', 'cosmetic', false, 100, 0, 0, 0, 12, 'uncommon', false),
  ('head_armoire_blueMoonHelm', 'Elmo Lua Azul', 'head', 'cosmetic', false, 100, 0, 8, 0, 0, 'uncommon', false),
  ('head_armoire_pinkFloppyHat', 'Chapéu Macio Cor-de-Rosa', 'head', 'cosmetic', false, 100, 0, 12, 0, 0, 'uncommon', false),
  ('head_armoire_jadeHelm', 'Elmo de Jade', 'head', 'cosmetic', false, 100, 0, 0, 8, 0, 'uncommon', false),
  ('head_armoire_clownsWig', 'Peruca de Palhaço', 'head', 'cosmetic', false, 100, 0, 0, 5, 0, 'common', false),
  ('head_armoire_medievalLaundryCap', 'Touca de Lavar Roupas', 'head', 'cosmetic', false, 100, 0, 6, 0, 0, 'common', false),
  ('head_armoire_medievalLaundryHat', 'Chapéu de Lavar Roupas', 'head', 'cosmetic', false, 100, 0, 6, 0, 0, 'common', false),
  ('head_armoire_rubberDucky', 'Patinho de Borracha', 'head', 'cosmetic', false, 100, 0, 10, 0, 0, 'uncommon', false),
  ('head_armoire_glengarry', 'Boina Escocesa', 'head', 'cosmetic', false, 100, 0, 6, 0, 0, 'common', false),
  ('head_armoire_heraldsCap', 'Chapéu de Arauto', 'head', 'cosmetic', false, 100, 0, 6, 0, 0, 'common', false),
  ('head_armoire_blackFloppyHat', 'Chapéu de Disquete Preto', 'head', 'cosmetic', false, 100, 8, 0, 7, 7, 'epic', true),
  ('head_armoire_regalCrown', 'Coroa Régio', 'head', 'cosmetic', false, 100, 0, 7, 0, 0, 'uncommon', false),
  ('head_armoire_shootingStarCrown', 'Coroa Estrela', 'head', 'cosmetic', false, 100, 0, 0, 0, 10, 'uncommon', false),
  ('head_armoire_gardenersSunHat', 'Chapéu Sol do Jardineiro', 'head', 'cosmetic', false, 100, 0, 0, 0, 7, 'uncommon', false),
  ('head_armoire_strawRainHat', 'Chapéu Chuva de Palha', 'head', 'cosmetic', false, 100, 0, 0, 0, 9, 'uncommon', false),
  ('head_armoire_fancyPirateHat', 'Chapéu Pirata Chique', 'head', 'cosmetic', false, 100, 0, 0, 0, 8, 'uncommon', false),
  ('head_armoire_teaHat', 'Chapéu de Chá', 'head', 'cosmetic', false, 100, 0, 0, 0, 10, 'uncommon', false),
  ('head_armoire_beaniePropellerHat', 'Gorro com Hélice', 'head', 'cosmetic', false, 100, 3, 3, 3, 3, 'uncommon', false),
  ('head_armoire_paintersBeret', 'Boina de Pintor', 'head', 'cosmetic', false, 100, 0, 0, 0, 9, 'uncommon', false),
  ('head_armoire_admiralsBicorne', 'Chapéu Bicorne de Almirante', 'head', 'cosmetic', false, 100, 0, 7, 0, 7, 'rare', false),
  ('head_armoire_blackSpookySorceryHat', 'Chapéu Preto de Feitiçaria Assustadora', 'head', 'cosmetic', false, 100, 0, 5, 3, 0, 'uncommon', false),
  ('head_armoire_purpleSpookySorceryHat', 'Chapéu Roxo de Feitiçaria Assustadora', 'head', 'cosmetic', false, 100, 0, 0, 3, 5, 'uncommon', false),
  ('head_armoire_greenTrapperHat', 'Chapéu de Caçador Verde', 'head', 'cosmetic', false, 100, 0, 0, 6, 6, 'uncommon', false),
  ('head_armoire_whiteFloppyHat', 'Chapéu Branco de Abas Largas', 'head', 'cosmetic', false, 100, 5, 5, 5, 0, 'rare', false),
  ('head_armoire_hattersTopHat', 'Cartola do Chapeleiro', 'head', 'cosmetic', false, 100, 0, 0, 0, 10, 'uncommon', false),
  ('head_armoire_pottersBandana', 'Bandana', 'head', 'cosmetic', false, 100, 0, 8, 0, 0, 'uncommon', false),
  ('head_armoire_corsairsBandana', 'Bandana de Corsário', 'head', 'cosmetic', false, 100, 0, 7, 0, 0, 'uncommon', false),
  ('head_armoire_dragonKnightsHelm', 'Elmo do Cavaleiro-Dragão', 'head', 'cosmetic', false, 100, 0, 8, 0, 0, 'uncommon', false),
  ('head_armoire_funnyFoolCap', 'Chapéu Engraçado de Bobo', 'head', 'cosmetic', false, 100, 0, 0, 15, 0, 'rare', false),
  ('head_armoire_stormKnightHelm', 'Elmo do Cavaleiro da Tempestade', 'head', 'cosmetic', false, 100, 0, 0, 11, 0, 'uncommon', false),
  ('head_armoire_festiveHelperHat', 'Chapéu do ajudante festivo', 'head', 'cosmetic', false, 100, 0, 12, 0, 0, 'uncommon', false),
  ('head_armoire_snowyTrapperHat', 'Chapéu de caçador nevado', 'head', 'cosmetic', false, 100, 0, 0, 6, 6, 'uncommon', false),
  ('head_armoire_fancyFloralHat', 'Chapéu Floral Elegante', 'head', 'cosmetic', false, 100, 0, 14, 0, 0, 'rare', false),
  ('head_armoire_sillyOrangeTophat', 'Chapéu de cartola laranja ridículo', 'head', 'cosmetic', false, 100, 6, 0, 6, 0, 'uncommon', false),
  ('head_armoire_sillierBlueTophat', 'Chapéu de copa azul mais ridículo', 'head', 'cosmetic', false, 100, 6, 0, 6, 0, 'uncommon', false),
  ('head_armoire_gildedKnightsHelm', 'Elmo do Cavaleiro Dourado', 'head', 'cosmetic', false, 100, 0, 0, 11, 0, 'uncommon', false),
  ('head_armoire_beekeepersHat', 'Capacete e véu de apicultura', 'head', 'cosmetic', false, 100, 0, 0, 0, 12, 'uncommon', false),
  ('head_armoire_flyFishingHat', 'Chapéu de pesca com mosca', 'head', 'cosmetic', false, 100, 7, 0, 0, 7, 'rare', false),
  ('head_armoire_redNewsieHat', 'Boné vermelho de jornaleiro', 'head', 'cosmetic', false, 100, 0, 8, 0, 8, 'rare', false),
  ('head_armoire_floppyOrangeHat', 'Chapéu laranja flexível', 'head', 'cosmetic', false, 100, 4, 4, 4, 4, 'rare', false),
  ('head_armoire_blackHairbow', 'Laço Preto', 'head', 'cosmetic', false, 100, 5, 5, 5, 0, 'rare', false),
  ('head_armoire_blacksmithsGoggles', 'Óculos de Ferreiro', 'head', 'cosmetic', false, 100, 0, 0, 0, 11, 'uncommon', false),
  ('head_armoire_loneCowpokeHat', 'Chapéu de Vaqueiro Solitário', 'head', 'cosmetic', false, 100, 0, 0, 0, 10, 'uncommon', false),
  ('head_armoire_floppyYellowHat', 'Yellow Floppy Hat', 'head', 'cosmetic', false, 100, 3, 3, 3, 3, 'uncommon', false)
on conflict (id) do update set name = excluded.name, slot = excluded.slot, hero_class = excluded.hero_class, two_handed = excluded.two_handed, price = excluded.price, str = excluded.str, int = excluded.int, con = excluded.con, per = excluded.per, rarity = excluded.rarity, drop_only = excluded.drop_only;

insert into public.game_gear_catalog (id, name, slot, hero_class, two_handed, price, str, int, con, per, rarity, drop_only) values
  ('head_armoire_verdantArmingCap', 'Verdant Page Arming Cap', 'head', 'cosmetic', false, 100, 0, 0, 5, 5, 'uncommon', false),
  ('head_armoire_kendoMen', 'Kendo Men', 'head', 'cosmetic', false, 100, 0, 0, 0, 7, 'uncommon', false),
  ('head_armoire_secretsHood', 'Secrets Hood', 'head', 'cosmetic', false, 100, 0, 5, 0, 5, 'uncommon', false),
  ('shield_healer_1', 'Broquel de Médico', 'shield', 'healer', false, 42, 0, 1, 2, 0, 'common', false),
  ('shield_healer_2', 'Escudo de Pipa', 'shield', 'healer', false, 42, 0, 1, 2, 0, 'common', false),
  ('shield_healer_3', 'Escudo de Protetores', 'shield', 'healer', false, 56, 1, 1, 2, 0, 'common', false),
  ('shield_healer_4', 'Escudo dos Salvadores', 'shield', 'healer', false, 126, 1, 3, 5, 0, 'uncommon', false),
  ('shield_healer_5', 'Escudo Real', 'shield', 'healer', false, 238, 3, 5, 8, 1, 'rare', false),
  ('shield_rogue_0', 'Adaga', 'shield', 'rogue', false, 25, 0, 0, 0, 0, 'common', false),
  ('shield_rogue_1', 'Espada Curta', 'shield', 'rogue', false, 42, 1, 0, 0, 2, 'common', false),
  ('shield_rogue_2', 'Cimitarra', 'shield', 'rogue', false, 42, 1, 0, 0, 2, 'common', false),
  ('shield_rogue_3', 'Kukri', 'shield', 'rogue', false, 56, 1, 0, 1, 2, 'common', false),
  ('shield_rogue_4', 'Nunchaku', 'shield', 'rogue', false, 56, 1, 0, 1, 2, 'common', false),
  ('shield_rogue_5', 'Ninjato', 'shield', 'rogue', false, 168, 3, 1, 2, 6, 'uncommon', false),
  ('shield_rogue_6', 'Espada Garra de Tigre', 'shield', 'rogue', false, 238, 5, 1, 3, 8, 'rare', false),
  ('shield_warrior_1', 'Escudo de Madeira', 'shield', 'warrior', false, 42, 2, 0, 1, 0, 'common', false),
  ('shield_warrior_2', 'Broquel', 'shield', 'warrior', false, 42, 2, 0, 1, 0, 'common', false),
  ('shield_warrior_3', 'Escudo Reforçado', 'shield', 'warrior', false, 42, 2, 0, 1, 0, 'common', false),
  ('shield_warrior_4', 'Escudo Vermelho', 'shield', 'warrior', false, 56, 2, 0, 1, 1, 'common', false),
  ('shield_warrior_5', 'Escudo Dourado', 'shield', 'warrior', false, 238, 8, 1, 5, 3, 'rare', false),
  ('shield_special_0', 'Crânio Atormentado', 'shield', 'cosmetic', false, 150, 0, 0, 0, 22, 'epic', true),
  ('shield_special_1', 'Escudo de Cristal', 'shield', 'cosmetic', false, 170, 6, 6, 5, 5, 'epic', true),
  ('shield_special_takeThis', 'Escudo Take This', 'shield', 'cosmetic', false, 120, 6, 6, 5, 5, 'epic', true),
  ('shield_special_goldenknight', 'Estrela da Manhã Esmagadora de Mustaine', 'shield', 'cosmetic', false, 200, 0, 0, 13, 12, 'legendary', true),
  ('shield_special_moonpearlShield', 'Escudo de Pérola da Lua', 'shield', 'cosmetic', false, 130, 0, 0, 15, 0, 'rare', false),
  ('shield_special_mammothRiderHorn', 'Chifre dos Cavaleiros de Mamute', 'shield', 'cosmetic', false, 130, 15, 0, 0, 0, 'rare', false),
  ('shield_special_roguishRainbowMessage', 'Mensagem do Pirata Malandro', 'shield', 'cosmetic', false, 130, 0, 15, 0, 0, 'rare', false),
  ('shield_special_diamondStave', 'Varinha de Diamante', 'shield', 'cosmetic', false, 96, 0, 16, 0, 0, 'rare', false),
  ('shield_special_lootBag', 'Bolsa de Espólio', 'shield', 'cosmetic', false, 96, 16, 0, 0, 0, 'rare', false),
  ('shield_special_wintryMirror', 'Espelho Invernal', 'shield', 'cosmetic', false, 96, 0, 16, 0, 0, 'rare', false),
  ('shield_special_wakizashi', 'Wakizashi', 'shield', 'cosmetic', false, 102, 0, 0, 17, 0, 'rare', false),
  ('shield_special_yeti', 'Escudo de Domador de Iéti', 'shield', 'warrior', false, 56, 2, 0, 1, 1, 'common', false),
  ('shield_special_ski', 'Bastão de Assa-ski-no', 'shield', 'rogue', false, 168, 3, 1, 2, 6, 'uncommon', false),
  ('shield_special_snowflake', 'Escudo Floco de Neve', 'shield', 'healer', false, 126, 1, 3, 5, 0, 'uncommon', false),
  ('shield_special_springRogue', 'Garras de Gancho', 'shield', 'rogue', false, 126, 3, 0, 1, 5, 'uncommon', false),
  ('shield_special_springWarrior', 'Escudo de Ovo', 'shield', 'warrior', false, 56, 2, 0, 1, 1, 'common', false),
  ('shield_special_springHealer', 'Bola Barulhenta da Proteção Final', 'shield', 'healer', false, 126, 1, 3, 5, 0, 'uncommon', false),
  ('shield_special_summerRogue', 'Cutelo de Pirata', 'shield', 'rogue', false, 126, 3, 0, 1, 5, 'uncommon', false),
  ('shield_special_summerWarrior', 'Escudo de Troncos', 'shield', 'warrior', false, 56, 2, 0, 1, 1, 'common', false),
  ('shield_special_summerHealer', 'Escudo das Superfícies', 'shield', 'healer', false, 126, 1, 3, 5, 0, 'uncommon', false),
  ('shield_special_fallRogue', 'Estaca de Prata', 'shield', 'rogue', false, 126, 3, 0, 1, 5, 'uncommon', false),
  ('shield_special_fallWarrior', 'Poção Potente Científica', 'shield', 'warrior', false, 56, 2, 0, 1, 1, 'common', false),
  ('shield_special_fallHealer', 'Escudo de Jóias', 'shield', 'healer', false, 126, 1, 3, 5, 0, 'uncommon', false),
  ('shield_special_winter2015Rogue', 'Estaca de Gelo', 'shield', 'rogue', false, 126, 3, 0, 1, 5, 'uncommon', false),
  ('shield_special_winter2015Warrior', 'Escudo de Goma', 'shield', 'warrior', false, 56, 2, 0, 1, 1, 'common', false),
  ('shield_special_winter2015Healer', 'Escudo Tranquilizador', 'shield', 'healer', false, 126, 1, 3, 5, 0, 'uncommon', false),
  ('shield_special_spring2015Rogue', 'Guinchado Explosivo', 'shield', 'rogue', false, 126, 3, 0, 1, 5, 'uncommon', false),
  ('shield_special_spring2015Warrior', 'Disco de Prato', 'shield', 'warrior', false, 70, 3, 0, 1, 1, 'common', false),
  ('shield_special_spring2015Healer', 'Travesseiro Estampado', 'shield', 'healer', false, 126, 1, 3, 5, 0, 'uncommon', false),
  ('shield_special_summer2015Rogue', 'Coral Atirador', 'shield', 'rogue', false, 126, 3, 0, 1, 5, 'uncommon', false),
  ('shield_special_summer2015Warrior', 'Escudo de Peixe Sol', 'shield', 'warrior', false, 70, 3, 0, 1, 1, 'common', false),
  ('shield_special_summer2015Healer', 'Escudo Robusto', 'shield', 'healer', false, 126, 1, 3, 5, 0, 'uncommon', false),
  ('shield_special_fall2015Rogue', 'Machado de Morcego', 'shield', 'rogue', false, 126, 3, 0, 1, 5, 'uncommon', false),
  ('shield_special_fall2015Warrior', 'Sacola de Alpiste', 'shield', 'warrior', false, 70, 3, 0, 1, 1, 'common', false),
  ('shield_special_fall2015Healer', 'Vara de Mexer', 'shield', 'healer', false, 126, 1, 3, 5, 0, 'uncommon', false),
  ('shield_special_winter2016Rogue', 'Caneca de Chocolate Quente', 'shield', 'rogue', false, 126, 3, 0, 1, 5, 'uncommon', false),
  ('shield_special_winter2016Warrior', 'Escudo de Trenó', 'shield', 'warrior', false, 70, 3, 0, 1, 1, 'common', false),
  ('shield_special_winter2016Healer', 'Presente de Fada', 'shield', 'healer', false, 126, 1, 3, 5, 0, 'uncommon', false),
  ('shield_special_spring2016Rogue', 'Bolas de Fogo', 'shield', 'rogue', false, 126, 3, 0, 1, 5, 'uncommon', false),
  ('shield_special_spring2016Warrior', 'Roda de Queijo', 'shield', 'warrior', false, 70, 3, 0, 1, 1, 'common', false),
  ('shield_special_spring2016Healer', 'Broquel Floral', 'shield', 'healer', false, 140, 2, 3, 5, 0, 'uncommon', false),
  ('shield_special_summer2016Rogue', 'Varinha Elétrica', 'shield', 'rogue', false, 126, 3, 0, 1, 5, 'uncommon', false),
  ('shield_special_summer2016Warrior', 'Dente de Tubarão', 'shield', 'warrior', false, 70, 3, 0, 1, 1, 'common', false),
  ('shield_special_summer2016Healer', 'Escudo de Estrela do Mar', 'shield', 'healer', false, 140, 2, 3, 5, 0, 'uncommon', false),
  ('shield_special_fall2016Rogue', 'Adaga Picada de Aranha', 'shield', 'rogue', false, 126, 3, 0, 1, 5, 'uncommon', false),
  ('shield_special_fall2016Warrior', 'Raízes Defensivas', 'shield', 'warrior', false, 70, 3, 0, 1, 1, 'common', false),
  ('shield_special_fall2016Healer', 'Escudo da Medusa', 'shield', 'healer', false, 140, 2, 3, 5, 0, 'uncommon', false),
  ('shield_special_winter2017Rogue', 'Machado de Gelo', 'shield', 'rogue', false, 126, 3, 0, 1, 5, 'uncommon', false),
  ('shield_special_winter2017Warrior', 'Escudo Redondo', 'shield', 'warrior', false, 70, 3, 0, 1, 1, 'common', false),
  ('shield_special_winter2017Healer', 'Escudo de Ameixa Doce', 'shield', 'healer', false, 140, 2, 3, 5, 0, 'uncommon', false),
  ('shield_special_spring2017Rogue', 'Cenouspada', 'shield', 'rogue', false, 140, 3, 1, 1, 5, 'uncommon', false),
  ('shield_special_spring2017Warrior', 'Escudo de Lã', 'shield', 'warrior', false, 70, 3, 0, 1, 1, 'common', false),
  ('shield_special_spring2017Healer', 'Escudo de Cesta', 'shield', 'healer', false, 140, 2, 3, 5, 0, 'uncommon', false),
  ('shield_special_summer2017Rogue', 'Nadadeira de Dragão Marinho', 'shield', 'rogue', false, 140, 3, 1, 1, 5, 'uncommon', false),
  ('shield_special_summer2017Warrior', 'Escudo de Concha', 'shield', 'warrior', false, 70, 3, 0, 1, 1, 'common', false),
  ('shield_special_summer2017Healer', 'Escudo de Ostra', 'shield', 'healer', false, 140, 2, 3, 5, 0, 'uncommon', false),
  ('shield_special_fall2017Rogue', 'Maça de Maçã Doce', 'shield', 'rogue', false, 140, 3, 1, 1, 5, 'uncommon', false),
  ('shield_special_fall2017Warrior', 'Escudo de Doce de Milho', 'shield', 'warrior', false, 84, 3, 0, 2, 1, 'common', false),
  ('shield_special_fall2017Healer', 'Orbe Assombrado', 'shield', 'healer', false, 140, 2, 3, 5, 0, 'uncommon', false),
  ('shield_special_winter2018Rogue', 'Bengala de Hortelã', 'shield', 'rogue', false, 140, 3, 1, 1, 5, 'uncommon', false),
  ('shield_special_winter2018Warrior', 'Saco Mágico de Presentes', 'shield', 'warrior', false, 84, 3, 0, 2, 1, 'common', false),
  ('shield_special_winter2018Healer', 'Sino de Visco', 'shield', 'healer', false, 140, 2, 3, 5, 0, 'uncommon', false),
  ('shield_special_spring2018Rogue', 'Junco Vigoroso', 'shield', 'rogue', false, 140, 3, 1, 1, 5, 'uncommon', false),
  ('shield_special_spring2018Warrior', 'Escudo da Manhã', 'shield', 'warrior', false, 84, 3, 0, 2, 1, 'common', false),
  ('shield_special_spring2018Healer', 'Escudo Escarlate', 'shield', 'healer', false, 140, 2, 3, 5, 0, 'uncommon', false),
  ('shield_special_summer2018Rogue', 'Vara de Pescar', 'shield', 'rogue', false, 140, 3, 1, 1, 5, 'uncommon', false),
  ('shield_special_summer2018Warrior', 'Escudo Carcaça Betta', 'shield', 'warrior', false, 84, 3, 0, 2, 1, 'common', false),
  ('shield_special_summer2018Healer', 'Brasão do Monarca Atlântico', 'shield', 'healer', false, 140, 2, 3, 5, 0, 'uncommon', false),
  ('shield_special_fall2018Rogue', 'Frasco da Tentação', 'shield', 'rogue', false, 140, 3, 1, 1, 5, 'uncommon', false),
  ('shield_special_fall2018Warrior', 'Escudo Brilhante', 'shield', 'warrior', false, 84, 3, 0, 2, 1, 'common', false),
  ('shield_special_fall2018Healer', 'Escudo Faminto', 'shield', 'healer', false, 140, 2, 3, 5, 0, 'uncommon', false),
  ('shield_special_winter2019Rogue', 'Buquê de Flor-do-Natal', 'shield', 'rogue', false, 140, 3, 1, 1, 5, 'uncommon', false),
  ('shield_special_winter2019Warrior', 'Escudo Gelado', 'shield', 'warrior', false, 98, 4, 0, 2, 1, 'uncommon', false),
  ('shield_special_winter2019Healer', 'Cristais de Gelo Encantados', 'shield', 'healer', false, 140, 2, 3, 5, 0, 'uncommon', false),
  ('shield_special_piDay', 'Escudo Pi', 'shield', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('shield_special_spring2019Rogue', 'Relâmpago', 'shield', 'rogue', false, 140, 3, 1, 1, 5, 'uncommon', false),
  ('shield_special_spring2019Warrior', 'Escudo Frondoso', 'shield', 'warrior', false, 98, 4, 0, 2, 1, 'uncommon', false),
  ('shield_special_spring2019Healer', 'Escudo Casca de Ovo', 'shield', 'healer', false, 140, 2, 3, 5, 0, 'uncommon', false),
  ('shield_special_summer2019Rogue', 'Âncora Antiquada', 'shield', 'rogue', false, 140, 3, 1, 1, 5, 'uncommon', false),
  ('shield_special_summer2019Warrior', 'Escudo de Meia Concha', 'shield', 'warrior', false, 98, 4, 0, 2, 1, 'uncommon', false),
  ('shield_special_summer2019Healer', 'Trombeta de Concha', 'shield', 'healer', false, 140, 2, 3, 5, 0, 'uncommon', false),
  ('shield_special_summer2019Mage', 'Gotas de Água Pura', 'shield', 'wizard', false, 140, 1, 5, 1, 3, 'uncommon', false),
  ('shield_special_fall2019Rogue', 'Suporte Musical', 'shield', 'rogue', false, 140, 3, 1, 1, 5, 'uncommon', false),
  ('shield_special_fall2019Warrior', 'Escudo do Corvo das trevas', 'shield', 'warrior', false, 98, 4, 0, 2, 1, 'uncommon', false),
  ('shield_special_fall2019Healer', 'Grimório Grotesco', 'shield', 'healer', false, 140, 2, 3, 5, 0, 'uncommon', false),
  ('shield_special_ks2019', 'Escudo do Grifo Mítico', 'shield', 'cosmetic', false, 120, 0, 0, 0, 22, 'epic', true),
  ('shield_special_winter2020Rogue', 'Haste de Lanterna', 'shield', 'rogue', false, 140, 3, 1, 1, 5, 'uncommon', false),
  ('shield_special_winter2020Warrior', 'Cone arredondado de Coníferas', 'shield', 'warrior', false, 98, 4, 0, 2, 1, 'uncommon', false),
  ('shield_special_winter2020Healer', 'Bastão Gigante de Canela', 'shield', 'healer', false, 140, 2, 3, 5, 0, 'uncommon', false),
  ('shield_special_spring2020Rogue', 'Lâmina de Lazurita', 'shield', 'rogue', false, 140, 3, 1, 1, 5, 'uncommon', false),
  ('shield_special_spring2020Warrior', 'Escudo iridescente', 'shield', 'warrior', false, 98, 4, 0, 2, 1, 'uncommon', false),
  ('shield_special_spring2020Healer', 'Escudo Perfumado', 'shield', 'healer', false, 140, 2, 3, 5, 0, 'uncommon', false),
  ('shield_special_summer2020Warrior', 'Enorme Escama de Truta', 'shield', 'warrior', false, 98, 4, 0, 2, 1, 'uncommon', false),
  ('shield_special_summer2020Healer', 'Égide de Vidro Tombado', 'shield', 'healer', false, 140, 2, 3, 5, 0, 'uncommon', false),
  ('shield_special_summer2020Rogue', 'Espada de Presa', 'shield', 'rogue', false, 140, 3, 1, 1, 5, 'uncommon', false),
  ('shield_special_fall2020Rogue', 'Katar Rápida', 'shield', 'rogue', false, 140, 3, 1, 1, 5, 'uncommon', false),
  ('shield_special_fall2020Warrior', 'Escudo do Espírito', 'shield', 'warrior', false, 98, 4, 0, 2, 1, 'uncommon', false),
  ('shield_special_fall2020Healer', 'Bolsa de Casulo', 'shield', 'healer', false, 140, 2, 3, 5, 0, 'uncommon', false),
  ('shield_special_winter2021Rogue', 'Mangual de Azevinho', 'shield', 'rogue', false, 140, 3, 1, 1, 5, 'uncommon', false),
  ('shield_special_winter2021Warrior', 'Peixe Grande', 'shield', 'warrior', false, 98, 4, 0, 2, 1, 'uncommon', false),
  ('shield_special_winter2021Healer', 'Guardas de Braços Árticas', 'shield', 'healer', false, 154, 2, 3, 5, 1, 'uncommon', false),
  ('shield_special_spring2021Rogue', 'Desabrochar das Flores Gêmeas', 'shield', 'rogue', false, 140, 3, 1, 1, 5, 'uncommon', false),
  ('shield_special_spring2021Warrior', 'Escudo do Sol', 'shield', 'warrior', false, 112, 4, 1, 2, 1, 'uncommon', false),
  ('shield_special_spring2021Healer', 'Escudo Salicílico', 'shield', 'healer', false, 154, 2, 3, 5, 1, 'uncommon', false),
  ('shield_special_summer2021Rogue', 'Tentáculos de Anêmona', 'shield', 'rogue', false, 140, 3, 1, 1, 5, 'uncommon', false),
  ('shield_special_summer2021Warrior', 'Escudo d''Água', 'shield', 'warrior', false, 112, 4, 1, 2, 1, 'uncommon', false),
  ('shield_special_summer2021Healer', 'Escudo de Semente de Girassol', 'shield', 'healer', false, 154, 2, 3, 5, 1, 'uncommon', false),
  ('shield_special_fall2021Rogue', 'Gosma Gotejante', 'shield', 'rogue', false, 140, 3, 1, 1, 5, 'uncommon', false),
  ('shield_special_fall2021Warrior', 'Escudo Lanterna Jack', 'shield', 'warrior', false, 112, 4, 1, 2, 1, 'uncommon', false),
  ('shield_special_fall2021Healer', 'Criatura Invocada', 'shield', 'healer', false, 154, 2, 3, 5, 1, 'uncommon', false),
  ('shield_special_winter2022Rogue', 'Fogos de Estrela Cadente', 'shield', 'rogue', false, 154, 3, 1, 2, 5, 'uncommon', false),
  ('shield_special_winter2022Warrior', 'Escudo Toca o Sino', 'shield', 'warrior', false, 112, 4, 1, 2, 1, 'uncommon', false),
  ('shield_special_winter2022Healer', 'Cristal de Gelo Duradouro', 'shield', 'healer', false, 154, 2, 3, 5, 1, 'uncommon', false),
  ('shield_special_spring2022Rogue', 'Tacha de Brinco Gigante', 'shield', 'rogue', false, 154, 3, 1, 2, 5, 'uncommon', false),
  ('shield_special_spring2022Warrior', 'Nuvem de Chuva', 'shield', 'warrior', false, 112, 4, 1, 2, 1, 'uncommon', false),
  ('shield_special_spring2022Healer', 'Escudo Peridoto', 'shield', 'healer', false, 154, 2, 3, 5, 1, 'uncommon', false),
  ('shield_special_summer2022Rogue', 'Garra de Caranguejo', 'shield', 'rogue', false, 154, 3, 1, 2, 5, 'uncommon', false),
  ('shield_special_summer2022Warrior', 'Tubarão Mal-humorado', 'shield', 'warrior', false, 112, 4, 1, 2, 1, 'uncommon', false),
  ('shield_special_summer2022Healer', 'Ondulações Corretivas', 'shield', 'healer', false, 154, 2, 3, 5, 1, 'uncommon', false),
  ('shield_special_fall2022Rogue', 'Lâmina Pepino', 'shield', 'rogue', false, 154, 3, 1, 2, 5, 'uncommon', false),
  ('shield_special_fall2022Warrior', 'Escudo Orc', 'shield', 'warrior', false, 112, 4, 1, 2, 1, 'uncommon', false),
  ('shield_special_fall2022Healer', 'Olho Esquerdo Observador', 'shield', 'healer', false, 154, 2, 3, 5, 1, 'uncommon', false),
  ('shield_special_winter2023Rogue', 'Faixa de Cetim Verde', 'shield', 'rogue', false, 154, 3, 1, 2, 5, 'uncommon', false),
  ('shield_special_winter2023Warrior', 'Escudo de Ostra', 'shield', 'warrior', false, 112, 4, 1, 2, 1, 'uncommon', false),
  ('shield_special_winter2023Healer', 'Geléias Legais', 'shield', 'healer', false, 154, 2, 3, 5, 1, 'uncommon', false),
  ('shield_special_spring2023Rogue', 'Folha Mordiscada', 'shield', 'rogue', false, 154, 3, 1, 2, 5, 'uncommon', false),
  ('shield_special_spring2023Warrior', 'Ramo de Flores', 'shield', 'warrior', false, 112, 4, 1, 2, 1, 'uncommon', false),
  ('shield_special_spring2023Healer', 'Buquê de Lírio', 'shield', 'healer', false, 154, 2, 3, 5, 1, 'uncommon', false),
  ('shield_special_summer2023Rogue', 'Leque Lebiste', 'shield', 'rogue', false, 154, 3, 1, 2, 5, 'uncommon', false),
  ('shield_special_summer2023Warrior', 'Espírito de peixe-dourado', 'shield', 'warrior', false, 112, 4, 1, 2, 1, 'uncommon', false)
on conflict (id) do update set name = excluded.name, slot = excluded.slot, hero_class = excluded.hero_class, two_handed = excluded.two_handed, price = excluded.price, str = excluded.str, int = excluded.int, con = excluded.con, per = excluded.per, rarity = excluded.rarity, drop_only = excluded.drop_only;

insert into public.game_gear_catalog (id, name, slot, hero_class, two_handed, price, str, int, con, per, rarity, drop_only) values
  ('shield_special_summer2023Healer', 'Ouriço-do-mar', 'shield', 'healer', false, 154, 2, 3, 5, 1, 'uncommon', false),
  ('shield_special_fall2023Rogue', 'Garrafa Enfeitiçada', 'shield', 'rogue', false, 154, 3, 1, 2, 5, 'uncommon', false),
  ('shield_special_fall2023Warrior', 'Almofada Confortável', 'shield', 'warrior', false, 112, 4, 1, 2, 1, 'uncommon', false),
  ('shield_special_fall2023Healer', 'Pedra Musgosa', 'shield', 'healer', false, 154, 2, 3, 5, 1, 'uncommon', false),
  ('shield_special_winter2024Warrior', 'Escudo de Biscoito', 'shield', 'warrior', false, 112, 4, 1, 2, 1, 'uncommon', false),
  ('shield_special_winter2024Rogue', 'Bracelete de Coruja das Neves', 'shield', 'rogue', false, 154, 3, 1, 2, 5, 'uncommon', false),
  ('shield_special_winter2024Healer', 'Saleiro', 'shield', 'healer', false, 154, 2, 3, 5, 1, 'uncommon', false),
  ('shield_special_spring2024Warrior', 'Escudo de Fluorita', 'shield', 'warrior', false, 112, 4, 1, 2, 1, 'uncommon', false),
  ('shield_special_spring2024Healer', 'Escudo Brilhante', 'shield', 'healer', false, 154, 2, 3, 5, 1, 'uncommon', false),
  ('shield_special_spring2024Rogue', 'Lâmina Dourada', 'shield', 'rogue', false, 154, 3, 1, 2, 5, 'uncommon', false),
  ('shield_special_summer2024Warrior', 'Nadadeira de Tubarão-Baleia', 'shield', 'warrior', false, 112, 4, 1, 2, 1, 'uncommon', false),
  ('shield_special_summer2024Healer', 'Escudo de Caracol Marinho', 'shield', 'healer', false, 154, 2, 3, 5, 1, 'uncommon', false),
  ('shield_special_summer2024Rogue', 'Tridente Nudibrânquio', 'shield', 'rogue', false, 154, 3, 1, 2, 5, 'uncommon', false),
  ('shield_special_fall2024Warrior', 'Escudo de Chamas', 'shield', 'warrior', false, 112, 4, 1, 2, 1, 'uncommon', false),
  ('shield_special_fall2024Healer', 'Escudo Espacial', 'shield', 'healer', false, 154, 2, 3, 5, 1, 'uncommon', false),
  ('shield_special_fall2024Rogue', 'Varinha de fita', 'shield', 'rogue', false, 154, 3, 1, 2, 5, 'uncommon', false),
  ('shield_special_winter2025Warrior', 'Escudo do Guerreiro Alce', 'shield', 'warrior', false, 112, 4, 1, 2, 1, 'uncommon', false),
  ('shield_special_winter2025Healer', 'O presente perfeito', 'shield', 'healer', false, 154, 2, 3, 5, 1, 'uncommon', false),
  ('shield_special_winter2025Rogue', 'Explosão de Flocos de Neve', 'shield', 'rogue', false, 154, 3, 1, 2, 5, 'uncommon', false),
  ('shield_special_spring2025Warrior', 'Escudo de Raio Solar', 'shield', 'warrior', false, 112, 4, 1, 2, 1, 'uncommon', false),
  ('shield_special_spring2025Rogue', 'Mangual Ponta de Cristal', 'shield', 'rogue', false, 154, 3, 1, 2, 5, 'uncommon', false),
  ('shield_special_spring2025Healer', 'Escudo Jasmim-manga', 'shield', 'healer', false, 154, 2, 3, 5, 1, 'uncommon', false),
  ('shield_special_summer2025Warrior', 'Escudo Couraça de Concha', 'shield', 'warrior', false, 112, 4, 1, 2, 1, 'uncommon', false),
  ('shield_special_summer2025Rogue', 'Tentáculo de Lula', 'shield', 'rogue', false, 154, 3, 1, 2, 5, 'uncommon', false),
  ('shield_special_summer2025Healer', 'Escudo do Anjo do Mar', 'shield', 'healer', false, 168, 2, 3, 6, 1, 'uncommon', false),
  ('shield_special_fall2025Warrior', 'Escudo de Pé Grande', 'shield', 'warrior', false, 126, 5, 0, 3, 1, 'uncommon', false),
  ('shield_special_fall2025Healer', 'Escudo de Kobold', 'shield', 'healer', false, 168, 2, 3, 6, 1, 'uncommon', false),
  ('shield_special_fall2025Rogue', 'Espada Esqueleto', 'shield', 'rogue', false, 154, 3, 1, 2, 5, 'uncommon', false),
  ('shield_special_winter2026Warrior', 'Escudo de gelo', 'shield', 'warrior', false, 126, 5, 0, 3, 1, 'uncommon', false),
  ('shield_special_winter2026Healer', 'Explosão Estelar', 'shield', 'healer', false, 168, 2, 3, 6, 1, 'uncommon', false),
  ('shield_special_winter2026Rogue', 'Bastão de Esqui', 'shield', 'rogue', false, 154, 3, 1, 2, 5, 'uncommon', false),
  ('shield_special_spring2026Warrior', 'Frog Warrior Candelabra', 'shield', 'warrior', false, 126, 5, 0, 3, 1, 'uncommon', false),
  ('shield_special_spring2026Rogue', 'Galho Primaveril', 'shield', 'rogue', false, 154, 3, 1, 2, 5, 'uncommon', false),
  ('shield_special_spring2026Healer', 'Snowdrop Leaf', 'shield', 'healer', false, 168, 2, 3, 6, 1, 'uncommon', false),
  ('shield_special_summer2026Warrior', 'Gator Shield', 'shield', 'warrior', false, 126, 5, 0, 3, 1, 'uncommon', false),
  ('shield_special_summer2026Rogue', 'Lâmina Tsunami', 'shield', 'rogue', false, 168, 3, 1, 2, 6, 'uncommon', false),
  ('shield_special_summer2026Healer', 'Puffin Potion', 'shield', 'healer', false, 168, 2, 3, 6, 1, 'uncommon', false),
  ('shield_special_fall2026Warrior', 'Ghost Pumpkin', 'shield', 'warrior', false, 126, 5, 0, 3, 1, 'uncommon', false),
  ('shield_special_fall2026Rogue', 'Cajado Corvo Esquelético', 'shield', 'rogue', false, 168, 3, 1, 2, 6, 'uncommon', false),
  ('shield_special_fall2026Healer', 'Mystic Candle Fire', 'shield', 'healer', false, 168, 2, 3, 6, 1, 'uncommon', false),
  ('shield_special_winter2027Warrior', 'Winter Solstice Snowball', 'shield', 'warrior', false, 126, 5, 0, 3, 1, 'uncommon', false),
  ('shield_special_winter2027Rogue', 'More Jingle Bells', 'shield', 'rogue', false, 168, 3, 1, 2, 6, 'uncommon', false),
  ('shield_special_winter2027Healer', 'Holly Berries', 'shield', 'healer', false, 168, 2, 3, 6, 1, 'uncommon', false),
  ('shield_mystery_201601', 'Destruidora de Resoluções', 'shield', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('shield_mystery_201701', 'Escudo Congela-Tempo', 'shield', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('shield_mystery_201708', 'Escudo de Lava', 'shield', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('shield_mystery_201709', 'Manual de Feitiçaria', 'shield', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('shield_mystery_201802', 'Escudo Bug do Amor', 'shield', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('shield_mystery_201902', 'Confete enigmático', 'shield', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('shield_mystery_202011', 'Cajado Folheado', 'shield', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('shield_mystery_202209', 'Monte dos Livros Mágicos', 'shield', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('shield_mystery_202408', 'Faíscas Arcanas', 'shield', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('shield_mystery_202409', 'Cajado de Mago Heliotrópio', 'shield', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('shield_mystery_202501', 'Cajado do Gelidificador', 'shield', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('shield_mystery_202502', 'Balões de Amável Arlequim', 'shield', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('shield_mystery_202506', 'Escudo do Brilho Solar', 'shield', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('shield_mystery_202508', 'Lâmina ciano brilhante', 'shield', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('shield_mystery_202511', 'Escudo Congelado', 'shield', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('shield_mystery_202605', 'Nightfall Shield', 'shield', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('shield_mystery_202606', 'Holiday Hammock', 'shield', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('shield_mystery_202607', 'Oceanmancer''s Briny Bubble', 'shield', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('shield_mystery_202608', 'Brilliant Emerald Blade', 'shield', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('shield_mystery_202610', 'Optical Orb', 'shield', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('shield_mystery_202612', 'Sparkly Snow', 'shield', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('shield_mystery_202701', 'Frostflame Fireball', 'shield', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('shield_mystery_202702', 'Springtime Petal Sprinkle', 'shield', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('shield_mystery_301405', 'Escudo Relógio', 'shield', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('shield_mystery_301704', 'Ventilador Borboleteante', 'shield', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('shield_armoire_gladiatorShield', 'Escudo de Gladiadores', 'shield', 'cosmetic', false, 100, 5, 0, 5, 0, 'uncommon', false),
  ('shield_armoire_midnightShield', 'Escudo da Meia-noite', 'shield', 'cosmetic', false, 100, 2, 0, 10, 0, 'uncommon', false),
  ('shield_armoire_royalCane', 'Bengala Real', 'shield', 'cosmetic', false, 100, 0, 5, 5, 5, 'rare', false),
  ('shield_armoire_dragonTamerShield', 'Escudo de Domadores de Dragões', 'shield', 'cosmetic', false, 100, 0, 0, 0, 15, 'rare', false),
  ('shield_armoire_mysticLamp', 'Lâmpada Mistíca', 'shield', 'cosmetic', false, 100, 0, 0, 0, 15, 'rare', false),
  ('shield_armoire_floralBouquet', 'Buquê de Flores', 'shield', 'cosmetic', false, 100, 0, 0, 3, 0, 'common', false),
  ('shield_armoire_sandyBucket', 'Baldinho de Areia', 'shield', 'cosmetic', false, 100, 0, 0, 0, 10, 'uncommon', false),
  ('shield_armoire_perchingFalcon', 'Falcão Empoleirado', 'shield', 'cosmetic', false, 100, 16, 0, 0, 0, 'rare', false),
  ('shield_armoire_ramHornShield', 'Escudo de Chifres de Carneiro', 'shield', 'cosmetic', false, 100, 7, 0, 7, 0, 'rare', false),
  ('shield_armoire_redRose', 'Rosa Vermelha', 'shield', 'cosmetic', false, 100, 0, 0, 0, 10, 'uncommon', false),
  ('shield_armoire_mushroomDruidShield', 'Escudo Cogumelo Druida', 'shield', 'cosmetic', false, 100, 8, 0, 9, 0, 'rare', false),
  ('shield_armoire_festivalParasol', 'Guarda-Sol Festivo', 'shield', 'cosmetic', false, 100, 0, 0, 8, 0, 'uncommon', false),
  ('shield_armoire_vikingShield', 'Escudo Viking', 'shield', 'cosmetic', false, 100, 0, 8, 0, 6, 'rare', false),
  ('shield_armoire_swanFeatherFan', 'Leque de Penas de Cisne', 'shield', 'cosmetic', false, 100, 8, 0, 0, 0, 'uncommon', false),
  ('shield_armoire_goldenBaton', 'Bastão Dourado', 'shield', 'cosmetic', false, 100, 4, 4, 0, 0, 'uncommon', false),
  ('shield_armoire_antiProcrastinationShield', 'Escudo Anti-Procrastinação', 'shield', 'cosmetic', false, 100, 0, 0, 15, 0, 'rare', false),
  ('shield_armoire_horseshoe', 'Ferradura', 'shield', 'cosmetic', false, 100, 6, 0, 6, 6, 'rare', false),
  ('shield_armoire_handmadeCandlestick', 'Castiçal Feito à Mão', 'shield', 'cosmetic', false, 100, 12, 0, 0, 0, 'uncommon', false),
  ('shield_armoire_weaversShuttle', 'Transporte do Tecelão', 'shield', 'cosmetic', false, 100, 0, 8, 0, 9, 'rare', false),
  ('shield_armoire_shieldOfDiamonds', 'Escudo de Ouros', 'shield', 'cosmetic', false, 100, 0, 0, 10, 0, 'uncommon', false),
  ('shield_armoire_flutteryFan', 'Leque Borboletante', 'shield', 'cosmetic', false, 100, 0, 5, 5, 5, 'rare', false),
  ('shield_armoire_fancyShoe', 'Sapato elegante', 'shield', 'cosmetic', false, 100, 0, 7, 0, 7, 'rare', false),
  ('shield_armoire_fancyBlownGlassVase', 'Vaso de Vidro Luxuoso', 'shield', 'cosmetic', false, 100, 0, 6, 0, 0, 'common', false),
  ('shield_armoire_piraticalSkullShield', 'Escudo da Caveira Pirática', 'shield', 'cosmetic', false, 100, 0, 4, 0, 4, 'uncommon', false),
  ('shield_armoire_unfinishedTome', 'Livro inacabado', 'shield', 'cosmetic', false, 100, 0, 10, 0, 0, 'uncommon', false),
  ('shield_armoire_softBluePillow', 'Almofada Azul Suave', 'shield', 'cosmetic', false, 100, 0, 0, 10, 0, 'uncommon', false),
  ('shield_armoire_softGreenPillow', 'Almofada Verde Suave', 'shield', 'cosmetic', false, 100, 0, 6, 8, 0, 'rare', false),
  ('shield_armoire_softRedPillow', 'Almofada Vermelha Suave', 'shield', 'cosmetic', false, 100, 5, 0, 5, 0, 'uncommon', false),
  ('shield_armoire_mightyQuill', 'Pena Poderosa', 'shield', 'cosmetic', false, 100, 0, 0, 0, 9, 'uncommon', false),
  ('shield_armoire_mightyPizza', 'Pizza Poderosa', 'shield', 'cosmetic', false, 100, 0, 0, 0, 8, 'uncommon', false),
  ('shield_armoire_trustyUmbrella', 'Guarda-chuva Fiel', 'shield', 'cosmetic', false, 100, 0, 7, 0, 0, 'uncommon', false),
  ('shield_armoire_polishedPocketwatch', 'Relógio de Bolso Polido', 'shield', 'cosmetic', false, 100, 0, 9, 0, 0, 'uncommon', false),
  ('shield_armoire_masteredShadow', 'Sombra Dominada', 'shield', 'cosmetic', false, 100, 0, 0, 5, 5, 'uncommon', false),
  ('shield_armoire_alchemistsScale', 'Balança de Alquimista', 'shield', 'cosmetic', false, 100, 0, 7, 0, 0, 'uncommon', false),
  ('shield_armoire_birthdayBanner', 'Banner de Aniversário', 'shield', 'cosmetic', false, 100, 7, 0, 0, 0, 'uncommon', false),
  ('shield_armoire_perfectMatch', 'O fósforo perfeito', 'shield', 'cosmetic', false, 100, 0, 0, 0, 15, 'rare', false),
  ('shield_armoire_baseballGlove', 'Luva de Beisebol', 'shield', 'cosmetic', false, 100, 9, 0, 0, 0, 'uncommon', false),
  ('shield_armoire_hobbyHorse', 'Cavalo do Passatempo', 'shield', 'cosmetic', false, 100, 0, 0, 4, 4, 'uncommon', false),
  ('shield_armoire_fiddle', 'Violino de Violonista', 'shield', 'cosmetic', false, 100, 0, 6, 0, 0, 'common', false),
  ('shield_armoire_lifeBuoy', 'Bóia salva-vidas', 'shield', 'cosmetic', false, 100, 0, 0, 12, 0, 'uncommon', false),
  ('shield_armoire_piratesCompanion', 'O Companheiro do Pirata', 'shield', 'cosmetic', false, 100, 0, 0, 0, 8, 'uncommon', false),
  ('shield_armoire_mortarAndPestle', 'Morteiro e Pistilo', 'shield', 'cosmetic', false, 100, 0, 0, 9, 0, 'uncommon', false),
  ('shield_armoire_darkAutumnFlame', 'Chama Escura de Outono', 'shield', 'cosmetic', false, 100, 0, 0, 12, 0, 'uncommon', false),
  ('shield_armoire_blueMoonSai', 'Sai Lunar Iluminado', 'shield', 'cosmetic', false, 100, 0, 0, 0, 8, 'uncommon', false),
  ('shield_armoire_softPinkPillow', 'Travesseiro Rosa Macio', 'shield', 'cosmetic', false, 100, 6, 0, 6, 0, 'uncommon', false),
  ('shield_armoire_clownsBalloons', 'Balões de Palhaço', 'shield', 'cosmetic', false, 100, 0, 0, 0, 5, 'common', false),
  ('shield_armoire_strawberryFood', 'Morango Ornamental', 'shield', 'cosmetic', false, 100, 5, 0, 0, 0, 'common', false),
  ('shield_armoire_rottenMeatFood', 'Carne Estragada Ornamental', 'shield', 'cosmetic', false, 100, 0, 0, 5, 0, 'common', false),
  ('shield_armoire_potatoFood', 'Batata Ornamental', 'shield', 'cosmetic', false, 100, 0, 0, 0, 5, 'common', false),
  ('shield_armoire_pinkCottonCandyFood', 'Algodão-Doce Rosa Ornamental', 'shield', 'cosmetic', false, 100, 0, 5, 0, 0, 'common', false),
  ('shield_armoire_meatFood', 'Carne Ornamental', 'shield', 'cosmetic', false, 100, 5, 0, 0, 0, 'common', false),
  ('shield_armoire_honeyFood', 'Mel Ornamental', 'shield', 'cosmetic', false, 100, 0, 3, 0, 3, 'common', false),
  ('shield_armoire_fishFood', 'Peixe Ornamental', 'shield', 'cosmetic', false, 100, 0, 0, 0, 5, 'common', false),
  ('shield_armoire_chocolateFood', 'Chocolate Ornamental', 'shield', 'cosmetic', false, 100, 0, 5, 0, 0, 'common', false),
  ('shield_armoire_blueCottonCandyFood', 'Algodão-Doce Azul Ornamental', 'shield', 'cosmetic', false, 100, 0, 0, 5, 0, 'common', false),
  ('shield_armoire_milkFood', 'Leite Ornamental', 'shield', 'cosmetic', false, 100, 3, 0, 3, 0, 'common', false),
  ('shield_armoire_medievalLaundry', 'Cesto de Roupas Sujas', 'shield', 'cosmetic', false, 100, 0, 0, 0, 6, 'common', false),
  ('shield_armoire_bouncyBubbles', 'Bolhas Saltitantes', 'shield', 'cosmetic', false, 100, 5, 0, 0, 0, 'common', false),
  ('shield_armoire_bagpipes', 'Gaitas de Fole', 'shield', 'cosmetic', false, 100, 6, 0, 0, 0, 'common', false),
  ('shield_armoire_heraldsMessageScroll', 'Pergaminho de mensagem do Arauto', 'shield', 'cosmetic', false, 100, 0, 0, 0, 6, 'common', false),
  ('shield_armoire_softBlackPillow', 'Travesseiro Preto Macio', 'shield', 'cosmetic', false, 100, 0, 5, 0, 5, 'uncommon', false),
  ('shield_armoire_softVioletPillow', 'Travesseiro Violeta Macio', 'shield', 'cosmetic', false, 100, 0, 10, 0, 0, 'uncommon', false),
  ('shield_armoire_gardenersSpade', 'Pá do Jardineiro', 'shield', 'cosmetic', false, 100, 8, 0, 0, 0, 'uncommon', false),
  ('shield_armoire_spanishGuitar', 'Violão Espanhol', 'shield', 'cosmetic', false, 100, 0, 6, 0, 5, 'uncommon', false),
  ('shield_armoire_snareDrum', 'Tarola', 'shield', 'cosmetic', false, 100, 0, 6, 5, 0, 'uncommon', false),
  ('shield_armoire_treasureMap', 'Mapa do Tesouro', 'shield', 'cosmetic', false, 100, 4, 4, 0, 0, 'uncommon', false),
  ('shield_armoire_dustpan', 'Pá de Lixo', 'shield', 'cosmetic', false, 100, 0, 4, 4, 0, 'uncommon', false),
  ('shield_armoire_bubblingCauldron', 'Caldeirão Borbulhante', 'shield', 'cosmetic', false, 100, 0, 0, 8, 0, 'uncommon', false),
  ('shield_armoire_jewelersPliers', 'Alicate de Joalheiro', 'shield', 'cosmetic', false, 100, 10, 0, 0, 0, 'uncommon', false),
  ('shield_armoire_teaKettle', 'Chaleira', 'shield', 'cosmetic', false, 100, 0, 0, 10, 0, 'uncommon', false),
  ('shield_armoire_basketball', 'Bola de Basquete', 'shield', 'cosmetic', false, 100, 5, 0, 5, 0, 'uncommon', false),
  ('shield_armoire_paintersPalette', 'Paleta de Pintor', 'shield', 'cosmetic', false, 100, 7, 0, 0, 0, 'uncommon', false),
  ('shield_armoire_bucket', 'Balde', 'shield', 'cosmetic', false, 100, 4, 4, 0, 0, 'uncommon', false),
  ('shield_armoire_saucepan', 'Panela de Molho', 'shield', 'cosmetic', false, 100, 0, 0, 0, 10, 'uncommon', false),
  ('shield_armoire_trustyPencil', 'Lápis Confiável', 'shield', 'cosmetic', false, 100, 0, 10, 0, 0, 'uncommon', false),
  ('shield_armoire_softWhitePillow', 'Travesseiro Branco Macio', 'shield', 'cosmetic', false, 100, 0, 6, 0, 6, 'uncommon', false),
  ('shield_armoire_hattersPocketWatch', 'Relógio de bolso brilhante', 'shield', 'cosmetic', false, 100, 0, 9, 0, 0, 'uncommon', false),
  ('shield_armoire_happyThoughts', 'Pensamentos Felizes', 'shield', 'cosmetic', false, 100, 4, 4, 4, 4, 'rare', false),
  ('shield_armoire_thrownVessel', 'Vaso Arremessado', 'shield', 'cosmetic', false, 100, 0, 0, 8, 0, 'uncommon', false),
  ('shield_armoire_buoyantBeachBall', 'Bola de Praia', 'shield', 'cosmetic', false, 100, 12, 0, 0, 0, 'uncommon', false),
  ('shield_armoire_safetyFlashlight', 'Lanterna de Segurança', 'shield', 'cosmetic', false, 100, 0, 0, 10, 0, 'uncommon', false),
  ('shield_armoire_fancyFloralFan', 'Leque Floral Elegante', 'shield', 'cosmetic', false, 100, 0, 0, 0, 14, 'rare', false)
on conflict (id) do update set name = excluded.name, slot = excluded.slot, hero_class = excluded.hero_class, two_handed = excluded.two_handed, price = excluded.price, str = excluded.str, int = excluded.int, con = excluded.con, per = excluded.per, rarity = excluded.rarity, drop_only = excluded.drop_only;

insert into public.game_gear_catalog (id, name, slot, hero_class, two_handed, price, str, int, con, per, rarity, drop_only) values
  ('shield_armoire_springPetalUchiwa', 'Pétala de Primavera Uchiwa', 'shield', 'cosmetic', false, 100, 0, 8, 0, 8, 'rare', false),
  ('shield_armoire_beekeepersHive', 'Colmeia', 'shield', 'cosmetic', false, 100, 12, 0, 0, 0, 'uncommon', false),
  ('shield_armoire_flyFishingRod', 'Vara de Fly Fishing', 'shield', 'cosmetic', false, 100, 7, 7, 0, 0, 'rare', false),
  ('shield_armoire_softOrangePillow', 'Travesseiro macio laranja', 'shield', 'cosmetic', false, 100, 0, 8, 0, 8, 'rare', false),
  ('shield_armoire_doubleBass', 'Contrabaixo', 'shield', 'cosmetic', false, 100, 6, 0, 6, 0, 'uncommon', false),
  ('shield_armoire_prettyPinkGiftBox', 'Lindo presente rosa', 'shield', 'cosmetic', false, 100, 2, 2, 2, 2, 'uncommon', false),
  ('shield_armoire_softYellowPillow', 'Soft Yellow Pillow', 'shield', 'cosmetic', false, 100, 0, 9, 0, 9, 'rare', false),
  ('shield_armoire_verdantBanner', 'Verdant Page Banner', 'shield', 'cosmetic', false, 100, 0, 10, 0, 0, 'uncommon', false),
  ('shield_armoire_gardenHose', 'Garden Hose', 'shield', 'cosmetic', false, 100, 0, 0, 0, 8, 'uncommon', false),
  ('shield_armoire_shieldOfHonor', 'Shield of Honor', 'shield', 'cosmetic', false, 100, 0, 0, 9, 0, 'uncommon', false),
  ('shield_armoire_leafPile', 'Leaf Pile', 'shield', 'cosmetic', false, 100, 0, 0, 11, 0, 'uncommon', false),
  ('body_special_wondercon_red', 'Colar de Rubi', 'body', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('body_special_wondercon_gold', 'Colar Dourado', 'body', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('body_special_wondercon_black', 'Colar de Ébano', 'body', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('body_special_takeThis', 'Ombreiras Take This', 'body', 'cosmetic', false, 24, 1, 1, 1, 1, 'common', false),
  ('body_special_summerHealer', 'Colar de Coral', 'body', 'healer', false, 20, 0, 0, 0, 0, 'common', false),
  ('body_special_summerMage', 'Capeleta Brilhante', 'body', 'wizard', false, 20, 0, 0, 0, 0, 'common', false),
  ('body_special_summer2015Healer', 'Lenço de Marinheiro', 'body', 'healer', false, 20, 0, 0, 0, 0, 'common', false),
  ('body_special_summer2015Mage', 'Fivela Dourada', 'body', 'wizard', false, 20, 0, 0, 0, 0, 'common', false),
  ('body_special_summer2015Rogue', 'Faixa de Renegado', 'body', 'rogue', false, 20, 0, 0, 0, 0, 'common', false),
  ('body_special_summer2015Warrior', 'Espinhos Oceânicos', 'body', 'warrior', false, 20, 0, 0, 0, 0, 'common', false),
  ('body_special_aetherAmulet', 'Amuleto Etéreo', 'body', 'cosmetic', false, 175, 11, 0, 11, 0, 'epic', true),
  ('body_special_namingDay2018', 'Capa do Grifo Roxo Real', 'body', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('body_special_anniversary', 'Colarinho Herói Habitica', 'body', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('body_mystery_201705', 'Asas Emplumadas Compactas de Guerreiro', 'body', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('body_mystery_201706', 'Capa Rasgada do Pirata', 'body', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('body_mystery_201711', 'Cachecol do Cavaleiro de Tapete', 'body', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('body_mystery_201901', 'Brafoneiras Polaris', 'body', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('body_mystery_202002', 'Querido cachecol elegante', 'body', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('body_mystery_202003', 'Ombreiras farpadas', 'body', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('body_mystery_202008', 'Manta do Oráculo Coruja', 'body', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('body_mystery_202107', 'Boia Descolada de Flamingo', 'body', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('body_mystery_202411', 'Ombreiras com Cerdas', 'body', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('body_mystery_202509', 'Cachecol do Andarilho Varrido pelo Vento', 'body', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('body_armoire_cozyScarf', 'Cachecol Aconchegante', 'body', 'cosmetic', false, 100, 0, 0, 5, 5, 'uncommon', false),
  ('body_armoire_lifeguardWhistle', 'Apito de Salva-Vidas', 'body', 'cosmetic', false, 100, 0, 12, 0, 0, 'uncommon', false),
  ('body_armoire_clownsBowtie', 'Gravata Borboleta de Palhaço', 'body', 'cosmetic', false, 100, 2, 2, 2, 2, 'uncommon', false),
  ('body_armoire_karateYellowBelt', 'Faixa Amarela', 'body', 'cosmetic', false, 100, 0, 0, 0, 3, 'common', false),
  ('body_armoire_karateWhiteBelt', 'Faixa Branca', 'body', 'cosmetic', false, 100, 0, 3, 0, 0, 'common', false),
  ('body_armoire_karateRedBelt', 'Faixa Vermelha', 'body', 'cosmetic', false, 100, 0, 0, 0, 3, 'common', false),
  ('body_armoire_karatePurpleBelt', 'Faixa Roxa', 'body', 'cosmetic', false, 100, 0, 0, 3, 0, 'common', false),
  ('body_armoire_karateOrangeBelt', 'Faixa Laranja', 'body', 'cosmetic', false, 100, 0, 0, 3, 0, 'common', false),
  ('body_armoire_karateGreenBelt', 'Faixa Verde', 'body', 'cosmetic', false, 100, 3, 0, 0, 0, 'common', false),
  ('body_armoire_karateBrownBelt', 'Faixa Marrom', 'body', 'cosmetic', false, 100, 3, 0, 0, 0, 'common', false),
  ('body_armoire_karateBlueBelt', 'Faixa Azul', 'body', 'cosmetic', false, 100, 0, 0, 3, 0, 'common', false),
  ('body_armoire_karateBlackBelt', 'Faixa Preta', 'body', 'cosmetic', false, 100, 0, 3, 0, 0, 'common', false),
  ('back_special_wondercon_red', 'Capa Poderosa', 'back', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('back_special_wondercon_black', 'Capa Furtiva', 'back', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('back_special_takeThis', 'Asas Take This', 'back', 'cosmetic', false, 24, 1, 1, 1, 1, 'common', false),
  ('back_special_heroicAureole', 'Auréola Heroica', 'back', 'cosmetic', false, 175, 7, 6, 6, 6, 'legendary', true),
  ('back_special_snowdriftVeil', 'Véu Talhado em Neve', 'back', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('back_special_aetherCloak', 'Capa Etérea', 'back', 'cosmetic', false, 175, 0, 0, 0, 10, 'uncommon', false),
  ('back_special_turkeyTailBase', 'Rabo de Peru', 'back', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('back_special_bearTail', 'Cauda de Urso', 'back', 'cosmetic', false, 20, 0, 0, 0, 0, 'common', false),
  ('back_special_cactusTail', 'Cauda de Cacto', 'back', 'cosmetic', false, 20, 0, 0, 0, 0, 'common', false),
  ('back_special_foxTail', 'Cauda de Raposa', 'back', 'cosmetic', false, 20, 0, 0, 0, 0, 'common', false),
  ('back_special_lionTail', 'Cauda de Leão', 'back', 'cosmetic', false, 20, 0, 0, 0, 0, 'common', false),
  ('back_special_pandaTail', 'Cauda de Panda', 'back', 'cosmetic', false, 20, 0, 0, 0, 0, 'common', false),
  ('back_special_pigTail', 'Cauda de Porco', 'back', 'cosmetic', false, 20, 0, 0, 0, 0, 'common', false),
  ('back_special_tigerTail', 'Cauda de Tigre', 'back', 'cosmetic', false, 20, 0, 0, 0, 0, 'common', false),
  ('back_special_wolfTail', 'Cauda de Lobo', 'back', 'cosmetic', false, 20, 0, 0, 0, 0, 'common', false),
  ('back_special_turkeyTailGilded', 'Cauda de Peru Dourado', 'back', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('back_special_namingDay2020', 'Cauda de Grifo Roxo Real', 'back', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('back_special_anniversary', 'Capa de Herói do Habitica', 'back', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('back_mystery_201402', 'Asas Douradas', 'back', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('back_mystery_201404', 'Asas de Borboleta Crepuscular', 'back', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('back_mystery_201410', 'Asas de Goblin', 'back', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('back_mystery_201504', 'Asas de Abelhinha Ocupada', 'back', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('back_mystery_201507', 'Prancha de Surf Radical', 'back', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('back_mystery_201510', 'Cauda de Goblin', 'back', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('back_mystery_201602', 'Capa de Destruidores de Corações', 'back', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('back_mystery_201608', 'Capa do Trovão', 'back', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('back_mystery_201702', 'Capa de Destruidores de Corações', 'back', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('back_mystery_201704', 'Asas dos Contos de Fadas', 'back', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('back_mystery_201706', 'Bandeira Rasgada de Pirata', 'back', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('back_mystery_201709', 'Pilha de Livros de Feitiçaria', 'back', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('back_mystery_201801', 'Asas da Fada da Geada', 'back', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('back_mystery_201803', 'Ousadas Asas de Libélula', 'back', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('back_mystery_201804', 'Cauda de Esquilo', 'back', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('back_mystery_201805', 'Cauda do Pavão Fenomenal', 'back', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('back_mystery_201812', 'Cauda de Raposa do Ártico', 'back', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('back_mystery_201905', 'Asas Deslumbrantes do Dragão', 'back', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('back_mystery_201912', 'Asas do(a) Duende Polar', 'back', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('back_mystery_202001', 'Cinco caudas de fábula', 'back', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('back_mystery_202004', 'Asas do(a) Monarca poderoso(a)', 'back', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('back_mystery_202005', 'Maravilhosas asas de serpe', 'back', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('back_mystery_202009', 'Asas de Mariposa Maravilhosa', 'back', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('back_mystery_202010', 'Asas de Morcego Sedutoras', 'back', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('back_mystery_202012', 'Asas da Fênix de Gelo', 'back', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('back_mystery_202105', 'Asas do Dragão de Nebulosa', 'back', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('back_mystery_202109', 'Asas Lepidópteras Lunares', 'back', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('back_mystery_202203', 'Asas de Libélula Destemida', 'back', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('back_mystery_202205', 'Asas de Crepúsculo', 'back', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('back_mystery_202206', 'Asas da Sílfide do Mar', 'back', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('back_mystery_202301', 'Cinco Caudas de Valor', 'back', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('back_mystery_202302', 'Cauda de Gato Malhado', 'back', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('back_mystery_202305', 'Asas da Noite', 'back', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('back_mystery_202309', 'Asas Colossais de Mariposa Cometa', 'back', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('back_mystery_202401', 'Magia das Neves', 'back', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('back_mystery_202402', 'Corações Rosa Paraíso', 'back', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('back_mystery_202405', 'Asas de Dragão Dourado', 'back', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('back_mystery_202410', 'Cauda de Milho Doce', 'back', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('back_mystery_202505', 'Asas de cauda de andorinha planando', 'back', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('back_mystery_202506', 'Auréola de brilho solar', 'back', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('back_mystery_202507', 'Skate Destemido', 'back', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('back_mystery_202510', 'Asas de Fantasma Planadoras', 'back', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('back_mystery_202601', 'Sigilo de Inverno', 'back', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('back_mystery_202602', 'Cinco Caudas de Sakura', 'back', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('back_mystery_202605', 'Nightfall Nimbus', 'back', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('back_armoire_harpsichord', 'Cravo', 'back', 'cosmetic', false, 100, 0, 6, 0, 6, 'uncommon', false),
  ('headAccessory_special_heroicCirclet', 'Coroa Heroica', 'headAccessory', 'cosmetic', false, 175, 7, 6, 6, 6, 'legendary', true),
  ('headAccessory_special_springRogue', 'Orelhas Roxas de Gatinho', 'headAccessory', 'rogue', false, 20, 0, 0, 0, 0, 'common', false),
  ('headAccessory_special_springWarrior', 'Orelhas Verdes de Coelhinho', 'headAccessory', 'warrior', false, 20, 0, 0, 0, 0, 'common', false),
  ('headAccessory_special_springMage', 'Orelhas Azuis de Ratinho', 'headAccessory', 'wizard', false, 20, 0, 0, 0, 0, 'common', false),
  ('headAccessory_special_springHealer', 'Orelhas Amarelas de Cachorrinho', 'headAccessory', 'healer', false, 20, 0, 0, 0, 0, 'common', false),
  ('headAccessory_special_spring2015Rogue', 'Orelhas Amarelas de Ratinho', 'headAccessory', 'rogue', false, 20, 0, 0, 0, 0, 'common', false),
  ('headAccessory_special_spring2015Warrior', 'Orelhas Roxas de Cachorrinho', 'headAccessory', 'warrior', false, 20, 0, 0, 0, 0, 'common', false),
  ('headAccessory_special_spring2015Mage', 'Orelhas Azuis de Coelhinho', 'headAccessory', 'wizard', false, 20, 0, 0, 0, 0, 'common', false),
  ('headAccessory_special_spring2015Healer', 'Orelhas Verdes de Gatinho', 'headAccessory', 'healer', false, 20, 0, 0, 0, 0, 'common', false),
  ('headAccessory_special_bearEars', 'Orelhas de Urso', 'headAccessory', 'cosmetic', false, 20, 0, 0, 0, 0, 'common', false),
  ('headAccessory_special_cactusEars', 'Orelhas de Cacto', 'headAccessory', 'cosmetic', false, 20, 0, 0, 0, 0, 'common', false),
  ('headAccessory_special_foxEars', 'Orelhas de Raposa', 'headAccessory', 'cosmetic', false, 20, 0, 0, 0, 0, 'common', false),
  ('headAccessory_special_lionEars', 'Orelhas de Leão', 'headAccessory', 'cosmetic', false, 20, 0, 0, 0, 0, 'common', false),
  ('headAccessory_special_pandaEars', 'Orelhas de Panda', 'headAccessory', 'cosmetic', false, 20, 0, 0, 0, 0, 'common', false),
  ('headAccessory_special_pigEars', 'Orelhas de Porco', 'headAccessory', 'cosmetic', false, 20, 0, 0, 0, 0, 'common', false),
  ('headAccessory_special_tigerEars', 'Orelhas de Tigre', 'headAccessory', 'cosmetic', false, 20, 0, 0, 0, 0, 'common', false),
  ('headAccessory_special_wolfEars', 'Orelhas de Lobo', 'headAccessory', 'cosmetic', false, 20, 0, 0, 0, 0, 'common', false),
  ('headAccessory_special_spring2016Rogue', 'Orelhas Verdes de Cachorrinho', 'headAccessory', 'rogue', false, 20, 0, 0, 0, 0, 'common', false),
  ('headAccessory_special_spring2016Warrior', 'Orelhas Vermelhas de Ratinho', 'headAccessory', 'warrior', false, 20, 0, 0, 0, 0, 'common', false),
  ('headAccessory_special_spring2016Mage', 'Orelhas Amarelas de Gatinho', 'headAccessory', 'wizard', false, 20, 0, 0, 0, 0, 'common', false),
  ('headAccessory_special_spring2016Healer', 'Orelhas Roxas de Coelhinho', 'headAccessory', 'healer', false, 20, 0, 0, 0, 0, 'common', false),
  ('headAccessory_special_spring2017Rogue', 'Orelhas Vermelhas de Coelhinho', 'headAccessory', 'rogue', false, 20, 0, 0, 0, 0, 'common', false),
  ('headAccessory_special_spring2017Warrior', 'Orelhas Azuis de Gatinho', 'headAccessory', 'warrior', false, 20, 0, 0, 0, 0, 'common', false),
  ('headAccessory_special_spring2017Mage', 'Orelhas Verde-Azuladas de Cachorrinho', 'headAccessory', 'wizard', false, 20, 0, 0, 0, 0, 'common', false),
  ('headAccessory_special_spring2017Healer', 'Orelhas Roxas de Ratinho', 'headAccessory', 'healer', false, 20, 0, 0, 0, 0, 'common', false),
  ('headAccessory_special_blackHeadband', 'Tiara Preta', 'headAccessory', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('headAccessory_special_blueHeadband', 'Tiara Azul', 'headAccessory', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('headAccessory_special_greenHeadband', 'Tiara Verde', 'headAccessory', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('headAccessory_special_pinkHeadband', 'Tiara Rosa', 'headAccessory', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('headAccessory_special_redHeadband', 'Tiara Vermelha', 'headAccessory', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('headAccessory_special_whiteHeadband', 'Tiara Branca', 'headAccessory', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('headAccessory_special_yellowHeadband', 'Tiara Amarela', 'headAccessory', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('headAccessory_mystery_201403', 'Chifres de Andador da Floresta', 'headAccessory', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('headAccessory_mystery_201404', 'Antenas de Borboleta Crepuscular', 'headAccessory', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('headAccessory_mystery_201409', 'Galhadas de Outono', 'headAccessory', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('headAccessory_mystery_201502', 'Asas do Pensamento', 'headAccessory', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('headAccessory_mystery_201510', 'Chifres de Goblin', 'headAccessory', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('headAccessory_mystery_201801', 'Chifres Congelados de Duende', 'headAccessory', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('headAccessory_mystery_201804', 'Orelhas de Esquilo', 'headAccessory', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('headAccessory_mystery_201812', 'Orelhas de Raposa do Ártico', 'headAccessory', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false)
on conflict (id) do update set name = excluded.name, slot = excluded.slot, hero_class = excluded.hero_class, two_handed = excluded.two_handed, price = excluded.price, str = excluded.str, int = excluded.int, con = excluded.con, per = excluded.per, rarity = excluded.rarity, drop_only = excluded.drop_only;

insert into public.game_gear_catalog (id, name, slot, hero_class, two_handed, price, str, int, con, per, rarity, drop_only) values
  ('headAccessory_mystery_201905', 'Chifres de Dragão Deslumbrantes', 'headAccessory', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('headAccessory_mystery_201906', 'Orelhas de Koi', 'headAccessory', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('headAccessory_mystery_201908', 'Chifres do Fauno Descomprometido', 'headAccessory', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('headAccessory_mystery_202004', 'Antenas do(a) Monarca poderoso(a)', 'headAccessory', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('headAccessory_mystery_202005', 'Chifres Maravilhosos de Wyvern', 'headAccessory', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('headAccessory_mystery_202009', 'Antenas de Mariposa Maravilhosa', 'headAccessory', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('headAccessory_mystery_202102', 'Tiara Encantadora', 'headAccessory', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('headAccessory_mystery_202105', 'Chifres do Dragão de Nebulosa', 'headAccessory', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('headAccessory_mystery_202109', 'Antenas lunares de Lepidópteros', 'headAccessory', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('headAccessory_mystery_202203', 'Coroa da Libélula Destemida', 'headAccessory', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('headAccessory_mystery_202205', 'Chifres de Dragão Alado Crepúsculo', 'headAccessory', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('headAccessory_mystery_202212', 'Tiara Glacial', 'headAccessory', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('headAccessory_mystery_202302', 'Orelha de Gato Malhado', 'headAccessory', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('headAccessory_mystery_202305', 'Chifres da Noite', 'headAccessory', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('headAccessory_mystery_202307', 'Coroa de Kraken', 'headAccessory', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('headAccessory_mystery_202309', 'Antenas de Mariposa do Cometa Colossal', 'headAccessory', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('headAccessory_mystery_202310', 'Coroa de Luzes Fantasmagóricas', 'headAccessory', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('headAccessory_mystery_202405', 'Chifres de Dragão Dourado', 'headAccessory', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('headAccessory_mystery_202410', 'Orelhas de Milho Doce', 'headAccessory', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('headAccessory_mystery_202505', 'Antenas da cauda de andorinha planando', 'headAccessory', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('headAccessory_mystery_202702', 'Springtime Petal Antlers', 'headAccessory', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('headAccessory_mystery_301405', 'Óculos de Proteção', 'headAccessory', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('headAccessory_armoire_comicalArrow', 'Flecha Cômica', 'headAccessory', 'cosmetic', false, 100, 10, 0, 0, 0, 'uncommon', false),
  ('headAccessory_armoire_gogglesOfBookbinding', 'Óculos do Encadernador', 'headAccessory', 'cosmetic', false, 100, 0, 0, 0, 8, 'uncommon', false),
  ('eyewear_special_wondercon_red', 'Máscara Poderosa', 'eyewear', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('eyewear_special_wondercon_black', 'Máscara Furtiva', 'eyewear', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('eyewear_special_summerRogue', 'Tapa-Olho Malandro', 'eyewear', 'rogue', false, 20, 0, 0, 0, 0, 'common', false),
  ('eyewear_special_summerWarrior', 'Tapa-Olho Elegalante', 'eyewear', 'warrior', false, 20, 0, 0, 0, 0, 'common', false),
  ('eyewear_special_blackTopFrame', 'Óculos Pretos Padrão', 'eyewear', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('eyewear_special_blueTopFrame', 'Óculos Azuis Padrão', 'eyewear', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('eyewear_special_greenTopFrame', 'Óculos Verdes Padrão', 'eyewear', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('eyewear_special_pinkTopFrame', 'Óculos Rosas Padrão', 'eyewear', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('eyewear_special_redTopFrame', 'Óculos Vermelhos Padrão', 'eyewear', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('eyewear_special_whiteTopFrame', 'Óculos Brancos Padrão', 'eyewear', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('eyewear_special_yellowTopFrame', 'Óculos Amarelos Padrão', 'eyewear', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('eyewear_special_aetherMask', 'Máscara Etérea', 'eyewear', 'cosmetic', false, 175, 0, 10, 0, 0, 'uncommon', false),
  ('eyewear_special_blackHalfMoon', 'Óculos pretos de meia-lua', 'eyewear', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('eyewear_special_blueHalfMoon', 'Óculos de Meia-lua Azuis', 'eyewear', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('eyewear_special_greenHalfMoon', 'Óculos Meia-lua Verdes', 'eyewear', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('eyewear_special_pinkHalfMoon', 'Óculos Meia-lua Rosas', 'eyewear', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('eyewear_special_redHalfMoon', 'Óculos Meia-lua Vermelhos', 'eyewear', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('eyewear_special_whiteHalfMoon', 'Óculos Meia-lua Brancos', 'eyewear', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('eyewear_special_yellowHalfMoon', 'Óculos Meia-lua Amarelos', 'eyewear', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('eyewear_special_fall2019Rogue', 'Meia-Máscara de Osso Branco', 'eyewear', 'rogue', false, 20, 0, 0, 0, 0, 'common', false),
  ('eyewear_special_fall2019Healer', 'Viseira Sombria', 'eyewear', 'healer', false, 20, 0, 0, 0, 0, 'common', false),
  ('eyewear_special_ks2019', 'Viseira do Grifo Mítico', 'eyewear', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('eyewear_special_anniversary', 'Máscara Herói Habitica', 'eyewear', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('eyewear_mystery_201503', 'Óculos Água-marinha', 'eyewear', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('eyewear_mystery_201506', 'Tubo de Mergulho Neon', 'eyewear', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('eyewear_mystery_201507', 'Óculos de Sol Radicais', 'eyewear', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('eyewear_mystery_201701', 'Óculos Atemporal', 'eyewear', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('eyewear_mystery_201902', 'Máscara Crush Enigmático', 'eyewear', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('eyewear_mystery_201907', 'Doces Óculos de Sol', 'eyewear', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('eyewear_mystery_202108', 'Olhos Ardentes', 'eyewear', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('eyewear_mystery_202201', 'Máscara do Folião da Meia-Noite', 'eyewear', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('eyewear_mystery_202202', 'Olhos Turquesa com Bochechas Coradas', 'eyewear', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('eyewear_mystery_202208', 'Olhos Reluzentes', 'eyewear', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('eyewear_mystery_202303', 'Olhos Sonhadores', 'eyewear', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('eyewear_mystery_202308', 'Olhos Sonolentos', 'eyewear', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('eyewear_mystery_202312', 'Olhos Azuis Invernais', 'eyewear', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('eyewear_mystery_202406', 'Máscara do Bucaneiro Fantasma', 'eyewear', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('eyewear_mystery_202503', 'Olhos do Lendário Super Guerreiro Jade', 'eyewear', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('eyewear_mystery_202510', 'Olhos de Fantasma Planadores', 'eyewear', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('eyewear_mystery_202606', 'Holiday Shades', 'eyewear', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('eyewear_mystery_301404', 'Óculos de Proteção', 'eyewear', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('eyewear_mystery_301405', 'Monóculo', 'eyewear', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('eyewear_mystery_301703', 'Máscara do Pavão Mascarado', 'eyewear', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('eyewear_mystery_202204A', 'Rosto Virtual', 'eyewear', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('eyewear_mystery_202204B', 'Rosto Virtual', 'eyewear', 'cosmetic', false, 25, 0, 0, 0, 0, 'common', false),
  ('eyewear_armoire_plagueDoctorMask', 'Máscara de Médico da Peste', 'eyewear', 'cosmetic', false, 100, 0, 5, 5, 0, 'uncommon', false),
  ('eyewear_armoire_goofyGlasses', 'Óculos de Pateta', 'eyewear', 'cosmetic', false, 100, 0, 0, 0, 10, 'uncommon', false),
  ('eyewear_armoire_clownsNose', 'Nariz de Palhaço', 'eyewear', 'cosmetic', false, 100, 0, 5, 0, 0, 'common', false),
  ('eyewear_armoire_tragedyMask', 'Máscara da Tragédia', 'eyewear', 'cosmetic', false, 100, 0, 10, 0, 0, 'uncommon', false),
  ('eyewear_armoire_comedyMask', 'Máscara da Comédia', 'eyewear', 'cosmetic', false, 100, 0, 0, 10, 0, 'uncommon', false),
  ('eyewear_armoire_jewelersEyeLoupe', 'Lupa de Joalheiro', 'eyewear', 'cosmetic', false, 100, 0, 0, 0, 10, 'uncommon', false),
  ('eyewear_armoire_roseColoredGlasses', 'Óculos Cor-de-Rosa', 'eyewear', 'cosmetic', false, 100, 0, 0, 0, 8, 'uncommon', false),
  ('eyewear_armoire_secretsShades', 'Secrets Shades', 'eyewear', 'cosmetic', false, 100, 0, 5, 0, 5, 'uncommon', false)
on conflict (id) do update set name = excluded.name, slot = excluded.slot, hero_class = excluded.hero_class, two_handed = excluded.two_handed, price = excluded.price, str = excluded.str, int = excluded.int, con = excluded.con, per = excluded.per, rarity = excluded.rarity, drop_only = excluded.drop_only;

create table if not exists public.game_pet_catalog (
  id text primary key,
  name text not null
);

insert into public.game_pet_catalog (id, name) values
  ('Cactus-Base', 'Cacto (Base)'),
  ('Cactus-CottonCandyBlue', 'Cacto Azul Algodão-Doce'),
  ('Cactus-Red', 'Cacto Escarlate'),
  ('Cactus-Skeleton', 'Cacto Esqueleto'),
  ('Cactus-CottonCandyPink', 'Cacto Rosa Algodão-Doce'),
  ('Cactus-Zombie', 'Cacto Zombie'),
  ('Cactus-White', 'Cacto das Neves'),
  ('Cactus-Shade', 'Cacto das Trevas'),
  ('Cactus-Golden', 'Cacto de Ouro'),
  ('Cactus-Desert', 'Cacto do Deserto'),
  ('Dragon-Base', 'Dragão (Base)'),
  ('Dragon-CottonCandyBlue', 'Dragão Azul Algodão-Doce'),
  ('Dragon-Red', 'Dragão Escarlate'),
  ('Dragon-Skeleton', 'Dragão Esqueleto'),
  ('Dragon-CottonCandyPink', 'Dragão Rosa Algodão-Doce'),
  ('Dragon-Zombie', 'Dragão Zombie'),
  ('Dragon-White', 'Dragão das Neves'),
  ('Dragon-Shade', 'Dragão das Trevas'),
  ('Dragon-Golden', 'Dragão de Ouro'),
  ('Dragon-Desert', 'Dragão do Deserto'),
  ('LionCub-Base', 'Leão Bebé (Base)'),
  ('LionCub-CottonCandyBlue', 'Leão Bebé Azul Algodão-Doce'),
  ('LionCub-Red', 'Leão Bebé Escarlate'),
  ('LionCub-Skeleton', 'Leão Bebé Esqueleto'),
  ('LionCub-CottonCandyPink', 'Leão Bebé Rosa Algodão-Doce'),
  ('LionCub-Zombie', 'Leão Bebé Zombie'),
  ('LionCub-White', 'Leão Bebé das Neves'),
  ('LionCub-Shade', 'Leão Bebé das Trevas'),
  ('LionCub-Golden', 'Leão Bebé de Ouro'),
  ('LionCub-Desert', 'Leão Bebé do Deserto'),
  ('Wolf-Base', 'Lobo (Base)'),
  ('Wolf-CottonCandyBlue', 'Lobo Azul Algodão-Doce'),
  ('Wolf-Red', 'Lobo Escarlate'),
  ('Wolf-Skeleton', 'Lobo Esqueleto'),
  ('Wolf-CottonCandyPink', 'Lobo Rosa Algodão-Doce'),
  ('Wolf-Zombie', 'Lobo Zombie'),
  ('Wolf-White', 'Lobo das Neves'),
  ('Wolf-Shade', 'Lobo das Trevas'),
  ('Wolf-Golden', 'Lobo de Ouro'),
  ('Wolf-Desert', 'Lobo do Deserto'),
  ('PandaCub-Base', 'Panda Bebé (Base)'),
  ('PandaCub-CottonCandyBlue', 'Panda Bebé Azul Algodão-Doce'),
  ('PandaCub-Red', 'Panda Bebé Escarlate'),
  ('PandaCub-Skeleton', 'Panda Bebé Esqueleto'),
  ('PandaCub-CottonCandyPink', 'Panda Bebé Rosa Algodão-Doce'),
  ('PandaCub-Zombie', 'Panda Bebé Zombie'),
  ('PandaCub-White', 'Panda Bebé das Neves'),
  ('PandaCub-Shade', 'Panda Bebé das Trevas'),
  ('PandaCub-Golden', 'Panda Bebé de Ouro'),
  ('PandaCub-Desert', 'Panda Bebé do Deserto'),
  ('FlyingPig-Base', 'Porco Voador (Base)'),
  ('FlyingPig-CottonCandyBlue', 'Porco Voador Azul Algodão-Doce'),
  ('FlyingPig-Red', 'Porco Voador Escarlate'),
  ('FlyingPig-Skeleton', 'Porco Voador Esqueleto'),
  ('FlyingPig-CottonCandyPink', 'Porco Voador Rosa Algodão-Doce'),
  ('FlyingPig-Zombie', 'Porco Voador Zombie'),
  ('FlyingPig-White', 'Porco Voador das Neves'),
  ('FlyingPig-Shade', 'Porco Voador das Trevas'),
  ('FlyingPig-Golden', 'Porco Voador de Ouro'),
  ('FlyingPig-Desert', 'Porco Voador do Deserto'),
  ('Fox-Base', 'Raposa (Base)'),
  ('Fox-CottonCandyBlue', 'Raposa Azul Algodão-Doce'),
  ('Fox-Red', 'Raposa Escarlate'),
  ('Fox-Skeleton', 'Raposa Esqueleto'),
  ('Fox-CottonCandyPink', 'Raposa Rosa Algodão-Doce'),
  ('Fox-Zombie', 'Raposa Zombie'),
  ('Fox-White', 'Raposa das Neves'),
  ('Fox-Shade', 'Raposa das Trevas'),
  ('Fox-Golden', 'Raposa de Ouro'),
  ('Fox-Desert', 'Raposa do Deserto'),
  ('TigerCub-Base', 'Tigre Bebé (Base)'),
  ('TigerCub-CottonCandyBlue', 'Tigre Bebé Azul Algodão-Doce'),
  ('TigerCub-Red', 'Tigre Bebé Escarlate'),
  ('TigerCub-Skeleton', 'Tigre Bebé Esqueleto'),
  ('TigerCub-CottonCandyPink', 'Tigre Bebé Rosa Algodão-Doce'),
  ('TigerCub-Zombie', 'Tigre Bebé Zombie'),
  ('TigerCub-White', 'Tigre Bebé das Neves'),
  ('TigerCub-Shade', 'Tigre Bebé das Trevas'),
  ('TigerCub-Golden', 'Tigre Bebé de Ouro'),
  ('TigerCub-Desert', 'Tigre Bebé do Deserto'),
  ('BearCub-Base', 'Urso Bebé (Base)'),
  ('BearCub-CottonCandyBlue', 'Urso Bebé Azul Algodão-Doce'),
  ('BearCub-Red', 'Urso Bebé Escarlate'),
  ('BearCub-Skeleton', 'Urso Bebé Esqueleto'),
  ('BearCub-CottonCandyPink', 'Urso Bebé Rosa Algodão-Doce'),
  ('BearCub-Zombie', 'Urso Bebé Zombie'),
  ('BearCub-White', 'Urso Bebé das Neves'),
  ('BearCub-Shade', 'Urso Bebé das Trevas'),
  ('BearCub-Golden', 'Urso Bebé de Ouro'),
  ('BearCub-Desert', 'Urso Bebé do Deserto'),
  ('Alpaca-Base', 'Alpaca (Base)'),
  ('Alpaca-CottonCandyBlue', 'Alpaca Azul Algodão-Doce'),
  ('Alpaca-Red', 'Alpaca Escarlate'),
  ('Alpaca-Skeleton', 'Alpaca Esqueleto'),
  ('Alpaca-CottonCandyPink', 'Alpaca Rosa Algodão-Doce'),
  ('Alpaca-Zombie', 'Alpaca Zombie'),
  ('Alpaca-White', 'Alpaca das Neves'),
  ('Alpaca-Shade', 'Alpaca das Trevas'),
  ('Alpaca-Golden', 'Alpaca de Ouro'),
  ('Alpaca-Desert', 'Alpaca do Deserto'),
  ('Spider-Base', 'Aranha (Base)'),
  ('Spider-CottonCandyBlue', 'Aranha Azul Algodão-Doce'),
  ('Spider-Red', 'Aranha Escarlate'),
  ('Spider-Skeleton', 'Aranha Esqueleto'),
  ('Spider-CottonCandyPink', 'Aranha Rosa Algodão-Doce'),
  ('Spider-Zombie', 'Aranha Zombie'),
  ('Spider-White', 'Aranha das Neves'),
  ('Spider-Shade', 'Aranha das Trevas'),
  ('Spider-Golden', 'Aranha de Ouro'),
  ('Spider-Desert', 'Aranha do Deserto'),
  ('Axolotl-Base', 'Axolote (Base)'),
  ('Axolotl-CottonCandyBlue', 'Axolote Azul Algodão-Doce'),
  ('Axolotl-Red', 'Axolote Escarlate'),
  ('Axolotl-Skeleton', 'Axolote Esqueleto'),
  ('Axolotl-CottonCandyPink', 'Axolote Rosa Algodão-Doce'),
  ('Axolotl-Zombie', 'Axolote Zombie'),
  ('Axolotl-White', 'Axolote das Neves'),
  ('Axolotl-Shade', 'Axolote das Trevas'),
  ('Axolotl-Golden', 'Axolote de Ouro'),
  ('Axolotl-Desert', 'Axolote do Deserto'),
  ('Whale-Base', 'Baleia (Base)'),
  ('Whale-CottonCandyBlue', 'Baleia Azul Algodão-Doce'),
  ('Whale-Red', 'Baleia Escarlate'),
  ('Whale-Skeleton', 'Baleia Esqueleto'),
  ('Whale-CottonCandyPink', 'Baleia Rosa Algodão-Doce'),
  ('Whale-Zombie', 'Baleia Zombie'),
  ('Whale-White', 'Baleia das Neves'),
  ('Whale-Shade', 'Baleia das Trevas'),
  ('Whale-Golden', 'Baleia de Ouro'),
  ('Whale-Desert', 'Baleia do Deserto'),
  ('Beetle-Base', 'Besouro (Base)'),
  ('Beetle-CottonCandyBlue', 'Besouro Azul Algodão-Doce'),
  ('Beetle-Red', 'Besouro Escarlate'),
  ('Beetle-Skeleton', 'Besouro Esqueleto'),
  ('Beetle-CottonCandyPink', 'Besouro Rosa Algodão-Doce'),
  ('Beetle-Zombie', 'Besouro Zombie'),
  ('Beetle-White', 'Besouro das Neves'),
  ('Beetle-Shade', 'Besouro das Trevas'),
  ('Beetle-Golden', 'Besouro de Ouro'),
  ('Beetle-Desert', 'Besouro do Deserto'),
  ('Dog-Base', 'Cachorro (Base)'),
  ('Dog-CottonCandyBlue', 'Cachorro Azul Algodão-Doce'),
  ('Dog-Red', 'Cachorro Escarlate'),
  ('Dog-Skeleton', 'Cachorro Esqueleto'),
  ('Dog-CottonCandyPink', 'Cachorro Rosa Algodão-Doce'),
  ('Dog-Zombie', 'Cachorro Zombie'),
  ('Dog-White', 'Cachorro das Neves'),
  ('Dog-Shade', 'Cachorro das Trevas'),
  ('Dog-Golden', 'Cachorro de Ouro'),
  ('Dog-Desert', 'Cachorro do Deserto'),
  ('Chameleon-Base', 'Camaleão (Base)'),
  ('Chameleon-CottonCandyBlue', 'Camaleão Azul Algodão-Doce'),
  ('Chameleon-Red', 'Camaleão Escarlate'),
  ('Chameleon-Skeleton', 'Camaleão Esqueleto'),
  ('Chameleon-CottonCandyPink', 'Camaleão Rosa Algodão-Doce'),
  ('Chameleon-Zombie', 'Camaleão Zombie'),
  ('Chameleon-White', 'Camaleão das Neves'),
  ('Chameleon-Shade', 'Camaleão das Trevas'),
  ('Chameleon-Golden', 'Camaleão de Ouro'),
  ('Chameleon-Desert', 'Camaleão do Deserto'),
  ('Kangaroo-Base', 'Canguru (Base)'),
  ('Kangaroo-CottonCandyBlue', 'Canguru Azul Algodão-Doce'),
  ('Kangaroo-Red', 'Canguru Escarlate'),
  ('Kangaroo-Skeleton', 'Canguru Esqueleto'),
  ('Kangaroo-CottonCandyPink', 'Canguru Rosa Algodão-Doce'),
  ('Kangaroo-Zombie', 'Canguru Zombie'),
  ('Kangaroo-White', 'Canguru das Neves'),
  ('Kangaroo-Shade', 'Canguru das Trevas'),
  ('Kangaroo-Golden', 'Canguru de Ouro'),
  ('Kangaroo-Desert', 'Canguru do Deserto'),
  ('Snail-Base', 'Caracol (Base)'),
  ('Snail-CottonCandyBlue', 'Caracol Azul Algodão-Doce'),
  ('Snail-Red', 'Caracol Escarlate'),
  ('Snail-Skeleton', 'Caracol Esqueleto'),
  ('Snail-CottonCandyPink', 'Caracol Rosa Algodão-Doce'),
  ('Snail-Zombie', 'Caracol Zombie'),
  ('Snail-White', 'Caracol das Neves'),
  ('Snail-Shade', 'Caracol das Trevas'),
  ('Snail-Golden', 'Caracol de Ouro'),
  ('Snail-Desert', 'Caracol do Deserto'),
  ('Crab-Base', 'Caranguejo (Base)'),
  ('Crab-CottonCandyBlue', 'Caranguejo Azul Algodão-Doce'),
  ('Crab-Red', 'Caranguejo Escarlate'),
  ('Crab-Skeleton', 'Caranguejo Esqueleto'),
  ('Crab-CottonCandyPink', 'Caranguejo Rosa Algodão-Doce'),
  ('Crab-Zombie', 'Caranguejo Zombie'),
  ('Crab-White', 'Caranguejo das Neves'),
  ('Crab-Shade', 'Caranguejo das Trevas'),
  ('Crab-Golden', 'Caranguejo de Ouro'),
  ('Crab-Desert', 'Caranguejo do Deserto'),
  ('Horse-Base', 'Cavalo (Base)'),
  ('Horse-CottonCandyBlue', 'Cavalo Azul Algodão-Doce'),
  ('Horse-Red', 'Cavalo Escarlate'),
  ('Horse-Skeleton', 'Cavalo Esqueleto'),
  ('Horse-CottonCandyPink', 'Cavalo Rosa Algodão-Doce'),
  ('Horse-Zombie', 'Cavalo Zombie'),
  ('Horse-White', 'Cavalo das Neves'),
  ('Horse-Shade', 'Cavalo das Trevas'),
  ('Horse-Golden', 'Cavalo de Ouro'),
  ('Horse-Desert', 'Cavalo do Deserto')
on conflict (id) do update set name = excluded.name;

insert into public.game_pet_catalog (id, name) values
  ('Seahorse-Base', 'Cavalo-Marinho (Base)'),
  ('Seahorse-CottonCandyBlue', 'Cavalo-Marinho Azul Algodão-Doce'),
  ('Seahorse-Red', 'Cavalo-Marinho Escarlate'),
  ('Seahorse-Skeleton', 'Cavalo-Marinho Esqueleto'),
  ('Seahorse-CottonCandyPink', 'Cavalo-Marinho Rosa Algodão-Doce'),
  ('Seahorse-Zombie', 'Cavalo-Marinho Zombie'),
  ('Seahorse-White', 'Cavalo-Marinho das Neves'),
  ('Seahorse-Shade', 'Cavalo-Marinho das Trevas'),
  ('Seahorse-Golden', 'Cavalo-Marinho de Ouro'),
  ('Seahorse-Desert', 'Cavalo-Marinho do Deserto'),
  ('Cheetah-Base', 'Chita (Base)'),
  ('Cheetah-CottonCandyBlue', 'Chita Azul Algodão-Doce'),
  ('Cheetah-Red', 'Chita Escarlate'),
  ('Cheetah-Skeleton', 'Chita Esqueleto'),
  ('Cheetah-CottonCandyPink', 'Chita Rosa Algodão-Doce'),
  ('Cheetah-Zombie', 'Chita Zombie'),
  ('Cheetah-White', 'Chita das Neves'),
  ('Cheetah-Shade', 'Chita das Trevas'),
  ('Cheetah-Golden', 'Chita de Ouro'),
  ('Cheetah-Desert', 'Chita do Deserto'),
  ('Snake-Base', 'Cobra (Base)'),
  ('Snake-CottonCandyBlue', 'Cobra Azul Algodão-Doce'),
  ('Snake-Red', 'Cobra Escarlate'),
  ('Snake-Skeleton', 'Cobra Esqueleto'),
  ('Snake-CottonCandyPink', 'Cobra Rosa Algodão-Doce'),
  ('Snake-Zombie', 'Cobra Zombie'),
  ('Snake-White', 'Cobra das Neves'),
  ('Snake-Shade', 'Cobra das Trevas'),
  ('Snake-Golden', 'Cobra de Ouro'),
  ('Snake-Desert', 'Cobra do Deserto'),
  ('Bunny-Base', 'Coelhinho (Base)'),
  ('Bunny-CottonCandyBlue', 'Coelhinho Azul Algodão-Doce'),
  ('Bunny-Red', 'Coelhinho Escarlate'),
  ('Bunny-Skeleton', 'Coelhinho Esqueleto'),
  ('Bunny-CottonCandyPink', 'Coelhinho Rosa Algodão-Doce'),
  ('Bunny-Zombie', 'Coelhinho Zombie'),
  ('Bunny-White', 'Coelhinho das Neves'),
  ('Bunny-Shade', 'Coelhinho das Trevas'),
  ('Bunny-Golden', 'Coelhinho de Ouro'),
  ('Bunny-Desert', 'Coelhinho do Deserto'),
  ('Owl-Base', 'Coruja (Base)'),
  ('Owl-CottonCandyBlue', 'Coruja Azul Algodão-Doce'),
  ('Owl-Red', 'Coruja Escarlate'),
  ('Owl-Skeleton', 'Coruja Esqueleto'),
  ('Owl-CottonCandyPink', 'Coruja Rosa Algodão-Doce'),
  ('Owl-Zombie', 'Coruja Zombie'),
  ('Owl-White', 'Coruja das Neves'),
  ('Owl-Shade', 'Coruja das Trevas'),
  ('Owl-Golden', 'Coruja de Ouro'),
  ('Owl-Desert', 'Coruja do Deserto'),
  ('Squirrel-Base', 'Esquilo (Base)'),
  ('Squirrel-CottonCandyBlue', 'Esquilo Azul Algodão-Doce'),
  ('Squirrel-Red', 'Esquilo Escarlate'),
  ('Squirrel-Skeleton', 'Esquilo Esqueleto'),
  ('Squirrel-CottonCandyPink', 'Esquilo Rosa Algodão-Doce'),
  ('Squirrel-Zombie', 'Esquilo Zombie'),
  ('Squirrel-White', 'Esquilo das Neves'),
  ('Squirrel-Shade', 'Esquilo das Trevas'),
  ('Squirrel-Golden', 'Esquilo de Ouro'),
  ('Squirrel-Desert', 'Esquilo do Deserto'),
  ('Falcon-Base', 'Falcão (Base)'),
  ('Falcon-CottonCandyBlue', 'Falcão Azul Algodão-Doce'),
  ('Falcon-Red', 'Falcão Escarlate'),
  ('Falcon-Skeleton', 'Falcão Esqueleto'),
  ('Falcon-CottonCandyPink', 'Falcão Rosa Algodão-Doce'),
  ('Falcon-Zombie', 'Falcão Zombie'),
  ('Falcon-White', 'Falcão das Neves'),
  ('Falcon-Shade', 'Falcão das Trevas'),
  ('Falcon-Golden', 'Falcão de Ouro'),
  ('Falcon-Desert', 'Falcão do Deserto'),
  ('Yarn-Base', 'Fio de Lã (Base)'),
  ('Yarn-CottonCandyBlue', 'Fio de Lã Azul Algodão-Doce'),
  ('Yarn-Red', 'Fio de Lã Escarlate'),
  ('Yarn-Skeleton', 'Fio de Lã Esqueleto'),
  ('Yarn-CottonCandyPink', 'Fio de Lã Rosa Algodão-Doce'),
  ('Yarn-Zombie', 'Fio de Lã Zombie'),
  ('Yarn-White', 'Fio de Lã das Neves'),
  ('Yarn-Shade', 'Fio de Lã das Trevas'),
  ('Yarn-Golden', 'Fio de Lã de Ouro'),
  ('Yarn-Desert', 'Fio de Lã do Deserto'),
  ('Ferret-Base', 'Furão (Base)'),
  ('Ferret-CottonCandyBlue', 'Furão Azul Algodão-Doce'),
  ('Ferret-Red', 'Furão Escarlate'),
  ('Ferret-Skeleton', 'Furão Esqueleto'),
  ('Ferret-CottonCandyPink', 'Furão Rosa Algodão-Doce'),
  ('Ferret-Zombie', 'Furão Zombie'),
  ('Ferret-White', 'Furão das Neves'),
  ('Ferret-Shade', 'Furão das Trevas'),
  ('Ferret-Golden', 'Furão de Ouro'),
  ('Ferret-Desert', 'Furão do Deserto'),
  ('Rooster-Base', 'Galo (Base)'),
  ('Rooster-CottonCandyBlue', 'Galo Azul Algodão-Doce'),
  ('Rooster-Red', 'Galo Escarlate'),
  ('Rooster-Skeleton', 'Galo Esqueleto'),
  ('Rooster-CottonCandyPink', 'Galo Rosa Algodão-Doce'),
  ('Rooster-Zombie', 'Galo Zombie'),
  ('Rooster-White', 'Galo das Neves'),
  ('Rooster-Shade', 'Galo das Trevas'),
  ('Rooster-Golden', 'Galo de Ouro'),
  ('Rooster-Desert', 'Galo do Deserto'),
  ('Cat-Base', 'Gatinho (Base)'),
  ('Cat-CottonCandyBlue', 'Gatinho Azul Algodão-Doce'),
  ('Cat-Red', 'Gatinho Escarlate'),
  ('Cat-Skeleton', 'Gatinho Esqueleto'),
  ('Cat-CottonCandyPink', 'Gatinho Rosa Algodão-Doce'),
  ('Cat-Zombie', 'Gatinho Zombie'),
  ('Cat-White', 'Gatinho das Neves'),
  ('Cat-Shade', 'Gatinho das Trevas'),
  ('Cat-Golden', 'Gatinho de Ouro'),
  ('Cat-Desert', 'Gatinho do Deserto'),
  ('Giraffe-Base', 'Girafa (Base)'),
  ('Giraffe-CottonCandyBlue', 'Girafa Azul Algodão-Doce'),
  ('Giraffe-Red', 'Girafa Escarlate'),
  ('Giraffe-Skeleton', 'Girafa Esqueleto'),
  ('Giraffe-CottonCandyPink', 'Girafa Rosa Algodão-Doce'),
  ('Giraffe-Zombie', 'Girafa Zombie'),
  ('Giraffe-White', 'Girafa das Neves'),
  ('Giraffe-Shade', 'Girafa das Trevas'),
  ('Giraffe-Golden', 'Girafa de Ouro'),
  ('Giraffe-Desert', 'Girafa do Deserto'),
  ('Dolphin-Base', 'Golfinho (Base)'),
  ('Dolphin-CottonCandyBlue', 'Golfinho Azul Algodão-Doce'),
  ('Dolphin-Red', 'Golfinho Escarlate'),
  ('Dolphin-Skeleton', 'Golfinho Esqueleto'),
  ('Dolphin-CottonCandyPink', 'Golfinho Rosa Algodão-Doce'),
  ('Dolphin-Zombie', 'Golfinho Zombie'),
  ('Dolphin-White', 'Golfinho das Neves'),
  ('Dolphin-Shade', 'Golfinho das Trevas'),
  ('Dolphin-Golden', 'Golfinho de Ouro'),
  ('Dolphin-Desert', 'Golfinho do Deserto'),
  ('Slime-Base', 'Gosma de Marshmallow (Base)'),
  ('Slime-CottonCandyBlue', 'Gosma de Marshmallow Azul Algodão-Doce'),
  ('Slime-Red', 'Gosma de Marshmallow Escarlate'),
  ('Slime-Skeleton', 'Gosma de Marshmallow Esqueleto'),
  ('Slime-CottonCandyPink', 'Gosma de Marshmallow Rosa Algodão-Doce'),
  ('Slime-Zombie', 'Gosma de Marshmallow Zombie'),
  ('Slime-White', 'Gosma de Marshmallow das Neves'),
  ('Slime-Shade', 'Gosma de Marshmallow das Trevas'),
  ('Slime-Golden', 'Gosma de Marshmallow de Ouro'),
  ('Slime-Desert', 'Gosma de Marshmallow do Deserto'),
  ('Gryphon-Base', 'Grifo (Base)'),
  ('Gryphon-CottonCandyBlue', 'Grifo Azul Algodão-Doce'),
  ('Gryphon-Red', 'Grifo Escarlate'),
  ('Gryphon-Skeleton', 'Grifo Esqueleto'),
  ('Gryphon-CottonCandyPink', 'Grifo Rosa Algodão-Doce'),
  ('Gryphon-Zombie', 'Grifo Zombie'),
  ('Gryphon-White', 'Grifo das Neves'),
  ('Gryphon-Shade', 'Grifo das Trevas'),
  ('Gryphon-Golden', 'Grifo de Ouro'),
  ('Gryphon-Desert', 'Grifo do Deserto'),
  ('Raccoon-Base', 'Guaxinim (Base)'),
  ('Raccoon-CottonCandyBlue', 'Guaxinim Azul Algodão-Doce'),
  ('Raccoon-Red', 'Guaxinim Escarlate'),
  ('Raccoon-Skeleton', 'Guaxinim Esqueleto'),
  ('Raccoon-CottonCandyPink', 'Guaxinim Rosa Algodão-Doce'),
  ('Raccoon-Zombie', 'Guaxinim Zombie'),
  ('Raccoon-White', 'Guaxinim das Neves'),
  ('Raccoon-Shade', 'Guaxinim das Trevas'),
  ('Raccoon-Golden', 'Guaxinim de Ouro'),
  ('Raccoon-Desert', 'Guaxinim do Deserto'),
  ('Hippo-Base', 'Hipopótamo (Base)'),
  ('Hippo-CottonCandyBlue', 'Hipopótamo Azul Algodão-Doce'),
  ('Hippo-Red', 'Hipopótamo Escarlate'),
  ('Hippo-Skeleton', 'Hipopótamo Esqueleto'),
  ('Hippo-CottonCandyPink', 'Hipopótamo Rosa Algodão-Doce'),
  ('Hippo-Zombie', 'Hipopótamo Zombie'),
  ('Hippo-White', 'Hipopótamo das Neves'),
  ('Hippo-Shade', 'Hipopótamo das Trevas'),
  ('Hippo-Golden', 'Hipopótamo de Ouro'),
  ('Hippo-Desert', 'Hipopótamo do Deserto'),
  ('Alligator-Base', 'Jacaré (Base)'),
  ('Alligator-CottonCandyBlue', 'Jacaré Azul Algodão-Doce'),
  ('Alligator-Red', 'Jacaré Escarlate'),
  ('Alligator-Skeleton', 'Jacaré Esqueleto'),
  ('Alligator-CottonCandyPink', 'Jacaré Rosa Algodão-Doce'),
  ('Alligator-Zombie', 'Jacaré Zombie'),
  ('Alligator-White', 'Jacaré das Neves'),
  ('Alligator-Shade', 'Jacaré das Trevas'),
  ('Alligator-Golden', 'Jacaré de Ouro'),
  ('Alligator-Desert', 'Jacaré do Deserto'),
  ('Butterfly-Base', 'Lagarta (Base)'),
  ('Butterfly-CottonCandyBlue', 'Lagarta Azul Algodão-Doce'),
  ('Butterfly-Red', 'Lagarta Escarlate'),
  ('Butterfly-Skeleton', 'Lagarta Esqueleto'),
  ('Butterfly-CottonCandyPink', 'Lagarta Rosa Algodão-Doce'),
  ('Butterfly-Zombie', 'Lagarta Zombie'),
  ('Butterfly-White', 'Lagarta das Neves'),
  ('Butterfly-Shade', 'Lagarta das Trevas'),
  ('Butterfly-Golden', 'Lagarta de Ouro'),
  ('Butterfly-Desert', 'Lagarta do Deserto'),
  ('Otter-Base', 'Lontra (Base)'),
  ('Otter-CottonCandyBlue', 'Lontra Azul Algodão-Doce'),
  ('Otter-Red', 'Lontra Escarlate'),
  ('Otter-Skeleton', 'Lontra Esqueleto'),
  ('Otter-CottonCandyPink', 'Lontra Rosa Algodão-Doce'),
  ('Otter-Zombie', 'Lontra Zombie'),
  ('Otter-White', 'Lontra das Neves'),
  ('Otter-Shade', 'Lontra das Trevas'),
  ('Otter-Golden', 'Lontra de Ouro'),
  ('Otter-Desert', 'Lontra do Deserto')
on conflict (id) do update set name = excluded.name;

insert into public.game_pet_catalog (id, name) values
  ('Cuttlefish-Base', 'Lula (Base)'),
  ('Cuttlefish-CottonCandyBlue', 'Lula Azul Algodão-Doce'),
  ('Cuttlefish-Red', 'Lula Escarlate'),
  ('Cuttlefish-Skeleton', 'Lula Esqueleto'),
  ('Cuttlefish-CottonCandyPink', 'Lula Rosa Algodão-Doce'),
  ('Cuttlefish-Zombie', 'Lula Zombie'),
  ('Cuttlefish-White', 'Lula das Neves'),
  ('Cuttlefish-Shade', 'Lula das Trevas'),
  ('Cuttlefish-Golden', 'Lula de Ouro'),
  ('Cuttlefish-Desert', 'Lula do Deserto'),
  ('Monkey-Base', 'Macaco (Base)'),
  ('Monkey-CottonCandyBlue', 'Macaco Azul Algodão-Doce'),
  ('Monkey-Red', 'Macaco Escarlate'),
  ('Monkey-Skeleton', 'Macaco Esqueleto'),
  ('Monkey-CottonCandyPink', 'Macaco Rosa Algodão-Doce'),
  ('Monkey-Zombie', 'Macaco Zombie'),
  ('Monkey-White', 'Macaco das Neves'),
  ('Monkey-Shade', 'Macaco das Trevas'),
  ('Monkey-Golden', 'Macaco de Ouro'),
  ('Monkey-Desert', 'Macaco do Deserto'),
  ('Nudibranch-Base', 'Nudibrânquio (Base)'),
  ('Nudibranch-CottonCandyBlue', 'Nudibrânquio Azul Algodão-Doce'),
  ('Nudibranch-Red', 'Nudibrânquio Escarlate'),
  ('Nudibranch-Skeleton', 'Nudibrânquio Esqueleto'),
  ('Nudibranch-CottonCandyPink', 'Nudibrânquio Rosa Algodão-Doce'),
  ('Nudibranch-Zombie', 'Nudibrânquio Zombie'),
  ('Nudibranch-White', 'Nudibrânquio das Neves'),
  ('Nudibranch-Shade', 'Nudibrânquio das Trevas'),
  ('Nudibranch-Golden', 'Nudibrânquio de Ouro'),
  ('Nudibranch-Desert', 'Nudibrânquio do Deserto'),
  ('Platypus-Base', 'Ornitorrinco (Base)'),
  ('Platypus-CottonCandyBlue', 'Ornitorrinco Azul Algodão-Doce'),
  ('Platypus-Red', 'Ornitorrinco Escarlate'),
  ('Platypus-Skeleton', 'Ornitorrinco Esqueleto'),
  ('Platypus-CottonCandyPink', 'Ornitorrinco Rosa Algodão-Doce'),
  ('Platypus-Zombie', 'Ornitorrinco Zombie'),
  ('Platypus-White', 'Ornitorrinco das Neves'),
  ('Platypus-Shade', 'Ornitorrinco das Trevas'),
  ('Platypus-Golden', 'Ornitorrinco de Ouro'),
  ('Platypus-Desert', 'Ornitorrinco do Deserto'),
  ('Hedgehog-Base', 'Ouriço-Cacheiro (Base)'),
  ('Hedgehog-CottonCandyBlue', 'Ouriço-Cacheiro Azul Algodão-Doce'),
  ('Hedgehog-Red', 'Ouriço-Cacheiro Escarlate'),
  ('Hedgehog-Skeleton', 'Ouriço-Cacheiro Esqueleto'),
  ('Hedgehog-CottonCandyPink', 'Ouriço-Cacheiro Rosa Algodão-Doce'),
  ('Hedgehog-Zombie', 'Ouriço-Cacheiro Zombie'),
  ('Hedgehog-White', 'Ouriço-Cacheiro das Neves'),
  ('Hedgehog-Shade', 'Ouriço-Cacheiro das Trevas'),
  ('Hedgehog-Golden', 'Ouriço-Cacheiro de Ouro'),
  ('Hedgehog-Desert', 'Ouriço-Cacheiro do Deserto'),
  ('Sheep-Base', 'Ovelha (Base)'),
  ('Sheep-CottonCandyBlue', 'Ovelha Azul Algodão-Doce'),
  ('Sheep-Red', 'Ovelha Escarlate'),
  ('Sheep-Skeleton', 'Ovelha Esqueleto'),
  ('Sheep-CottonCandyPink', 'Ovelha Rosa Algodão-Doce'),
  ('Sheep-Zombie', 'Ovelha Zombie'),
  ('Sheep-White', 'Ovelha das Neves'),
  ('Sheep-Shade', 'Ovelha das Trevas'),
  ('Sheep-Golden', 'Ovelha de Ouro'),
  ('Sheep-Desert', 'Ovelha do Deserto'),
  ('Egg-Base', 'Ovo (Base)'),
  ('Egg-CottonCandyBlue', 'Ovo Azul Algodão-Doce'),
  ('Egg-Red', 'Ovo Escarlate'),
  ('Egg-Skeleton', 'Ovo Esqueleto'),
  ('Egg-CottonCandyPink', 'Ovo Rosa Algodão-Doce'),
  ('Egg-Zombie', 'Ovo Zombie'),
  ('Egg-White', 'Ovo das Neves'),
  ('Egg-Shade', 'Ovo das Trevas'),
  ('Egg-Golden', 'Ovo de Ouro'),
  ('Egg-Desert', 'Ovo do Deserto'),
  ('Parrot-Base', 'Papagaio (Base)'),
  ('Parrot-CottonCandyBlue', 'Papagaio Azul Algodão-Doce'),
  ('Parrot-Red', 'Papagaio Escarlate'),
  ('Parrot-Skeleton', 'Papagaio Esqueleto'),
  ('Parrot-CottonCandyPink', 'Papagaio Rosa Algodão-Doce'),
  ('Parrot-Zombie', 'Papagaio Zombie'),
  ('Parrot-White', 'Papagaio das Neves'),
  ('Parrot-Shade', 'Papagaio das Trevas'),
  ('Parrot-Golden', 'Papagaio de Ouro'),
  ('Parrot-Desert', 'Papagaio do Deserto'),
  ('Peacock-Base', 'Pavão (Base)'),
  ('Peacock-CottonCandyBlue', 'Pavão Azul Algodão-Doce'),
  ('Peacock-Red', 'Pavão Escarlate'),
  ('Peacock-Skeleton', 'Pavão Esqueleto'),
  ('Peacock-CottonCandyPink', 'Pavão Rosa Algodão-Doce'),
  ('Peacock-Zombie', 'Pavão Zombie'),
  ('Peacock-White', 'Pavão das Neves'),
  ('Peacock-Shade', 'Pavão das Trevas'),
  ('Peacock-Golden', 'Pavão de Ouro'),
  ('Peacock-Desert', 'Pavão do Deserto'),
  ('Rock-Base', 'Pedra (Base)'),
  ('Rock-CottonCandyBlue', 'Pedra Azul Algodão-Doce'),
  ('Rock-Red', 'Pedra Escarlate'),
  ('Rock-Skeleton', 'Pedra Esqueleto'),
  ('Rock-CottonCandyPink', 'Pedra Rosa Algodão-Doce'),
  ('Rock-Zombie', 'Pedra Zombie'),
  ('Rock-White', 'Pedra das Neves'),
  ('Rock-Shade', 'Pedra das Trevas'),
  ('Rock-Golden', 'Pedra de Ouro'),
  ('Rock-Desert', 'Pedra do Deserto'),
  ('Penguin-Base', 'Pinguim (Base)'),
  ('Penguin-CottonCandyBlue', 'Pinguim Azul Algodão-Doce'),
  ('Penguin-Red', 'Pinguim Escarlate'),
  ('Penguin-Skeleton', 'Pinguim Esqueleto'),
  ('Penguin-CottonCandyPink', 'Pinguim Rosa Algodão-Doce'),
  ('Penguin-Zombie', 'Pinguim Zombie'),
  ('Penguin-White', 'Pinguim das Neves'),
  ('Penguin-Shade', 'Pinguim das Trevas'),
  ('Penguin-Golden', 'Pinguim de Ouro'),
  ('Penguin-Desert', 'Pinguim do Deserto'),
  ('Octopus-Base', 'Polvo (Base)'),
  ('Octopus-CottonCandyBlue', 'Polvo Azul Algodão-Doce'),
  ('Octopus-Red', 'Polvo Escarlate'),
  ('Octopus-Skeleton', 'Polvo Esqueleto'),
  ('Octopus-CottonCandyPink', 'Polvo Rosa Algodão-Doce'),
  ('Octopus-Zombie', 'Polvo Zombie'),
  ('Octopus-White', 'Polvo das Neves'),
  ('Octopus-Shade', 'Polvo das Trevas'),
  ('Octopus-Golden', 'Polvo de Ouro'),
  ('Octopus-Desert', 'Polvo do Deserto'),
  ('GuineaPig-Base', 'Porquinho-da-Índia (Base)'),
  ('GuineaPig-CottonCandyBlue', 'Porquinho-da-Índia Azul Algodão-Doce'),
  ('GuineaPig-Red', 'Porquinho-da-Índia Escarlate'),
  ('GuineaPig-Skeleton', 'Porquinho-da-Índia Esqueleto'),
  ('GuineaPig-CottonCandyPink', 'Porquinho-da-Índia Rosa Algodão-Doce'),
  ('GuineaPig-Zombie', 'Porquinho-da-Índia Zombie'),
  ('GuineaPig-White', 'Porquinho-da-Índia das Neves'),
  ('GuineaPig-Shade', 'Porquinho-da-Índia das Trevas'),
  ('GuineaPig-Golden', 'Porquinho-da-Índia de Ouro'),
  ('GuineaPig-Desert', 'Porquinho-da-Índia do Deserto'),
  ('Sloth-Base', 'Preguiça (Base)'),
  ('Sloth-CottonCandyBlue', 'Preguiça Azul Algodão-Doce'),
  ('Sloth-Red', 'Preguiça Escarlate'),
  ('Sloth-Skeleton', 'Preguiça Esqueleto'),
  ('Sloth-CottonCandyPink', 'Preguiça Rosa Algodão-Doce'),
  ('Sloth-Zombie', 'Preguiça Zombie'),
  ('Sloth-White', 'Preguiça das Neves'),
  ('Sloth-Shade', 'Preguiça das Trevas'),
  ('Sloth-Golden', 'Preguiça de Ouro'),
  ('Sloth-Desert', 'Preguiça do Deserto'),
  ('Pterodactyl-Base', 'Pterodáctilo (Base)'),
  ('Pterodactyl-CottonCandyBlue', 'Pterodáctilo Azul Algodão-Doce'),
  ('Pterodactyl-Red', 'Pterodáctilo Escarlate'),
  ('Pterodactyl-Skeleton', 'Pterodáctilo Esqueleto'),
  ('Pterodactyl-CottonCandyPink', 'Pterodáctilo Rosa Algodão-Doce'),
  ('Pterodactyl-Zombie', 'Pterodáctilo Zombie'),
  ('Pterodactyl-White', 'Pterodáctilo das Neves'),
  ('Pterodactyl-Shade', 'Pterodáctilo das Trevas'),
  ('Pterodactyl-Golden', 'Pterodáctilo de Ouro'),
  ('Pterodactyl-Desert', 'Pterodáctilo do Deserto'),
  ('Rat-Base', 'Rato (Base)'),
  ('Rat-CottonCandyBlue', 'Rato Azul Algodão-Doce'),
  ('Rat-Red', 'Rato Escarlate'),
  ('Rat-Skeleton', 'Rato Esqueleto'),
  ('Rat-CottonCandyPink', 'Rato Rosa Algodão-Doce'),
  ('Rat-Zombie', 'Rato Zombie'),
  ('Rat-White', 'Rato das Neves'),
  ('Rat-Shade', 'Rato das Trevas'),
  ('Rat-Golden', 'Rato de Ouro'),
  ('Rat-Desert', 'Rato do Deserto'),
  ('Treeling-Base', 'Rebento de Árvore (Base)'),
  ('Treeling-CottonCandyBlue', 'Rebento de Árvore Azul Algodão-Doce'),
  ('Treeling-Red', 'Rebento de Árvore Escarlate'),
  ('Treeling-Skeleton', 'Rebento de Árvore Esqueleto'),
  ('Treeling-CottonCandyPink', 'Rebento de Árvore Rosa Algodão-Doce'),
  ('Treeling-Zombie', 'Rebento de Árvore Zombie'),
  ('Treeling-White', 'Rebento de Árvore das Neves'),
  ('Treeling-Shade', 'Rebento de Árvore das Trevas'),
  ('Treeling-Golden', 'Rebento de Árvore de Ouro'),
  ('Treeling-Desert', 'Rebento de Árvore do Deserto'),
  ('Robot-Base', 'Robô (Base)'),
  ('Robot-CottonCandyBlue', 'Robô Azul Algodão-Doce'),
  ('Robot-Red', 'Robô Escarlate'),
  ('Robot-Skeleton', 'Robô Esqueleto'),
  ('Robot-CottonCandyPink', 'Robô Rosa Algodão-Doce'),
  ('Robot-Zombie', 'Robô Zombie'),
  ('Robot-White', 'Robô das Neves'),
  ('Robot-Shade', 'Robô das Trevas'),
  ('Robot-Golden', 'Robô de Ouro'),
  ('Robot-Desert', 'Robô do Deserto'),
  ('Frog-Base', 'Sapo (Base)'),
  ('Frog-CottonCandyBlue', 'Sapo Azul Algodão-Doce'),
  ('Frog-Red', 'Sapo Escarlate'),
  ('Frog-Skeleton', 'Sapo Esqueleto'),
  ('Frog-CottonCandyPink', 'Sapo Rosa Algodão-Doce'),
  ('Frog-Zombie', 'Sapo Zombie'),
  ('Frog-White', 'Sapo das Neves'),
  ('Frog-Shade', 'Sapo das Trevas'),
  ('Frog-Golden', 'Sapo de Ouro'),
  ('Frog-Desert', 'Sapo do Deserto'),
  ('SeaSerpent-Base', 'Serpente Marinha (Base)'),
  ('SeaSerpent-CottonCandyBlue', 'Serpente Marinha Azul Algodão-Doce'),
  ('SeaSerpent-Red', 'Serpente Marinha Escarlate'),
  ('SeaSerpent-Skeleton', 'Serpente Marinha Esqueleto'),
  ('SeaSerpent-CottonCandyPink', 'Serpente Marinha Rosa Algodão-Doce'),
  ('SeaSerpent-Zombie', 'Serpente Marinha Zombie'),
  ('SeaSerpent-White', 'Serpente Marinha das Neves'),
  ('SeaSerpent-Shade', 'Serpente Marinha das Trevas'),
  ('SeaSerpent-Golden', 'Serpente Marinha de Ouro'),
  ('SeaSerpent-Desert', 'Serpente Marinha do Deserto')
on conflict (id) do update set name = excluded.name;

insert into public.game_pet_catalog (id, name) values
  ('Turtle-Base', 'Tartaruga (Base)'),
  ('Turtle-CottonCandyBlue', 'Tartaruga Azul Algodão-Doce'),
  ('Turtle-Red', 'Tartaruga Escarlate'),
  ('Turtle-Skeleton', 'Tartaruga Esqueleto'),
  ('Turtle-CottonCandyPink', 'Tartaruga Rosa Algodão-Doce'),
  ('Turtle-Zombie', 'Tartaruga Zombie'),
  ('Turtle-White', 'Tartaruga das Neves'),
  ('Turtle-Shade', 'Tartaruga das Trevas'),
  ('Turtle-Golden', 'Tartaruga de Ouro'),
  ('Turtle-Desert', 'Tartaruga do Deserto'),
  ('Armadillo-Base', 'Tatu (Base)'),
  ('Armadillo-CottonCandyBlue', 'Tatu Azul Algodão-Doce'),
  ('Armadillo-Red', 'Tatu Escarlate'),
  ('Armadillo-Skeleton', 'Tatu Esqueleto'),
  ('Armadillo-CottonCandyPink', 'Tatu Rosa Algodão-Doce'),
  ('Armadillo-Zombie', 'Tatu Zombie'),
  ('Armadillo-White', 'Tatu das Neves'),
  ('Armadillo-Shade', 'Tatu das Trevas'),
  ('Armadillo-Golden', 'Tatu de Ouro'),
  ('Armadillo-Desert', 'Tatu do Deserto'),
  ('Badger-Base', 'Texugo (Base)'),
  ('Badger-CottonCandyBlue', 'Texugo Azul Algodão-Doce'),
  ('Badger-Red', 'Texugo Escarlate'),
  ('Badger-Skeleton', 'Texugo Esqueleto'),
  ('Badger-CottonCandyPink', 'Texugo Rosa Algodão-Doce'),
  ('Badger-Zombie', 'Texugo Zombie'),
  ('Badger-White', 'Texugo das Neves'),
  ('Badger-Shade', 'Texugo das Trevas'),
  ('Badger-Golden', 'Texugo de Ouro'),
  ('Badger-Desert', 'Texugo do Deserto'),
  ('Sabretooth-Base', 'Tigre Dentes-de-Sabre (Base)'),
  ('Sabretooth-CottonCandyBlue', 'Tigre Dentes-de-Sabre Azul Algodão-Doce'),
  ('Sabretooth-Red', 'Tigre Dentes-de-Sabre Escarlate'),
  ('Sabretooth-Skeleton', 'Tigre Dentes-de-Sabre Esqueleto'),
  ('Sabretooth-CottonCandyPink', 'Tigre Dentes-de-Sabre Rosa Algodão-Doce'),
  ('Sabretooth-Zombie', 'Tigre Dentes-de-Sabre Zombie'),
  ('Sabretooth-White', 'Tigre Dentes-de-Sabre das Neves'),
  ('Sabretooth-Shade', 'Tigre Dentes-de-Sabre das Trevas'),
  ('Sabretooth-Golden', 'Tigre Dentes-de-Sabre de Ouro'),
  ('Sabretooth-Desert', 'Tigre Dentes-de-Sabre do Deserto'),
  ('TRex-Base', 'Tiranossauro (Base)'),
  ('TRex-CottonCandyBlue', 'Tiranossauro Azul Algodão-Doce'),
  ('TRex-Red', 'Tiranossauro Escarlate'),
  ('TRex-Skeleton', 'Tiranossauro Esqueleto'),
  ('TRex-CottonCandyPink', 'Tiranossauro Rosa Algodão-Doce'),
  ('TRex-Zombie', 'Tiranossauro Zombie'),
  ('TRex-White', 'Tiranossauro das Neves'),
  ('TRex-Shade', 'Tiranossauro das Trevas'),
  ('TRex-Golden', 'Tiranossauro de Ouro'),
  ('TRex-Desert', 'Tiranossauro do Deserto'),
  ('Triceratops-Base', 'Triceratops (Base)'),
  ('Triceratops-CottonCandyBlue', 'Triceratops Azul Algodão-Doce'),
  ('Triceratops-Red', 'Triceratops Escarlate'),
  ('Triceratops-Skeleton', 'Triceratops Esqueleto'),
  ('Triceratops-CottonCandyPink', 'Triceratops Rosa Algodão-Doce'),
  ('Triceratops-Zombie', 'Triceratops Zombie'),
  ('Triceratops-White', 'Triceratops das Neves'),
  ('Triceratops-Shade', 'Triceratops das Trevas'),
  ('Triceratops-Golden', 'Triceratops de Ouro'),
  ('Triceratops-Desert', 'Triceratops do Deserto'),
  ('Unicorn-Base', 'Unicórnio (Base)'),
  ('Unicorn-CottonCandyBlue', 'Unicórnio Azul Algodão-Doce'),
  ('Unicorn-Red', 'Unicórnio Escarlate'),
  ('Unicorn-Skeleton', 'Unicórnio Esqueleto'),
  ('Unicorn-CottonCandyPink', 'Unicórnio Rosa Algodão-Doce'),
  ('Unicorn-Zombie', 'Unicórnio Zombie'),
  ('Unicorn-White', 'Unicórnio das Neves'),
  ('Unicorn-Shade', 'Unicórnio das Trevas'),
  ('Unicorn-Golden', 'Unicórnio de Ouro'),
  ('Unicorn-Desert', 'Unicórnio do Deserto'),
  ('Cow-Base', 'Vaca (Base)'),
  ('Cow-CottonCandyBlue', 'Vaca Azul Algodão-Doce'),
  ('Cow-Red', 'Vaca Escarlate'),
  ('Cow-Skeleton', 'Vaca Esqueleto'),
  ('Cow-CottonCandyPink', 'Vaca Rosa Algodão-Doce'),
  ('Cow-Zombie', 'Vaca Zombie'),
  ('Cow-White', 'Vaca das Neves'),
  ('Cow-Shade', 'Vaca das Trevas'),
  ('Cow-Golden', 'Vaca de Ouro'),
  ('Cow-Desert', 'Vaca do Deserto'),
  ('Deer-Base', 'Veado (Base)'),
  ('Deer-CottonCandyBlue', 'Veado Azul Algodão-Doce'),
  ('Deer-Red', 'Veado Escarlate'),
  ('Deer-Skeleton', 'Veado Esqueleto'),
  ('Deer-CottonCandyPink', 'Veado Rosa Algodão-Doce'),
  ('Deer-Zombie', 'Veado Zombie'),
  ('Deer-White', 'Veado das Neves'),
  ('Deer-Shade', 'Veado das Trevas'),
  ('Deer-Golden', 'Veado de Ouro'),
  ('Deer-Desert', 'Veado do Deserto'),
  ('Velociraptor-Base', 'Velociraptor (Base)'),
  ('Velociraptor-CottonCandyBlue', 'Velociraptor Azul Algodão-Doce'),
  ('Velociraptor-Red', 'Velociraptor Escarlate'),
  ('Velociraptor-Skeleton', 'Velociraptor Esqueleto'),
  ('Velociraptor-CottonCandyPink', 'Velociraptor Rosa Algodão-Doce'),
  ('Velociraptor-Zombie', 'Velociraptor Zombie'),
  ('Velociraptor-White', 'Velociraptor das Neves'),
  ('Velociraptor-Shade', 'Velociraptor das Trevas'),
  ('Velociraptor-Golden', 'Velociraptor de Ouro'),
  ('Velociraptor-Desert', 'Velociraptor do Deserto'),
  ('Cactus-Rainbow', 'Cacto Arco-Íris'),
  ('Cactus-Spooky', 'Cacto Arrepiante'),
  ('Cactus-Aurora', 'Cacto Aurora'),
  ('Cactus-Balloon', 'Cacto Balão'),
  ('Cactus-Celestial', 'Cacto Celeste'),
  ('Cactus-Shimmer', 'Cacto Cintilante'),
  ('Cactus-Sunset', 'Cacto Crepuscular'),
  ('Cactus-Cupid', 'Cacto Cupido'),
  ('Cactus-StarryNight', 'Cacto Estelar'),
  ('Cactus-Fairy', 'Cacto Fada'),
  ('Cactus-Ghost', 'Cacto Fantasma'),
  ('Cactus-Ember', 'Cacto Flamejante'),
  ('Cactus-Floral', 'Cacto Floral'),
  ('Cactus-Glow', 'Cacto Fluorescente'),
  ('Cactus-IcySnow', 'Cacto Glacial'),
  ('Cactus-Koi', 'Cacto Koi'),
  ('Cactus-Moonglow', 'Cacto Lunar'),
  ('Cactus-SolarSystem', 'Cacto Orbital'),
  ('Cactus-AutumnLeaf', 'Cacto Outonal'),
  ('Cactus-BlackPearl', 'Cacto Pérola Negra'),
  ('Cactus-RoyalPurple', 'Cacto Púrpura Real'),
  ('Cactus-Sunshine', 'Cacto Radiante'),
  ('Cactus-Peppermint', 'Cacto Rebuçado de Menta'),
  ('Cactus-Turquoise', 'Cacto Turquesa'),
  ('Cactus-Vampire', 'Cacto Vampiro'),
  ('Cactus-StainedGlass', 'Cacto Vitral'),
  ('Cactus-Frost', 'Cacto da Geada'),
  ('Cactus-Thunderstorm', 'Cacto da Trovoada'),
  ('Cactus-Shadow', 'Cacto das Sombras'),
  ('Cactus-SandSculpture', 'Cacto de Areia'),
  ('Cactus-Holly', 'Cacto de Azevinho'),
  ('Cactus-Bronze', 'Cacto de Bronze'),
  ('Cactus-BirchBark', 'Cacto de Bétula'),
  ('Cactus-Windup', 'Cacto de Corda'),
  ('Cactus-Fluorite', 'Cacto de Fluorite'),
  ('Cactus-Gingerbread', 'Cacto de Gengibre'),
  ('Cactus-Jade', 'Cacto de Jade'),
  ('Cactus-MossyStone', 'Cacto de Musgo'),
  ('Cactus-PinkMarble', 'Cacto de Mármore Rosa'),
  ('Cactus-Opal', 'Cacto de Opala'),
  ('Cactus-RoseGold', 'Cacto de Ouro Rosa'),
  ('Cactus-Porcelain', 'Cacto de Porcelana'),
  ('Cactus-Silver', 'Cacto de Prata'),
  ('Cactus-RoseQuartz', 'Cacto de Quartzo Rosa'),
  ('Cactus-Ruby', 'Cacto de Rubi'),
  ('Cactus-Glass', 'Cacto de Vidro'),
  ('Cactus-Watery', 'Cacto de Água'),
  ('Cactus-Amber', 'Cacto de Âmbar'),
  ('Cactus-Onyx', 'Cacto de Ónix'),
  ('Cactus-Aquatic', 'Cacto do Mar'),
  ('Cactus-PolkaDot', 'Cacto às Bolinhas'),
  ('Dragon-Rainbow', 'Dragão Arco-Íris'),
  ('Dragon-Spooky', 'Dragão Arrepiante'),
  ('Dragon-Aurora', 'Dragão Aurora'),
  ('Dragon-Balloon', 'Dragão Balão'),
  ('Dragon-Celestial', 'Dragão Celeste'),
  ('Dragon-Shimmer', 'Dragão Cintilante'),
  ('Dragon-Sunset', 'Dragão Crepuscular'),
  ('Dragon-Cupid', 'Dragão Cupido'),
  ('Dragon-StarryNight', 'Dragão Estelar'),
  ('Dragon-Fairy', 'Dragão Fada'),
  ('Dragon-Ghost', 'Dragão Fantasma'),
  ('Dragon-Ember', 'Dragão Flamejante'),
  ('Dragon-Floral', 'Dragão Floral'),
  ('Dragon-Glow', 'Dragão Fluorescente'),
  ('Dragon-IcySnow', 'Dragão Glacial'),
  ('Dragon-Koi', 'Dragão Koi'),
  ('Dragon-Moonglow', 'Dragão Lunar'),
  ('Dragon-SolarSystem', 'Dragão Orbital'),
  ('Dragon-AutumnLeaf', 'Dragão Outonal'),
  ('Dragon-BlackPearl', 'Dragão Pérola Negra'),
  ('Dragon-RoyalPurple', 'Dragão Púrpura Real'),
  ('Dragon-Sunshine', 'Dragão Radiante'),
  ('Dragon-Peppermint', 'Dragão Rebuçado de Menta'),
  ('Dragon-Turquoise', 'Dragão Turquesa'),
  ('Dragon-Vampire', 'Dragão Vampiro'),
  ('Dragon-StainedGlass', 'Dragão Vitral'),
  ('Dragon-Frost', 'Dragão da Geada'),
  ('Dragon-Thunderstorm', 'Dragão da Trovoada'),
  ('Dragon-Shadow', 'Dragão das Sombras'),
  ('Dragon-SandSculpture', 'Dragão de Areia'),
  ('Dragon-Holly', 'Dragão de Azevinho'),
  ('Dragon-Bronze', 'Dragão de Bronze'),
  ('Dragon-BirchBark', 'Dragão de Bétula'),
  ('Dragon-Windup', 'Dragão de Corda'),
  ('Dragon-Fluorite', 'Dragão de Fluorite'),
  ('Dragon-Gingerbread', 'Dragão de Gengibre'),
  ('Dragon-Jade', 'Dragão de Jade'),
  ('Dragon-MossyStone', 'Dragão de Musgo'),
  ('Dragon-PinkMarble', 'Dragão de Mármore Rosa'),
  ('Dragon-Opal', 'Dragão de Opala'),
  ('Dragon-RoseGold', 'Dragão de Ouro Rosa'),
  ('Dragon-Porcelain', 'Dragão de Porcelana'),
  ('Dragon-Silver', 'Dragão de Prata'),
  ('Dragon-RoseQuartz', 'Dragão de Quartzo Rosa'),
  ('Dragon-Ruby', 'Dragão de Rubi'),
  ('Dragon-Glass', 'Dragão de Vidro'),
  ('Dragon-Watery', 'Dragão de Água'),
  ('Dragon-Amber', 'Dragão de Âmbar'),
  ('Dragon-Onyx', 'Dragão de Ónix')
on conflict (id) do update set name = excluded.name;

insert into public.game_pet_catalog (id, name) values
  ('Dragon-Aquatic', 'Dragão do Mar'),
  ('Dragon-PolkaDot', 'Dragão às Bolinhas'),
  ('LionCub-Rainbow', 'Leão Bebé Arco-Íris'),
  ('LionCub-Spooky', 'Leão Bebé Arrepiante'),
  ('LionCub-Aurora', 'Leão Bebé Aurora'),
  ('LionCub-Balloon', 'Leão Bebé Balão'),
  ('LionCub-Celestial', 'Leão Bebé Celeste'),
  ('LionCub-Shimmer', 'Leão Bebé Cintilante'),
  ('LionCub-Sunset', 'Leão Bebé Crepuscular'),
  ('LionCub-Cupid', 'Leão Bebé Cupido'),
  ('LionCub-StarryNight', 'Leão Bebé Estelar'),
  ('LionCub-Fairy', 'Leão Bebé Fada'),
  ('LionCub-Ghost', 'Leão Bebé Fantasma'),
  ('LionCub-Ember', 'Leão Bebé Flamejante'),
  ('LionCub-Floral', 'Leão Bebé Floral'),
  ('LionCub-Glow', 'Leão Bebé Fluorescente'),
  ('LionCub-IcySnow', 'Leão Bebé Glacial'),
  ('LionCub-Koi', 'Leão Bebé Koi'),
  ('LionCub-Moonglow', 'Leão Bebé Lunar'),
  ('LionCub-SolarSystem', 'Leão Bebé Orbital'),
  ('LionCub-AutumnLeaf', 'Leão Bebé Outonal'),
  ('LionCub-BlackPearl', 'Leão Bebé Pérola Negra'),
  ('LionCub-RoyalPurple', 'Leão Bebé Púrpura Real'),
  ('LionCub-Sunshine', 'Leão Bebé Radiante'),
  ('LionCub-Peppermint', 'Leão Bebé Rebuçado de Menta'),
  ('LionCub-Turquoise', 'Leão Bebé Turquesa'),
  ('LionCub-Vampire', 'Leão Bebé Vampiro'),
  ('LionCub-StainedGlass', 'Leão Bebé Vitral'),
  ('LionCub-Frost', 'Leão Bebé da Geada'),
  ('LionCub-Thunderstorm', 'Leão Bebé da Trovoada'),
  ('LionCub-Shadow', 'Leão Bebé das Sombras'),
  ('LionCub-SandSculpture', 'Leão Bebé de Areia'),
  ('LionCub-Holly', 'Leão Bebé de Azevinho'),
  ('LionCub-Bronze', 'Leão Bebé de Bronze'),
  ('LionCub-BirchBark', 'Leão Bebé de Bétula'),
  ('LionCub-Windup', 'Leão Bebé de Corda'),
  ('LionCub-Fluorite', 'Leão Bebé de Fluorite'),
  ('LionCub-Gingerbread', 'Leão Bebé de Gengibre'),
  ('LionCub-Jade', 'Leão Bebé de Jade'),
  ('LionCub-MossyStone', 'Leão Bebé de Musgo'),
  ('LionCub-PinkMarble', 'Leão Bebé de Mármore Rosa'),
  ('LionCub-Opal', 'Leão Bebé de Opala'),
  ('LionCub-RoseGold', 'Leão Bebé de Ouro Rosa'),
  ('LionCub-Porcelain', 'Leão Bebé de Porcelana'),
  ('LionCub-Silver', 'Leão Bebé de Prata'),
  ('LionCub-RoseQuartz', 'Leão Bebé de Quartzo Rosa'),
  ('LionCub-Ruby', 'Leão Bebé de Rubi'),
  ('LionCub-Glass', 'Leão Bebé de Vidro'),
  ('LionCub-Watery', 'Leão Bebé de Água'),
  ('LionCub-Amber', 'Leão Bebé de Âmbar'),
  ('LionCub-Onyx', 'Leão Bebé de Ónix'),
  ('LionCub-Aquatic', 'Leão Bebé do Mar'),
  ('LionCub-PolkaDot', 'Leão Bebé às Bolinhas'),
  ('Wolf-Rainbow', 'Lobo Arco-Íris'),
  ('Wolf-Spooky', 'Lobo Arrepiante'),
  ('Wolf-Aurora', 'Lobo Aurora'),
  ('Wolf-Balloon', 'Lobo Balão'),
  ('Wolf-Celestial', 'Lobo Celeste'),
  ('Wolf-Shimmer', 'Lobo Cintilante'),
  ('Wolf-Sunset', 'Lobo Crepuscular'),
  ('Wolf-Cupid', 'Lobo Cupido'),
  ('Wolf-StarryNight', 'Lobo Estelar'),
  ('Wolf-Fairy', 'Lobo Fada'),
  ('Wolf-Ghost', 'Lobo Fantasma'),
  ('Wolf-Ember', 'Lobo Flamejante'),
  ('Wolf-Floral', 'Lobo Floral'),
  ('Wolf-Glow', 'Lobo Fluorescente'),
  ('Wolf-IcySnow', 'Lobo Glacial'),
  ('Wolf-Koi', 'Lobo Koi'),
  ('Wolf-Moonglow', 'Lobo Lunar'),
  ('Wolf-SolarSystem', 'Lobo Orbital'),
  ('Wolf-AutumnLeaf', 'Lobo Outonal'),
  ('Wolf-BlackPearl', 'Lobo Pérola Negra'),
  ('Wolf-RoyalPurple', 'Lobo Púrpura Real'),
  ('Wolf-Sunshine', 'Lobo Radiante'),
  ('Wolf-Peppermint', 'Lobo Rebuçado de Menta'),
  ('Wolf-Turquoise', 'Lobo Turquesa'),
  ('Wolf-Vampire', 'Lobo Vampiro'),
  ('Wolf-StainedGlass', 'Lobo Vitral'),
  ('Wolf-Frost', 'Lobo da Geada'),
  ('Wolf-Thunderstorm', 'Lobo da Trovoada'),
  ('Wolf-Shadow', 'Lobo das Sombras'),
  ('Wolf-SandSculpture', 'Lobo de Areia'),
  ('Wolf-Holly', 'Lobo de Azevinho'),
  ('Wolf-Bronze', 'Lobo de Bronze'),
  ('Wolf-BirchBark', 'Lobo de Bétula'),
  ('Wolf-Windup', 'Lobo de Corda'),
  ('Wolf-Fluorite', 'Lobo de Fluorite'),
  ('Wolf-Gingerbread', 'Lobo de Gengibre'),
  ('Wolf-Jade', 'Lobo de Jade'),
  ('Wolf-MossyStone', 'Lobo de Musgo'),
  ('Wolf-PinkMarble', 'Lobo de Mármore Rosa'),
  ('Wolf-Opal', 'Lobo de Opala'),
  ('Wolf-RoseGold', 'Lobo de Ouro Rosa'),
  ('Wolf-Porcelain', 'Lobo de Porcelana'),
  ('Wolf-Silver', 'Lobo de Prata'),
  ('Wolf-RoseQuartz', 'Lobo de Quartzo Rosa'),
  ('Wolf-Ruby', 'Lobo de Rubi'),
  ('Wolf-Glass', 'Lobo de Vidro'),
  ('Wolf-Watery', 'Lobo de Água'),
  ('Wolf-Amber', 'Lobo de Âmbar'),
  ('Wolf-Onyx', 'Lobo de Ónix'),
  ('Wolf-Aquatic', 'Lobo do Mar'),
  ('Wolf-PolkaDot', 'Lobo às Bolinhas'),
  ('PandaCub-Rainbow', 'Panda Bebé Arco-Íris'),
  ('PandaCub-Spooky', 'Panda Bebé Arrepiante'),
  ('PandaCub-Aurora', 'Panda Bebé Aurora'),
  ('PandaCub-Balloon', 'Panda Bebé Balão'),
  ('PandaCub-Celestial', 'Panda Bebé Celeste'),
  ('PandaCub-Shimmer', 'Panda Bebé Cintilante'),
  ('PandaCub-Sunset', 'Panda Bebé Crepuscular'),
  ('PandaCub-Cupid', 'Panda Bebé Cupido'),
  ('PandaCub-StarryNight', 'Panda Bebé Estelar'),
  ('PandaCub-Fairy', 'Panda Bebé Fada'),
  ('PandaCub-Ghost', 'Panda Bebé Fantasma'),
  ('PandaCub-Ember', 'Panda Bebé Flamejante'),
  ('PandaCub-Floral', 'Panda Bebé Floral'),
  ('PandaCub-Glow', 'Panda Bebé Fluorescente'),
  ('PandaCub-IcySnow', 'Panda Bebé Glacial'),
  ('PandaCub-Koi', 'Panda Bebé Koi'),
  ('PandaCub-Moonglow', 'Panda Bebé Lunar'),
  ('PandaCub-SolarSystem', 'Panda Bebé Orbital'),
  ('PandaCub-AutumnLeaf', 'Panda Bebé Outonal'),
  ('PandaCub-BlackPearl', 'Panda Bebé Pérola Negra'),
  ('PandaCub-RoyalPurple', 'Panda Bebé Púrpura Real'),
  ('PandaCub-Sunshine', 'Panda Bebé Radiante'),
  ('PandaCub-Peppermint', 'Panda Bebé Rebuçado de Menta'),
  ('PandaCub-Turquoise', 'Panda Bebé Turquesa'),
  ('PandaCub-Vampire', 'Panda Bebé Vampiro'),
  ('PandaCub-StainedGlass', 'Panda Bebé Vitral'),
  ('PandaCub-Frost', 'Panda Bebé da Geada'),
  ('PandaCub-Thunderstorm', 'Panda Bebé da Trovoada'),
  ('PandaCub-Shadow', 'Panda Bebé das Sombras'),
  ('PandaCub-SandSculpture', 'Panda Bebé de Areia'),
  ('PandaCub-Holly', 'Panda Bebé de Azevinho'),
  ('PandaCub-Bronze', 'Panda Bebé de Bronze'),
  ('PandaCub-BirchBark', 'Panda Bebé de Bétula'),
  ('PandaCub-Windup', 'Panda Bebé de Corda'),
  ('PandaCub-Fluorite', 'Panda Bebé de Fluorite'),
  ('PandaCub-Gingerbread', 'Panda Bebé de Gengibre'),
  ('PandaCub-Jade', 'Panda Bebé de Jade'),
  ('PandaCub-MossyStone', 'Panda Bebé de Musgo'),
  ('PandaCub-PinkMarble', 'Panda Bebé de Mármore Rosa'),
  ('PandaCub-Opal', 'Panda Bebé de Opala'),
  ('PandaCub-RoseGold', 'Panda Bebé de Ouro Rosa'),
  ('PandaCub-Porcelain', 'Panda Bebé de Porcelana'),
  ('PandaCub-Silver', 'Panda Bebé de Prata'),
  ('PandaCub-RoseQuartz', 'Panda Bebé de Quartzo Rosa'),
  ('PandaCub-Ruby', 'Panda Bebé de Rubi'),
  ('PandaCub-Glass', 'Panda Bebé de Vidro'),
  ('PandaCub-Watery', 'Panda Bebé de Água'),
  ('PandaCub-Amber', 'Panda Bebé de Âmbar'),
  ('PandaCub-Onyx', 'Panda Bebé de Ónix'),
  ('PandaCub-Aquatic', 'Panda Bebé do Mar'),
  ('PandaCub-PolkaDot', 'Panda Bebé às Bolinhas'),
  ('FlyingPig-Rainbow', 'Porco Voador Arco-Íris'),
  ('FlyingPig-Spooky', 'Porco Voador Arrepiante'),
  ('FlyingPig-Aurora', 'Porco Voador Aurora'),
  ('FlyingPig-Balloon', 'Porco Voador Balão'),
  ('FlyingPig-Celestial', 'Porco Voador Celeste'),
  ('FlyingPig-Shimmer', 'Porco Voador Cintilante'),
  ('FlyingPig-Sunset', 'Porco Voador Crepuscular'),
  ('FlyingPig-Cupid', 'Porco Voador Cupido'),
  ('FlyingPig-StarryNight', 'Porco Voador Estelar'),
  ('FlyingPig-Fairy', 'Porco Voador Fada'),
  ('FlyingPig-Ghost', 'Porco Voador Fantasma'),
  ('FlyingPig-Ember', 'Porco Voador Flamejante'),
  ('FlyingPig-Floral', 'Porco Voador Floral'),
  ('FlyingPig-Glow', 'Porco Voador Fluorescente'),
  ('FlyingPig-IcySnow', 'Porco Voador Glacial'),
  ('FlyingPig-Koi', 'Porco Voador Koi'),
  ('FlyingPig-Moonglow', 'Porco Voador Lunar'),
  ('FlyingPig-SolarSystem', 'Porco Voador Orbital'),
  ('FlyingPig-AutumnLeaf', 'Porco Voador Outonal'),
  ('FlyingPig-BlackPearl', 'Porco Voador Pérola Negra'),
  ('FlyingPig-RoyalPurple', 'Porco Voador Púrpura Real'),
  ('FlyingPig-Sunshine', 'Porco Voador Radiante'),
  ('FlyingPig-Peppermint', 'Porco Voador Rebuçado de Menta'),
  ('FlyingPig-Turquoise', 'Porco Voador Turquesa'),
  ('FlyingPig-Vampire', 'Porco Voador Vampiro'),
  ('FlyingPig-StainedGlass', 'Porco Voador Vitral'),
  ('FlyingPig-Frost', 'Porco Voador da Geada'),
  ('FlyingPig-Thunderstorm', 'Porco Voador da Trovoada'),
  ('FlyingPig-Shadow', 'Porco Voador das Sombras'),
  ('FlyingPig-SandSculpture', 'Porco Voador de Areia'),
  ('FlyingPig-Holly', 'Porco Voador de Azevinho'),
  ('FlyingPig-Bronze', 'Porco Voador de Bronze'),
  ('FlyingPig-BirchBark', 'Porco Voador de Bétula'),
  ('FlyingPig-Windup', 'Porco Voador de Corda'),
  ('FlyingPig-Fluorite', 'Porco Voador de Fluorite'),
  ('FlyingPig-Gingerbread', 'Porco Voador de Gengibre'),
  ('FlyingPig-Jade', 'Porco Voador de Jade'),
  ('FlyingPig-MossyStone', 'Porco Voador de Musgo'),
  ('FlyingPig-PinkMarble', 'Porco Voador de Mármore Rosa'),
  ('FlyingPig-Opal', 'Porco Voador de Opala'),
  ('FlyingPig-RoseGold', 'Porco Voador de Ouro Rosa'),
  ('FlyingPig-Porcelain', 'Porco Voador de Porcelana'),
  ('FlyingPig-Silver', 'Porco Voador de Prata'),
  ('FlyingPig-RoseQuartz', 'Porco Voador de Quartzo Rosa'),
  ('FlyingPig-Ruby', 'Porco Voador de Rubi')
on conflict (id) do update set name = excluded.name;

insert into public.game_pet_catalog (id, name) values
  ('FlyingPig-Glass', 'Porco Voador de Vidro'),
  ('FlyingPig-Watery', 'Porco Voador de Água'),
  ('FlyingPig-Amber', 'Porco Voador de Âmbar'),
  ('FlyingPig-Onyx', 'Porco Voador de Ónix'),
  ('FlyingPig-Aquatic', 'Porco Voador do Mar'),
  ('FlyingPig-PolkaDot', 'Porco Voador às Bolinhas'),
  ('Fox-Rainbow', 'Raposa Arco-Íris'),
  ('Fox-Spooky', 'Raposa Arrepiante'),
  ('Fox-Aurora', 'Raposa Aurora'),
  ('Fox-Balloon', 'Raposa Balão'),
  ('Fox-Celestial', 'Raposa Celeste'),
  ('Fox-Shimmer', 'Raposa Cintilante'),
  ('Fox-Sunset', 'Raposa Crepuscular'),
  ('Fox-Cupid', 'Raposa Cupido'),
  ('Fox-StarryNight', 'Raposa Estelar'),
  ('Fox-Fairy', 'Raposa Fada'),
  ('Fox-Ghost', 'Raposa Fantasma'),
  ('Fox-Ember', 'Raposa Flamejante'),
  ('Fox-Floral', 'Raposa Floral'),
  ('Fox-Glow', 'Raposa Fluorescente'),
  ('Fox-IcySnow', 'Raposa Glacial'),
  ('Fox-Koi', 'Raposa Koi'),
  ('Fox-Moonglow', 'Raposa Lunar'),
  ('Fox-SolarSystem', 'Raposa Orbital'),
  ('Fox-AutumnLeaf', 'Raposa Outonal'),
  ('Fox-BlackPearl', 'Raposa Pérola Negra'),
  ('Fox-RoyalPurple', 'Raposa Púrpura Real'),
  ('Fox-Sunshine', 'Raposa Radiante'),
  ('Fox-Peppermint', 'Raposa Rebuçado de Menta'),
  ('Fox-Turquoise', 'Raposa Turquesa'),
  ('Fox-Vampire', 'Raposa Vampiro'),
  ('Fox-StainedGlass', 'Raposa Vitral'),
  ('Fox-Frost', 'Raposa da Geada'),
  ('Fox-Thunderstorm', 'Raposa da Trovoada'),
  ('Fox-Shadow', 'Raposa das Sombras'),
  ('Fox-SandSculpture', 'Raposa de Areia'),
  ('Fox-Holly', 'Raposa de Azevinho'),
  ('Fox-Bronze', 'Raposa de Bronze'),
  ('Fox-BirchBark', 'Raposa de Bétula'),
  ('Fox-Windup', 'Raposa de Corda'),
  ('Fox-Fluorite', 'Raposa de Fluorite'),
  ('Fox-Gingerbread', 'Raposa de Gengibre'),
  ('Fox-Jade', 'Raposa de Jade'),
  ('Fox-MossyStone', 'Raposa de Musgo'),
  ('Fox-PinkMarble', 'Raposa de Mármore Rosa'),
  ('Fox-Opal', 'Raposa de Opala'),
  ('Fox-RoseGold', 'Raposa de Ouro Rosa'),
  ('Fox-Porcelain', 'Raposa de Porcelana'),
  ('Fox-Silver', 'Raposa de Prata'),
  ('Fox-RoseQuartz', 'Raposa de Quartzo Rosa'),
  ('Fox-Ruby', 'Raposa de Rubi'),
  ('Fox-Glass', 'Raposa de Vidro'),
  ('Fox-Watery', 'Raposa de Água'),
  ('Fox-Amber', 'Raposa de Âmbar'),
  ('Fox-Onyx', 'Raposa de Ónix'),
  ('Fox-Aquatic', 'Raposa do Mar'),
  ('Fox-PolkaDot', 'Raposa às Bolinhas'),
  ('TigerCub-Rainbow', 'Tigre Bebé Arco-Íris'),
  ('TigerCub-Spooky', 'Tigre Bebé Arrepiante'),
  ('TigerCub-Aurora', 'Tigre Bebé Aurora'),
  ('TigerCub-Balloon', 'Tigre Bebé Balão'),
  ('TigerCub-Celestial', 'Tigre Bebé Celeste'),
  ('TigerCub-Shimmer', 'Tigre Bebé Cintilante'),
  ('TigerCub-Sunset', 'Tigre Bebé Crepuscular'),
  ('TigerCub-Cupid', 'Tigre Bebé Cupido'),
  ('TigerCub-StarryNight', 'Tigre Bebé Estelar'),
  ('TigerCub-Fairy', 'Tigre Bebé Fada'),
  ('TigerCub-Ghost', 'Tigre Bebé Fantasma'),
  ('TigerCub-Ember', 'Tigre Bebé Flamejante'),
  ('TigerCub-Floral', 'Tigre Bebé Floral'),
  ('TigerCub-Glow', 'Tigre Bebé Fluorescente'),
  ('TigerCub-IcySnow', 'Tigre Bebé Glacial'),
  ('TigerCub-Koi', 'Tigre Bebé Koi'),
  ('TigerCub-Moonglow', 'Tigre Bebé Lunar'),
  ('TigerCub-SolarSystem', 'Tigre Bebé Orbital'),
  ('TigerCub-AutumnLeaf', 'Tigre Bebé Outonal'),
  ('TigerCub-BlackPearl', 'Tigre Bebé Pérola Negra'),
  ('TigerCub-RoyalPurple', 'Tigre Bebé Púrpura Real'),
  ('TigerCub-Sunshine', 'Tigre Bebé Radiante'),
  ('TigerCub-Peppermint', 'Tigre Bebé Rebuçado de Menta'),
  ('TigerCub-Turquoise', 'Tigre Bebé Turquesa'),
  ('TigerCub-Vampire', 'Tigre Bebé Vampiro'),
  ('TigerCub-StainedGlass', 'Tigre Bebé Vitral'),
  ('TigerCub-Frost', 'Tigre Bebé da Geada'),
  ('TigerCub-Thunderstorm', 'Tigre Bebé da Trovoada'),
  ('TigerCub-Shadow', 'Tigre Bebé das Sombras'),
  ('TigerCub-SandSculpture', 'Tigre Bebé de Areia'),
  ('TigerCub-Holly', 'Tigre Bebé de Azevinho'),
  ('TigerCub-Bronze', 'Tigre Bebé de Bronze'),
  ('TigerCub-BirchBark', 'Tigre Bebé de Bétula'),
  ('TigerCub-Windup', 'Tigre Bebé de Corda'),
  ('TigerCub-Fluorite', 'Tigre Bebé de Fluorite'),
  ('TigerCub-Gingerbread', 'Tigre Bebé de Gengibre'),
  ('TigerCub-Jade', 'Tigre Bebé de Jade'),
  ('TigerCub-MossyStone', 'Tigre Bebé de Musgo'),
  ('TigerCub-PinkMarble', 'Tigre Bebé de Mármore Rosa'),
  ('TigerCub-Opal', 'Tigre Bebé de Opala'),
  ('TigerCub-RoseGold', 'Tigre Bebé de Ouro Rosa'),
  ('TigerCub-Porcelain', 'Tigre Bebé de Porcelana'),
  ('TigerCub-Silver', 'Tigre Bebé de Prata'),
  ('TigerCub-RoseQuartz', 'Tigre Bebé de Quartzo Rosa'),
  ('TigerCub-Ruby', 'Tigre Bebé de Rubi'),
  ('TigerCub-Glass', 'Tigre Bebé de Vidro'),
  ('TigerCub-Watery', 'Tigre Bebé de Água'),
  ('TigerCub-Amber', 'Tigre Bebé de Âmbar'),
  ('TigerCub-Onyx', 'Tigre Bebé de Ónix'),
  ('TigerCub-Aquatic', 'Tigre Bebé do Mar'),
  ('TigerCub-PolkaDot', 'Tigre Bebé às Bolinhas'),
  ('BearCub-Rainbow', 'Urso Bebé Arco-Íris'),
  ('BearCub-Spooky', 'Urso Bebé Arrepiante'),
  ('BearCub-Aurora', 'Urso Bebé Aurora'),
  ('BearCub-Balloon', 'Urso Bebé Balão'),
  ('BearCub-Celestial', 'Urso Bebé Celeste'),
  ('BearCub-Shimmer', 'Urso Bebé Cintilante'),
  ('BearCub-Sunset', 'Urso Bebé Crepuscular'),
  ('BearCub-Cupid', 'Urso Bebé Cupido'),
  ('BearCub-StarryNight', 'Urso Bebé Estelar'),
  ('BearCub-Fairy', 'Urso Bebé Fada'),
  ('BearCub-Ghost', 'Urso Bebé Fantasma'),
  ('BearCub-Ember', 'Urso Bebé Flamejante'),
  ('BearCub-Floral', 'Urso Bebé Floral'),
  ('BearCub-Glow', 'Urso Bebé Fluorescente'),
  ('BearCub-IcySnow', 'Urso Bebé Glacial'),
  ('BearCub-Koi', 'Urso Bebé Koi'),
  ('BearCub-Moonglow', 'Urso Bebé Lunar'),
  ('BearCub-SolarSystem', 'Urso Bebé Orbital'),
  ('BearCub-AutumnLeaf', 'Urso Bebé Outonal'),
  ('BearCub-BlackPearl', 'Urso Bebé Pérola Negra'),
  ('BearCub-RoyalPurple', 'Urso Bebé Púrpura Real'),
  ('BearCub-Sunshine', 'Urso Bebé Radiante'),
  ('BearCub-Peppermint', 'Urso Bebé Rebuçado de Menta'),
  ('BearCub-Turquoise', 'Urso Bebé Turquesa'),
  ('BearCub-Vampire', 'Urso Bebé Vampiro'),
  ('BearCub-StainedGlass', 'Urso Bebé Vitral'),
  ('BearCub-Frost', 'Urso Bebé da Geada'),
  ('BearCub-Thunderstorm', 'Urso Bebé da Trovoada'),
  ('BearCub-Shadow', 'Urso Bebé das Sombras'),
  ('BearCub-SandSculpture', 'Urso Bebé de Areia'),
  ('BearCub-Holly', 'Urso Bebé de Azevinho'),
  ('BearCub-Bronze', 'Urso Bebé de Bronze'),
  ('BearCub-BirchBark', 'Urso Bebé de Bétula'),
  ('BearCub-Windup', 'Urso Bebé de Corda'),
  ('BearCub-Fluorite', 'Urso Bebé de Fluorite'),
  ('BearCub-Gingerbread', 'Urso Bebé de Gengibre'),
  ('BearCub-Jade', 'Urso Bebé de Jade'),
  ('BearCub-MossyStone', 'Urso Bebé de Musgo'),
  ('BearCub-PinkMarble', 'Urso Bebé de Mármore Rosa'),
  ('BearCub-Opal', 'Urso Bebé de Opala'),
  ('BearCub-RoseGold', 'Urso Bebé de Ouro Rosa'),
  ('BearCub-Porcelain', 'Urso Bebé de Porcelana'),
  ('BearCub-Silver', 'Urso Bebé de Prata'),
  ('BearCub-RoseQuartz', 'Urso Bebé de Quartzo Rosa'),
  ('BearCub-Ruby', 'Urso Bebé de Rubi'),
  ('BearCub-Glass', 'Urso Bebé de Vidro'),
  ('BearCub-Watery', 'Urso Bebé de Água'),
  ('BearCub-Amber', 'Urso Bebé de Âmbar'),
  ('BearCub-Onyx', 'Urso Bebé de Ónix'),
  ('BearCub-Aquatic', 'Urso Bebé do Mar'),
  ('BearCub-PolkaDot', 'Urso Bebé às Bolinhas'),
  ('Cactus-Alien', 'Cacto Alienígena'),
  ('Cactus-Fungi', 'Cacto Cogumelo'),
  ('Cactus-VirtualPet', 'Cacto Virtual'),
  ('Cactus-Veggie', 'Cacto da Horta'),
  ('Cactus-Dessert', 'Cacto de Açúcar'),
  ('Cactus-TeaShop', 'Cacto de Chá'),
  ('Cactus-Cryptid', 'Cacto dos Criptídeos'),
  ('Dragon-Alien', 'Dragão Alienígena'),
  ('Dragon-Fungi', 'Dragão Cogumelo'),
  ('Dragon-VirtualPet', 'Dragão Virtual'),
  ('Dragon-Veggie', 'Dragão da Horta'),
  ('Dragon-Dessert', 'Dragão de Açúcar'),
  ('Dragon-TeaShop', 'Dragão de Chá'),
  ('Dragon-Cryptid', 'Dragão dos Criptídeos'),
  ('LionCub-Alien', 'Leão Bebé Alienígena'),
  ('LionCub-Fungi', 'Leão Bebé Cogumelo'),
  ('LionCub-VirtualPet', 'Leão Bebé Virtual'),
  ('LionCub-Veggie', 'Leão Bebé da Horta'),
  ('LionCub-Dessert', 'Leão Bebé de Açúcar'),
  ('LionCub-TeaShop', 'Leão Bebé de Chá'),
  ('LionCub-Cryptid', 'Leão Bebé dos Criptídeos'),
  ('Wolf-Alien', 'Lobo Alienígena'),
  ('Wolf-Fungi', 'Lobo Cogumelo'),
  ('Wolf-VirtualPet', 'Lobo Virtual'),
  ('Wolf-Veggie', 'Lobo da Horta'),
  ('Wolf-Dessert', 'Lobo de Açúcar'),
  ('Wolf-TeaShop', 'Lobo de Chá'),
  ('Wolf-Cryptid', 'Lobo dos Criptídeos'),
  ('PandaCub-Alien', 'Panda Bebé Alienígena'),
  ('PandaCub-Fungi', 'Panda Bebé Cogumelo'),
  ('PandaCub-VirtualPet', 'Panda Bebé Virtual'),
  ('PandaCub-Veggie', 'Panda Bebé da Horta'),
  ('PandaCub-Dessert', 'Panda Bebé de Açúcar'),
  ('PandaCub-TeaShop', 'Panda Bebé de Chá'),
  ('PandaCub-Cryptid', 'Panda Bebé dos Criptídeos'),
  ('FlyingPig-Alien', 'Porco Voador Alienígena'),
  ('FlyingPig-Fungi', 'Porco Voador Cogumelo'),
  ('FlyingPig-VirtualPet', 'Porco Voador Virtual'),
  ('FlyingPig-Veggie', 'Porco Voador da Horta'),
  ('FlyingPig-Dessert', 'Porco Voador de Açúcar'),
  ('FlyingPig-TeaShop', 'Porco Voador de Chá')
on conflict (id) do update set name = excluded.name;

insert into public.game_pet_catalog (id, name) values
  ('FlyingPig-Cryptid', 'Porco Voador dos Criptídeos'),
  ('Fox-Alien', 'Raposa Alienígena'),
  ('Fox-Fungi', 'Raposa Cogumelo'),
  ('Fox-VirtualPet', 'Raposa Virtual'),
  ('Fox-Veggie', 'Raposa da Horta'),
  ('Fox-Dessert', 'Raposa de Açúcar'),
  ('Fox-TeaShop', 'Raposa de Chá'),
  ('Fox-Cryptid', 'Raposa dos Criptídeos'),
  ('TigerCub-Alien', 'Tigre Bebé Alienígena'),
  ('TigerCub-Fungi', 'Tigre Bebé Cogumelo'),
  ('TigerCub-VirtualPet', 'Tigre Bebé Virtual'),
  ('TigerCub-Veggie', 'Tigre Bebé da Horta'),
  ('TigerCub-Dessert', 'Tigre Bebé de Açúcar'),
  ('TigerCub-TeaShop', 'Tigre Bebé de Chá'),
  ('TigerCub-Cryptid', 'Tigre Bebé dos Criptídeos'),
  ('BearCub-Alien', 'Urso Bebé Alienígena'),
  ('BearCub-Fungi', 'Urso Bebé Cogumelo'),
  ('BearCub-VirtualPet', 'Urso Bebé Virtual'),
  ('BearCub-Veggie', 'Urso Bebé da Horta'),
  ('BearCub-Dessert', 'Urso Bebé de Açúcar'),
  ('BearCub-TeaShop', 'Urso Bebé de Chá'),
  ('BearCub-Cryptid', 'Urso Bebé dos Criptídeos'),
  ('MagicalBee-Base', 'Abelha Mágica'),
  ('JackOLantern-Base', 'Abóbora de Halloween'),
  ('JackOLantern-Glow', 'Abóbora de Halloween Fluorescente'),
  ('JackOLantern-RoyalPurple', 'Abóbora de Halloween Roxo Real'),
  ('MantisShrimp-Base', 'Camarão-mantis'),
  ('Cactus-Veteran', 'Cato Veterano'),
  ('Wolf-Cerberus', 'Cria de Cérbero'),
  ('Dragon-Veteran', 'Dragão Veterano'),
  ('Phoenix-Base', 'Fénix'),
  ('Gryphon-Gryphatrice', 'Grifatriz'),
  ('Gryphatrice-Jubilant', 'Grifatriz Radiante'),
  ('Gryphon-RoyalPurple', 'Grifo Roxo Real'),
  ('Dragon-Hydra', 'Hidra'),
  ('Hippogriff-Hopeful', 'Hipogrifo Esperançoso'),
  ('Jackalope-RoyalPurple', 'Jackalope Roxo Real'),
  ('Lion-Veteran', 'Leão Veterano'),
  ('Wolf-Veteran', 'Lobo Veterano'),
  ('JackOLantern-Ghost', 'Lâmpada de Halloween Fantasmagórica'),
  ('Mammoth-Base', 'Mamute-lanoso'),
  ('Orca-Base', 'Orca'),
  ('Turkey-Base', 'Peru'),
  ('Turkey-Gilded', 'Peru Dourado'),
  ('Fox-Veteran', 'Raposa Veterana'),
  ('Tiger-Veteran', 'Tigre Veterano'),
  ('BearCub-Polar', 'Ursinho-polar'),
  ('Bear-Veteran', 'Urso Veterano')
on conflict (id) do update set name = excluded.name;

create table if not exists public.game_universe_catalog (
  id text primary key,
  coming_soon boolean not null default false
);

insert into public.game_universe_catalog (id, coming_soon) values
  ('sala_do_templo_db', false),
  ('konoha_naruto', false),
  ('grand_line_one_piece', false),
  ('soul_society_bleach', false),
  ('escola_jujutsu_jjk', false),
  ('ilha_paradis_aot', false),
  ('greed_island_hxh', false),
  ('ua_high_bnha', false),
  ('aureole_frieren', false),
  ('o_eclipse_berserk', false),
  ('sede_fairy_tail_ft', false),
  ('doze_casas_cdz', false),
  ('mystery_universe_soon', true)
on conflict (id) do update set coming_soon = excluded.coming_soon;

create table if not exists public.game_universe_cards (
  id text primary key,
  universe_id text not null references public.game_universe_catalog(id) on delete cascade,
  name text not null,
  rarity text not null,
  str integer not null default 0,
  int integer not null default 0,
  con integer not null default 0,
  per integer not null default 0,
  boss_damage_pct numeric not null default 0,
  gold_pct numeric not null default 0,
  skill_damage_pct numeric not null default 0,
  crit_chance_pct numeric not null default 0,
  drop_chance_pct numeric not null default 0,
  assist_pct numeric not null default 0,
  fragments_pct numeric not null default 0,
  stamina_mitigation_pct numeric not null default 0
);

insert into public.game_universe_cards (id, universe_id, name, rarity, str, int, con, per, boss_damage_pct, gold_pct, skill_damage_pct, crit_chance_pct, drop_chance_pct, assist_pct, fragments_pct, stamina_mitigation_pct) values
  ('db_goku', 'sala_do_templo_db', 'Goku', 'legendary', 8, 0, 0, 0, 7, 0, 0, 0, 0, 0, 0, 0),
  ('db_vegeta', 'sala_do_templo_db', 'Vegeta', 'legendary', 8, 0, 0, 0, 7, 0, 0, 0, 0, 0, 0, 0),
  ('db_gohan', 'sala_do_templo_db', 'Gohan', 'epic', 6, 0, 0, 0, 5, 0, 0, 0, 0, 0, 0, 0),
  ('db_frieza', 'sala_do_templo_db', 'Frieza', 'epic', 0, 6, 0, 0, 0, 0, 5, 0, 0, 0, 0, 0),
  ('db_beerus', 'sala_do_templo_db', 'Beerus', 'epic', 0, 0, 0, 6, 5, 0, 0, 0, 0, 0, 0, 0),
  ('db_piccolo', 'sala_do_templo_db', 'Piccolo', 'rare', 0, 4, 0, 0, 0, 0, 0, 0, 0, 4, 0, 0),
  ('db_trunks', 'sala_do_templo_db', 'Trunks', 'rare', 0, 0, 0, 4, 4, 0, 0, 0, 0, 0, 0, 0),
  ('db_broly', 'sala_do_templo_db', 'Broly', 'rare', 4, 0, 0, 0, 4, 0, 0, 0, 0, 0, 0, 0),
  ('db_cell', 'sala_do_templo_db', 'Cell', 'rare', 0, 4, 0, 0, 0, 0, 4, 0, 0, 0, 0, 0),
  ('db_buu', 'sala_do_templo_db', 'Majin Buu', 'uncommon', 0, 0, 3, 0, 0, 0, 0, 0, 0, 3, 0, 0),
  ('db_android18', 'sala_do_templo_db', 'Android 18', 'uncommon', 0, 0, 0, 3, 0, 0, 0, 3, 0, 0, 0, 0),
  ('db_android17', 'sala_do_templo_db', 'Android 17', 'uncommon', 0, 0, 3, 0, 0, 0, 0, 0, 0, 0, 0, 3),
  ('db_whis', 'sala_do_templo_db', 'Whis', 'uncommon', 0, 3, 0, 0, 0, 0, 0, 0, 0, 3, 0, 0),
  ('db_gokublack', 'sala_do_templo_db', 'Goku Black', 'uncommon', 0, 3, 0, 0, 0, 0, 3, 0, 0, 0, 0, 0),
  ('db_krillin', 'sala_do_templo_db', 'Krillin', 'common', 0, 0, 0, 2, 0, 0, 0, 0, 0, 2, 0, 0),
  ('db_bulma', 'sala_do_templo_db', 'Bulma', 'common', 0, 0, 0, 2, 0, 2, 0, 0, 0, 0, 0, 0),
  ('db_roshi', 'sala_do_templo_db', 'Master Roshi', 'common', 0, 2, 0, 0, 0, 0, 0, 0, 0, 2, 0, 0),
  ('db_tien', 'sala_do_templo_db', 'Tien Shinhan', 'common', 2, 0, 0, 0, 0, 0, 0, 2, 0, 0, 0, 0),
  ('db_goten', 'sala_do_templo_db', 'Goten', 'common', 0, 0, 0, 2, 0, 0, 0, 2, 0, 0, 0, 0),
  ('db_yamcha', 'sala_do_templo_db', 'Yamcha', 'common', 0, 0, 0, 2, 0, 2, 0, 0, 0, 0, 0, 0),
  ('nar_naruto', 'konoha_naruto', 'Naruto Uzumaki', 'legendary', 8, 0, 0, 0, 7, 0, 0, 0, 0, 0, 0, 0),
  ('nar_madara', 'konoha_naruto', 'Madara Uchiha', 'legendary', 0, 8, 0, 0, 7, 0, 0, 0, 0, 0, 0, 0),
  ('nar_sasuke', 'konoha_naruto', 'Sasuke Uchiha', 'epic', 0, 0, 0, 6, 0, 0, 5, 0, 0, 0, 0, 0),
  ('nar_itachi', 'konoha_naruto', 'Itachi Uchiha', 'epic', 0, 6, 0, 0, 0, 0, 0, 5, 0, 0, 0, 0),
  ('nar_minato', 'konoha_naruto', 'Minato Namikaze', 'epic', 0, 0, 0, 6, 0, 0, 0, 5, 0, 0, 0, 0),
  ('nar_kakashi', 'konoha_naruto', 'Kakashi Hatake', 'rare', 0, 4, 0, 0, 0, 0, 4, 0, 0, 0, 0, 0),
  ('nar_jiraiya', 'konoha_naruto', 'Jiraiya', 'rare', 0, 4, 0, 0, 0, 0, 0, 0, 0, 4, 0, 0),
  ('nar_pain', 'konoha_naruto', 'Pain (Nagato)', 'rare', 0, 4, 0, 0, 0, 0, 4, 0, 0, 0, 0, 0),
  ('nar_obito', 'konoha_naruto', 'Obito Uchiha', 'rare', 0, 4, 0, 0, 0, 0, 0, 0, 0, 0, 4, 0),
  ('nar_gaara', 'konoha_naruto', 'Gaara', 'uncommon', 0, 0, 3, 0, 0, 0, 0, 0, 0, 0, 0, 3),
  ('nar_guy', 'konoha_naruto', 'Might Guy', 'uncommon', 3, 0, 0, 0, 3, 0, 0, 0, 0, 0, 0, 0),
  ('nar_tsunade', 'konoha_naruto', 'Tsunade', 'uncommon', 0, 0, 3, 0, 0, 0, 0, 0, 0, 3, 0, 0),
  ('nar_orochimaru', 'konoha_naruto', 'Orochimaru', 'uncommon', 0, 3, 0, 0, 0, 0, 0, 0, 0, 0, 3, 0),
  ('nar_shikamaru', 'konoha_naruto', 'Shikamaru Nara', 'uncommon', 0, 3, 0, 0, 0, 3, 0, 0, 0, 0, 0, 0),
  ('nar_sakura', 'konoha_naruto', 'Sakura Haruno', 'common', 0, 0, 2, 0, 0, 0, 0, 0, 0, 2, 0, 0),
  ('nar_lee', 'konoha_naruto', 'Rock Lee', 'common', 2, 0, 0, 0, 0, 0, 0, 2, 0, 0, 0, 0),
  ('nar_hinata', 'konoha_naruto', 'Hinata Hyuga', 'common', 0, 0, 0, 2, 0, 0, 0, 0, 0, 2, 0, 0),
  ('nar_neji', 'konoha_naruto', 'Neji Hyuga', 'common', 0, 0, 0, 2, 0, 0, 0, 2, 0, 0, 0, 0),
  ('nar_deidara', 'konoha_naruto', 'Deidara', 'common', 0, 2, 0, 0, 0, 0, 2, 0, 0, 0, 0, 0),
  ('nar_bee', 'konoha_naruto', 'Killer Bee', 'common', 2, 0, 0, 0, 0, 2, 0, 0, 0, 0, 0, 0),
  ('op_luffy', 'grand_line_one_piece', 'Monkey D. Luffy', 'legendary', 8, 0, 0, 0, 7, 0, 0, 0, 0, 0, 0, 0),
  ('op_shanks', 'grand_line_one_piece', 'Shanks', 'legendary', 0, 0, 0, 8, 7, 0, 0, 0, 0, 0, 0, 0),
  ('op_zoro', 'grand_line_one_piece', 'Roronoa Zoro', 'epic', 6, 0, 0, 0, 5, 0, 0, 0, 0, 0, 0, 0),
  ('op_whitebeard', 'grand_line_one_piece', 'Edward Newgate (Barba Branca)', 'epic', 6, 0, 0, 0, 5, 0, 0, 0, 0, 0, 0, 0),
  ('op_kaido', 'grand_line_one_piece', 'Kaido', 'epic', 6, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 5),
  ('op_law', 'grand_line_one_piece', 'Trafalgar Law', 'rare', 0, 4, 0, 0, 0, 0, 4, 0, 0, 0, 0, 0),
  ('op_ace', 'grand_line_one_piece', 'Portgas D. Ace', 'rare', 0, 4, 0, 0, 0, 0, 4, 0, 0, 0, 0, 0),
  ('op_mihawk', 'grand_line_one_piece', 'Dracule Mihawk', 'rare', 0, 0, 0, 4, 0, 0, 0, 4, 0, 0, 0, 0),
  ('op_sanji', 'grand_line_one_piece', 'Sanji', 'rare', 0, 0, 0, 4, 0, 0, 0, 4, 0, 0, 0, 0),
  ('op_robin', 'grand_line_one_piece', 'Nico Robin', 'uncommon', 0, 3, 0, 0, 0, 0, 0, 0, 0, 0, 3, 0),
  ('op_hancock', 'grand_line_one_piece', 'Boa Hancock', 'uncommon', 0, 0, 0, 3, 0, 0, 0, 3, 0, 0, 0, 0),
  ('op_sabo', 'grand_line_one_piece', 'Sabo', 'uncommon', 3, 0, 0, 0, 0, 0, 3, 0, 0, 0, 0, 0),
  ('op_doflamingo', 'grand_line_one_piece', 'Donquixote Doflamingo', 'uncommon', 0, 3, 0, 0, 0, 0, 3, 0, 0, 0, 0, 0),
  ('op_jinbe', 'grand_line_one_piece', 'Jinbe', 'uncommon', 0, 0, 3, 0, 0, 0, 0, 0, 0, 3, 0, 0),
  ('op_nami', 'grand_line_one_piece', 'Nami', 'common', 0, 0, 0, 2, 0, 2, 0, 0, 0, 0, 0, 0),
  ('op_chopper', 'grand_line_one_piece', 'Tony Tony Chopper', 'common', 0, 0, 2, 0, 0, 0, 0, 0, 0, 2, 0, 0),
  ('op_usopp', 'grand_line_one_piece', 'Usopp', 'common', 0, 0, 0, 2, 0, 0, 0, 2, 0, 0, 0, 0),
  ('op_franky', 'grand_line_one_piece', 'Franky', 'common', 0, 0, 2, 0, 0, 0, 0, 0, 0, 0, 2, 0),
  ('op_brook', 'grand_line_one_piece', 'Brook', 'common', 0, 2, 0, 0, 0, 0, 0, 0, 0, 2, 0, 0),
  ('op_buggy', 'grand_line_one_piece', 'Buggy', 'common', 0, 0, 0, 2, 0, 2, 0, 0, 0, 0, 0, 0),
  ('bleach_ichigo', 'soul_society_bleach', 'Ichigo Kurosaki', 'legendary', 8, 0, 0, 0, 7, 0, 0, 0, 0, 0, 0, 0),
  ('bleach_aizen', 'soul_society_bleach', 'Sosuke Aizen', 'legendary', 0, 8, 0, 0, 0, 0, 7, 0, 0, 0, 0, 0),
  ('bleach_yamamoto', 'soul_society_bleach', 'Genryusai Yamamoto', 'epic', 6, 0, 0, 0, 5, 0, 0, 0, 0, 0, 0, 0),
  ('bleach_kenpachi', 'soul_society_bleach', 'Kenpachi Zaraki', 'epic', 6, 0, 0, 0, 5, 0, 0, 0, 0, 0, 0, 0),
  ('bleach_byakuya', 'soul_society_bleach', 'Byakuya Kuchiki', 'epic', 0, 0, 0, 6, 5, 0, 0, 0, 0, 0, 0, 0),
  ('bleach_hitsugaya', 'soul_society_bleach', 'Toshiro Hitsugaya', 'rare', 0, 4, 0, 0, 0, 0, 4, 0, 0, 0, 0, 0),
  ('bleach_urahara', 'soul_society_bleach', 'Kisuke Urahara', 'rare', 0, 4, 0, 0, 0, 4, 0, 0, 0, 0, 0, 0),
  ('bleach_yoruichi', 'soul_society_bleach', 'Yoruichi Shihouin', 'rare', 0, 0, 0, 4, 0, 0, 0, 4, 0, 0, 0, 0),
  ('bleach_ulquiorra', 'soul_society_bleach', 'Ulquiorra Cifer', 'rare', 0, 4, 0, 0, 0, 0, 4, 0, 0, 0, 0, 0),
  ('bleach_kyoraku', 'soul_society_bleach', 'Shunsui Kyoraku', 'uncommon', 0, 0, 0, 3, 0, 3, 0, 0, 0, 0, 0, 0),
  ('bleach_grimmjow', 'soul_society_bleach', 'Grimmjow Jaegerjaquez', 'uncommon', 3, 0, 0, 0, 0, 0, 0, 3, 0, 0, 0, 0),
  ('bleach_gin', 'soul_society_bleach', 'Gin Ichimaru', 'uncommon', 0, 0, 0, 3, 0, 0, 0, 3, 0, 0, 0, 0),
  ('bleach_rukia', 'soul_society_bleach', 'Rukia Kuchiki', 'uncommon', 0, 3, 0, 0, 0, 0, 0, 0, 0, 3, 0, 0),
  ('bleach_renji', 'soul_society_bleach', 'Renji Abarai', 'uncommon', 3, 0, 0, 0, 3, 0, 0, 0, 0, 0, 0, 0),
  ('bleach_uryu', 'soul_society_bleach', 'Uryu Ishida', 'common', 0, 0, 0, 2, 2, 0, 0, 0, 0, 0, 0, 0),
  ('bleach_orihime', 'soul_society_bleach', 'Orihime Inoue', 'common', 0, 0, 2, 0, 0, 0, 0, 0, 0, 2, 0, 0),
  ('bleach_chad', 'soul_society_bleach', 'Yasutora Sado (Chad)', 'common', 0, 0, 2, 0, 0, 0, 0, 0, 0, 0, 0, 2),
  ('bleach_rangiku', 'soul_society_bleach', 'Rangiku Matsumoto', 'common', 0, 0, 0, 2, 0, 2, 0, 0, 0, 0, 0, 0),
  ('bleach_ikkaku', 'soul_society_bleach', 'Ikkaku Madarame', 'common', 2, 0, 0, 0, 2, 0, 0, 0, 0, 0, 0, 0),
  ('bleach_mayuri', 'soul_society_bleach', 'Mayuri Kurotsuchi', 'common', 0, 2, 0, 0, 0, 0, 0, 0, 0, 0, 2, 0),
  ('jjk_gojo', 'escola_jujutsu_jjk', 'Satoru Gojo', 'legendary', 0, 8, 0, 0, 0, 0, 7, 0, 0, 0, 0, 0),
  ('jjk_sukuna', 'escola_jujutsu_jjk', 'Ryomen Sukuna', 'legendary', 8, 0, 0, 0, 7, 0, 0, 0, 0, 0, 0, 0),
  ('jjk_itadori', 'escola_jujutsu_jjk', 'Yuji Itadori', 'epic', 6, 0, 0, 0, 0, 0, 0, 5, 0, 0, 0, 0),
  ('jjk_yuta', 'escola_jujutsu_jjk', 'Yuta Okkotsu', 'epic', 0, 6, 0, 0, 5, 0, 0, 0, 0, 0, 0, 0),
  ('jjk_toji', 'escola_jujutsu_jjk', 'Toji Fushiguro', 'epic', 0, 0, 0, 6, 0, 0, 0, 5, 0, 0, 0, 0),
  ('jjk_megumi', 'escola_jujutsu_jjk', 'Megumi Fushiguro', 'rare', 0, 4, 0, 0, 0, 0, 0, 0, 0, 4, 0, 0),
  ('jjk_geto', 'escola_jujutsu_jjk', 'Suguru Geto', 'rare', 0, 4, 0, 0, 0, 0, 0, 0, 0, 0, 4, 0),
  ('jjk_nanami', 'escola_jujutsu_jjk', 'Kento Nanami', 'rare', 0, 0, 0, 4, 0, 0, 0, 4, 0, 0, 0, 0),
  ('jjk_maki', 'escola_jujutsu_jjk', 'Maki Zenin', 'rare', 4, 0, 0, 0, 4, 0, 0, 0, 0, 0, 0, 0),
  ('jjk_nobara', 'escola_jujutsu_jjk', 'Nobara Kugisaki', 'uncommon', 0, 0, 0, 3, 0, 0, 3, 0, 0, 0, 0, 0),
  ('jjk_todo', 'escola_jujutsu_jjk', 'Aoi Todo', 'uncommon', 3, 0, 0, 0, 0, 0, 0, 0, 0, 3, 0, 0),
  ('jjk_choso', 'escola_jujutsu_jjk', 'Choso', 'uncommon', 0, 3, 0, 0, 0, 0, 3, 0, 0, 0, 0, 0),
  ('jjk_mahito', 'escola_jujutsu_jjk', 'Mahito', 'uncommon', 0, 3, 0, 0, 0, 0, 3, 0, 0, 0, 0, 0),
  ('jjk_jogo', 'escola_jujutsu_jjk', 'Jogo', 'uncommon', 0, 3, 0, 0, 3, 0, 0, 0, 0, 0, 0, 0),
  ('jjk_inumaki', 'escola_jujutsu_jjk', 'Toge Inumaki', 'common', 0, 2, 0, 0, 0, 0, 0, 0, 0, 2, 0, 0),
  ('jjk_panda', 'escola_jujutsu_jjk', 'Panda', 'common', 0, 0, 2, 0, 0, 0, 0, 0, 0, 0, 0, 2),
  ('jjk_meimei', 'escola_jujutsu_jjk', 'Mei Mei', 'common', 0, 0, 0, 2, 0, 2, 0, 0, 0, 0, 0, 0),
  ('jjk_shoko', 'escola_jujutsu_jjk', 'Shoko Ieiri', 'common', 0, 0, 2, 0, 0, 0, 0, 0, 0, 2, 0, 0),
  ('jjk_miwa', 'escola_jujutsu_jjk', 'Kasumi Miwa', 'common', 0, 0, 0, 2, 0, 2, 0, 0, 0, 0, 0, 0),
  ('jjk_hanami', 'escola_jujutsu_jjk', 'Hanami', 'common', 0, 0, 2, 0, 0, 0, 0, 0, 0, 0, 0, 2),
  ('aot_levi', 'ilha_paradis_aot', 'Levi Ackerman', 'legendary', 0, 0, 0, 8, 7, 0, 0, 0, 0, 0, 0, 0),
  ('aot_eren', 'ilha_paradis_aot', 'Eren Yeager', 'legendary', 8, 0, 0, 0, 7, 0, 0, 0, 0, 0, 0, 0),
  ('aot_mikasa', 'ilha_paradis_aot', 'Mikasa Ackerman', 'epic', 6, 0, 0, 0, 5, 0, 0, 0, 0, 0, 0, 0),
  ('aot_erwin', 'ilha_paradis_aot', 'Erwin Smith', 'epic', 6, 0, 0, 0, 0, 0, 0, 0, 0, 5, 0, 0),
  ('aot_armin', 'ilha_paradis_aot', 'Armin Arlert', 'epic', 0, 6, 0, 0, 0, 0, 5, 0, 0, 0, 0, 0),
  ('aot_hange', 'ilha_paradis_aot', 'Hange Zoe', 'rare', 0, 4, 0, 0, 0, 0, 0, 0, 0, 0, 4, 0),
  ('aot_reiner', 'ilha_paradis_aot', 'Reiner Braun', 'rare', 0, 0, 4, 0, 0, 0, 0, 0, 0, 0, 0, 4),
  ('aot_zeke', 'ilha_paradis_aot', 'Zeke Yeager', 'rare', 0, 4, 0, 0, 0, 0, 4, 0, 0, 0, 0, 0),
  ('aot_annie', 'ilha_paradis_aot', 'Annie Leonhart', 'rare', 0, 0, 0, 4, 0, 0, 0, 4, 0, 0, 0, 0),
  ('aot_jean', 'ilha_paradis_aot', 'Jean Kirstein', 'uncommon', 0, 0, 0, 3, 0, 0, 0, 0, 0, 3, 0, 0),
  ('aot_sasha', 'ilha_paradis_aot', 'Sasha Braus', 'uncommon', 0, 0, 0, 3, 0, 3, 0, 0, 0, 0, 0, 0),
  ('aot_historia', 'ilha_paradis_aot', 'Historia Reiss', 'uncommon', 0, 0, 3, 0, 0, 3, 0, 0, 0, 0, 0, 0),
  ('aot_bertholdt', 'ilha_paradis_aot', 'Bertholdt Hoover', 'uncommon', 0, 0, 3, 0, 3, 0, 0, 0, 0, 0, 0, 0),
  ('aot_ymir', 'ilha_paradis_aot', 'Ymir', 'uncommon', 0, 0, 0, 3, 0, 0, 0, 3, 0, 0, 0, 0),
  ('aot_connie', 'ilha_paradis_aot', 'Connie Springer', 'common', 0, 0, 0, 2, 0, 0, 0, 0, 0, 0, 0, 2),
  ('aot_pieck', 'ilha_paradis_aot', 'Pieck Finger', 'common', 0, 2, 0, 0, 0, 0, 0, 0, 0, 2, 0, 0),
  ('aot_porco', 'ilha_paradis_aot', 'Porco Galliard', 'common', 2, 0, 0, 0, 0, 0, 0, 2, 0, 0, 0, 0),
  ('aot_falco', 'ilha_paradis_aot', 'Falco Grice', 'common', 0, 0, 2, 0, 0, 0, 0, 0, 0, 2, 0, 0),
  ('aot_gabi', 'ilha_paradis_aot', 'Gabi Braun', 'common', 0, 0, 0, 2, 0, 0, 0, 2, 0, 0, 0, 0),
  ('aot_kenny', 'ilha_paradis_aot', 'Kenny Ackerman', 'common', 2, 0, 0, 0, 0, 2, 0, 0, 0, 0, 0, 0),
  ('hxh_meruem', 'greed_island_hxh', 'Meruem', 'legendary', 8, 0, 0, 0, 7, 0, 0, 0, 0, 0, 0, 0),
  ('hxh_netero', 'greed_island_hxh', 'Isaac Netero', 'legendary', 8, 0, 0, 0, 7, 0, 0, 0, 0, 0, 0, 0),
  ('hxh_killua', 'greed_island_hxh', 'Killua Zoldyck', 'epic', 0, 0, 0, 6, 0, 0, 0, 5, 0, 0, 0, 0),
  ('hxh_gon', 'greed_island_hxh', 'Gon Freecss', 'epic', 6, 0, 0, 0, 5, 0, 0, 0, 0, 0, 0, 0),
  ('hxh_hisoka', 'greed_island_hxh', 'Hisoka Morow', 'epic', 0, 0, 0, 6, 0, 0, 5, 0, 0, 0, 0, 0),
  ('hxh_kurapika', 'greed_island_hxh', 'Kurapika', 'rare', 0, 4, 0, 0, 0, 0, 4, 0, 0, 0, 0, 0),
  ('hxh_chrollo', 'greed_island_hxh', 'Chrollo Lucilfer', 'rare', 0, 4, 0, 0, 0, 0, 0, 0, 0, 0, 4, 0),
  ('hxh_pitou', 'greed_island_hxh', 'Neferpitou', 'rare', 0, 0, 0, 4, 0, 0, 4, 0, 0, 0, 0, 0),
  ('hxh_ging', 'greed_island_hxh', 'Ging Freecss', 'rare', 0, 4, 0, 0, 0, 4, 0, 0, 0, 0, 0, 0),
  ('hxh_biscuit', 'greed_island_hxh', 'Biscuit Krueger', 'uncommon', 0, 0, 3, 0, 0, 0, 0, 0, 0, 3, 0, 0),
  ('hxh_feitan', 'greed_island_hxh', 'Feitan Portor', 'uncommon', 0, 0, 0, 3, 0, 0, 3, 0, 0, 0, 0, 0),
  ('hxh_illumi', 'greed_island_hxh', 'Illumi Zoldyck', 'uncommon', 0, 3, 0, 0, 0, 0, 0, 3, 0, 0, 0, 0),
  ('hxh_morel', 'greed_island_hxh', 'Morel Mackernasey', 'uncommon', 0, 0, 3, 0, 0, 0, 0, 0, 0, 3, 0, 0),
  ('hxh_kite', 'greed_island_hxh', 'Kite', 'uncommon', 0, 0, 0, 3, 0, 0, 0, 3, 0, 0, 0, 0),
  ('hxh_leorio', 'greed_island_hxh', 'Leorio Paradinight', 'common', 0, 0, 2, 0, 0, 2, 0, 0, 0, 0, 0, 0),
  ('hxh_knuckle', 'greed_island_hxh', 'Knuckle Bine', 'common', 2, 0, 0, 0, 0, 0, 0, 0, 0, 2, 0, 0),
  ('hxh_machi', 'greed_island_hxh', 'Machi Komacine', 'common', 0, 2, 0, 0, 0, 0, 0, 0, 0, 2, 0, 0),
  ('hxh_shalnark', 'greed_island_hxh', 'Shalnark', 'common', 0, 2, 0, 0, 0, 0, 0, 0, 0, 0, 2, 0),
  ('hxh_uvogin', 'greed_island_hxh', 'Uvogin', 'common', 2, 0, 0, 0, 2, 0, 0, 0, 0, 0, 0, 0),
  ('hxh_alluka', 'greed_island_hxh', 'Alluka Zoldyck', 'common', 0, 0, 0, 2, 0, 2, 0, 0, 0, 0, 0, 0),
  ('bnha_midoriya', 'ua_high_bnha', 'Izuku Midoriya', 'legendary', 8, 0, 0, 0, 7, 0, 0, 0, 0, 0, 0, 0),
  ('bnha_allmight', 'ua_high_bnha', 'All Might', 'legendary', 0, 0, 8, 0, 7, 0, 0, 0, 0, 0, 0, 0),
  ('bnha_bakugo', 'ua_high_bnha', 'Katsuki Bakugo', 'epic', 6, 0, 0, 0, 0, 0, 0, 5, 0, 0, 0, 0),
  ('bnha_todoroki', 'ua_high_bnha', 'Shoto Todoroki', 'epic', 0, 6, 0, 0, 0, 0, 5, 0, 0, 0, 0, 0),
  ('bnha_shigaraki', 'ua_high_bnha', 'Tomura Shigaraki', 'epic', 0, 6, 0, 0, 5, 0, 0, 0, 0, 0, 0, 0),
  ('bnha_afo', 'ua_high_bnha', 'All For One', 'rare', 0, 4, 0, 0, 0, 0, 4, 0, 0, 0, 0, 0),
  ('bnha_endeavor', 'ua_high_bnha', 'Endeavor', 'rare', 4, 0, 0, 0, 4, 0, 0, 0, 0, 0, 0, 0),
  ('bnha_aizawa', 'ua_high_bnha', 'Shota Aizawa', 'rare', 0, 0, 0, 4, 0, 0, 0, 0, 0, 4, 0, 0),
  ('bnha_hawks', 'ua_high_bnha', 'Hawks', 'rare', 0, 0, 0, 4, 0, 0, 0, 4, 0, 0, 0, 0),
  ('bnha_mirko', 'ua_high_bnha', 'Mirko', 'uncommon', 3, 0, 0, 0, 0, 0, 0, 3, 0, 0, 0, 0),
  ('bnha_tokoyami', 'ua_high_bnha', 'Fumikage Tokoyami', 'uncommon', 0, 3, 0, 0, 0, 0, 3, 0, 0, 0, 0, 0),
  ('bnha_dabi', 'ua_high_bnha', 'Dabi', 'uncommon', 0, 3, 0, 0, 3, 0, 0, 0, 0, 0, 0, 0),
  ('bnha_toga', 'ua_high_bnha', 'Himiko Toga', 'uncommon', 0, 0, 0, 3, 0, 0, 0, 0, 3, 0, 0, 0),
  ('bnha_mirio', 'ua_high_bnha', 'Mirio Togata', 'uncommon', 0, 0, 3, 0, 0, 0, 0, 0, 0, 0, 0, 3),
  ('bnha_uraraka', 'ua_high_bnha', 'Ochaco Uraraka', 'common', 0, 0, 2, 0, 0, 0, 0, 0, 0, 2, 0, 0),
  ('bnha_kirishima', 'ua_high_bnha', 'Eijiro Kirishima', 'common', 0, 0, 2, 0, 0, 0, 0, 0, 0, 0, 0, 2),
  ('bnha_iida', 'ua_high_bnha', 'Tenya Iida', 'common', 0, 0, 0, 2, 0, 0, 0, 0, 0, 2, 0, 0),
  ('bnha_tsuyu', 'ua_high_bnha', 'Tsuyu Asui', 'common', 0, 0, 2, 0, 0, 0, 0, 0, 2, 0, 0, 0),
  ('bnha_kaminari', 'ua_high_bnha', 'Denki Kaminari', 'common', 0, 2, 0, 0, 0, 0, 2, 0, 0, 0, 0, 0),
  ('bnha_yaoyorozu', 'ua_high_bnha', 'Momo Yaoyorozu', 'common', 0, 2, 0, 0, 0, 2, 0, 0, 0, 0, 0, 0),
  ('fri_frieren', 'aureole_frieren', 'Frieren', 'legendary', 0, 8, 0, 0, 0, 0, 7, 0, 0, 0, 0, 0),
  ('fri_himmel', 'aureole_frieren', 'Himmel', 'legendary', 8, 0, 0, 0, 7, 0, 0, 0, 0, 0, 0, 0),
  ('fri_fern', 'aureole_frieren', 'Fern', 'epic', 0, 6, 0, 0, 0, 0, 5, 0, 0, 0, 0, 0),
  ('fri_serie', 'aureole_frieren', 'Serie', 'epic', 0, 6, 0, 0, 5, 0, 0, 0, 0, 0, 0, 0),
  ('fri_flamme', 'aureole_frieren', 'Flamme', 'epic', 0, 6, 0, 0, 0, 0, 0, 5, 0, 0, 0, 0),
  ('fri_stark', 'aureole_frieren', 'Stark', 'rare', 4, 0, 0, 0, 4, 0, 0, 0, 0, 0, 0, 0),
  ('fri_eisen', 'aureole_frieren', 'Eisen', 'rare', 0, 0, 4, 0, 0, 0, 0, 0, 0, 0, 0, 4),
  ('fri_heiter', 'aureole_frieren', 'Heiter', 'rare', 0, 0, 4, 0, 0, 0, 0, 0, 0, 4, 0, 0),
  ('fri_ubel', 'aureole_frieren', 'Übel', 'rare', 0, 0, 0, 4, 0, 0, 0, 4, 0, 0, 0, 0),
  ('fri_denken', 'aureole_frieren', 'Denken', 'uncommon', 0, 3, 0, 0, 3, 0, 0, 0, 0, 0, 0, 0),
  ('fri_aura', 'aureole_frieren', 'Aura', 'uncommon', 0, 3, 0, 0, 0, 0, 3, 0, 0, 0, 0, 0),
  ('fri_sein', 'aureole_frieren', 'Sein', 'uncommon', 0, 0, 3, 0, 0, 0, 0, 0, 0, 3, 0, 0),
  ('fri_sense', 'aureole_frieren', 'Sense', 'uncommon', 0, 0, 0, 3, 0, 0, 0, 0, 0, 0, 0, 3),
  ('fri_kraft', 'aureole_frieren', 'Kraft', 'uncommon', 3, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 3),
  ('fri_methode', 'aureole_frieren', 'Methode', 'common', 0, 0, 0, 2, 0, 0, 0, 0, 0, 2, 0, 0),
  ('fri_wirbel', 'aureole_frieren', 'Wirbel', 'common', 2, 0, 0, 0, 0, 0, 0, 2, 0, 0, 0, 0),
  ('fri_land', 'aureole_frieren', 'Land', 'common', 0, 2, 0, 0, 0, 2, 0, 0, 0, 0, 0, 0),
  ('fri_lawine', 'aureole_frieren', 'Lawine', 'common', 0, 2, 0, 0, 0, 0, 2, 0, 0, 0, 0, 0),
  ('fri_kanne', 'aureole_frieren', 'Kanne', 'common', 0, 0, 0, 2, 0, 0, 0, 0, 2, 0, 0, 0),
  ('fri_laufen', 'aureole_frieren', 'Laufen', 'common', 0, 0, 0, 2, 0, 0, 0, 0, 0, 0, 2, 0),
  ('bsk_guts', 'o_eclipse_berserk', 'Guts', 'legendary', 8, 0, 0, 0, 7, 0, 0, 0, 0, 0, 0, 0),
  ('bsk_griffith', 'o_eclipse_berserk', 'Griffith', 'legendary', 0, 0, 0, 8, 7, 0, 0, 0, 0, 0, 0, 0),
  ('bsk_skull_knight', 'o_eclipse_berserk', 'Skull Knight', 'epic', 0, 0, 6, 0, 5, 0, 0, 0, 0, 0, 0, 0),
  ('bsk_zodd', 'o_eclipse_berserk', 'Nosferatu Zodd', 'epic', 6, 0, 0, 0, 0, 0, 0, 5, 0, 0, 0, 0),
  ('bsk_schierke', 'o_eclipse_berserk', 'Schierke', 'epic', 0, 6, 0, 0, 0, 0, 5, 0, 0, 0, 0, 0),
  ('bsk_casca', 'o_eclipse_berserk', 'Casca', 'rare', 4, 0, 0, 0, 0, 0, 0, 0, 0, 4, 0, 0),
  ('bsk_serpico', 'o_eclipse_berserk', 'Serpico', 'rare', 0, 0, 0, 4, 0, 0, 0, 4, 0, 0, 0, 0),
  ('bsk_void', 'o_eclipse_berserk', 'Void', 'rare', 0, 4, 0, 0, 0, 0, 4, 0, 0, 0, 0, 0),
  ('bsk_slan', 'o_eclipse_berserk', 'Slan', 'rare', 0, 4, 0, 0, 4, 0, 0, 0, 0, 0, 0, 0),
  ('bsk_farnese', 'o_eclipse_berserk', 'Farnese', 'uncommon', 0, 3, 0, 0, 0, 0, 0, 0, 0, 3, 0, 0),
  ('bsk_judeau', 'o_eclipse_berserk', 'Judeau', 'uncommon', 0, 0, 0, 3, 0, 0, 0, 0, 3, 0, 0, 0),
  ('bsk_pippin', 'o_eclipse_berserk', 'Pippin', 'uncommon', 0, 0, 3, 0, 0, 0, 0, 0, 0, 0, 0, 3),
  ('bsk_irvine', 'o_eclipse_berserk', 'Irvine', 'uncommon', 0, 0, 0, 3, 0, 0, 0, 3, 0, 0, 0, 0),
  ('bsk_silat', 'o_eclipse_berserk', 'Silat', 'uncommon', 3, 0, 0, 0, 0, 0, 0, 3, 0, 0, 0, 0),
  ('bsk_puck', 'o_eclipse_berserk', 'Puck', 'common', 0, 0, 2, 0, 0, 0, 0, 0, 0, 2, 0, 0),
  ('bsk_isidro', 'o_eclipse_berserk', 'Isidro', 'common', 0, 0, 0, 2, 0, 2, 0, 0, 0, 0, 0, 0),
  ('bsk_rickert', 'o_eclipse_berserk', 'Rickert', 'common', 0, 2, 0, 0, 0, 0, 0, 0, 0, 0, 2, 0),
  ('bsk_godot', 'o_eclipse_berserk', 'Godot', 'common', 0, 0, 2, 0, 0, 0, 0, 0, 0, 0, 2, 0),
  ('bsk_corkus', 'o_eclipse_berserk', 'Corkus', 'common', 0, 0, 0, 2, 0, 2, 0, 0, 0, 0, 0, 0),
  ('bsk_luca', 'o_eclipse_berserk', 'Luca', 'common', 0, 0, 2, 0, 0, 0, 0, 0, 0, 0, 0, 2),
  ('ft_natsu', 'sede_fairy_tail_ft', 'Natsu Dragneel', 'legendary', 8, 0, 0, 0, 7, 0, 0, 0, 0, 0, 0, 0),
  ('ft_erza', 'sede_fairy_tail_ft', 'Erza Scarlet', 'legendary', 0, 0, 8, 0, 7, 0, 0, 0, 0, 0, 0, 0),
  ('ft_zeref', 'sede_fairy_tail_ft', 'Zeref', 'epic', 0, 6, 0, 0, 0, 0, 5, 0, 0, 0, 0, 0),
  ('ft_gildarts', 'sede_fairy_tail_ft', 'Gildarts Clive', 'epic', 6, 0, 0, 0, 5, 0, 0, 0, 0, 0, 0, 0),
  ('ft_laxus', 'sede_fairy_tail_ft', 'Laxus Dreyar', 'epic', 0, 6, 0, 0, 0, 0, 0, 5, 0, 0, 0, 0),
  ('ft_gray', 'sede_fairy_tail_ft', 'Gray Fullbuster', 'rare', 0, 4, 0, 0, 0, 0, 4, 0, 0, 0, 0, 0),
  ('ft_lucy', 'sede_fairy_tail_ft', 'Lucy Heartfilia', 'rare', 0, 0, 0, 4, 0, 0, 0, 0, 0, 4, 0, 0),
  ('ft_jellal', 'sede_fairy_tail_ft', 'Jellal Fernandes', 'rare', 0, 4, 0, 0, 4, 0, 0, 0, 0, 0, 0, 0),
  ('ft_mavis', 'sede_fairy_tail_ft', 'Mavis Vermillion', 'rare', 0, 4, 0, 0, 0, 0, 0, 0, 0, 4, 0, 0),
  ('ft_gajeel', 'sede_fairy_tail_ft', 'Gajeel Redfox', 'uncommon', 0, 0, 3, 0, 0, 0, 0, 0, 0, 0, 0, 3),
  ('ft_mirajane', 'sede_fairy_tail_ft', 'Mirajane Strauss', 'uncommon', 3, 0, 0, 0, 0, 0, 3, 0, 0, 0, 0, 0),
  ('ft_wendy', 'sede_fairy_tail_ft', 'Wendy Marvell', 'uncommon', 0, 0, 3, 0, 0, 0, 0, 0, 0, 3, 0, 0),
  ('ft_makarov', 'sede_fairy_tail_ft', 'Makarov Dreyar', 'uncommon', 0, 0, 3, 0, 0, 0, 0, 0, 0, 0, 0, 3),
  ('ft_ultear', 'sede_fairy_tail_ft', 'Ultear Milkovich', 'uncommon', 0, 3, 0, 0, 0, 0, 0, 0, 0, 0, 3, 0),
  ('ft_juvia', 'sede_fairy_tail_ft', 'Juvia Lockser', 'common', 0, 2, 0, 0, 0, 0, 2, 0, 0, 0, 0, 0),
  ('ft_happy', 'sede_fairy_tail_ft', 'Happy', 'common', 0, 0, 0, 2, 0, 0, 0, 0, 2, 0, 0, 0),
  ('ft_levy', 'sede_fairy_tail_ft', 'Levy McGarden', 'common', 0, 2, 0, 0, 0, 0, 0, 0, 0, 0, 2, 0),
  ('ft_cana', 'sede_fairy_tail_ft', 'Cana Alberona', 'common', 0, 0, 0, 2, 0, 2, 0, 0, 0, 0, 0, 0),
  ('ft_sting', 'sede_fairy_tail_ft', 'Sting Eucliffe', 'common', 2, 0, 0, 0, 0, 0, 0, 2, 0, 0, 0, 0),
  ('ft_loke', 'sede_fairy_tail_ft', 'Loke', 'common', 0, 0, 0, 2, 0, 0, 0, 2, 0, 0, 0, 0),
  ('cdz_seiya', 'doze_casas_cdz', 'Seiya de Pégaso', 'legendary', 8, 0, 0, 0, 7, 0, 0, 0, 0, 0, 0, 0),
  ('cdz_shaka', 'doze_casas_cdz', 'Shaka de Virgem', 'legendary', 0, 8, 0, 0, 0, 0, 7, 0, 0, 0, 0, 0),
  ('cdz_saga', 'doze_casas_cdz', 'Saga de Gêmeos', 'epic', 0, 6, 0, 0, 5, 0, 0, 0, 0, 0, 0, 0),
  ('cdz_ikki', 'doze_casas_cdz', 'Ikki de Fênix', 'epic', 6, 0, 0, 0, 0, 0, 0, 5, 0, 0, 0, 0),
  ('cdz_dohko', 'doze_casas_cdz', 'Dohko de Libra', 'epic', 0, 0, 6, 0, 0, 0, 0, 0, 0, 0, 0, 5),
  ('cdz_shiryu', 'doze_casas_cdz', 'Shiryu de Dragão', 'rare', 0, 0, 4, 0, 4, 0, 0, 0, 0, 0, 0, 0),
  ('cdz_hyoga', 'doze_casas_cdz', 'Hyoga de Cisne', 'rare', 0, 4, 0, 0, 0, 0, 4, 0, 0, 0, 0, 0),
  ('cdz_mu', 'doze_casas_cdz', 'Mu de Áries', 'rare', 0, 4, 0, 0, 0, 0, 0, 0, 0, 0, 4, 0),
  ('cdz_aiolia', 'doze_casas_cdz', 'Aiolia de Leão', 'rare', 4, 0, 0, 0, 0, 0, 0, 4, 0, 0, 0, 0),
  ('cdz_shun', 'doze_casas_cdz', 'Shun de Andrômeda', 'uncommon', 0, 0, 3, 0, 0, 0, 0, 0, 0, 3, 0, 0),
  ('cdz_saori', 'doze_casas_cdz', 'Saori Kido', 'uncommon', 0, 3, 0, 0, 0, 0, 0, 0, 0, 3, 0, 0),
  ('cdz_camus', 'doze_casas_cdz', 'Camus de Aquário', 'uncommon', 0, 3, 0, 0, 0, 0, 3, 0, 0, 0, 0, 0),
  ('cdz_milo', 'doze_casas_cdz', 'Milo de Escorpião', 'uncommon', 0, 0, 0, 3, 0, 0, 0, 3, 0, 0, 0, 0),
  ('cdz_aioros', 'doze_casas_cdz', 'Aioros de Sagitário', 'uncommon', 0, 0, 0, 3, 3, 0, 0, 0, 0, 0, 0, 0),
  ('cdz_kanon', 'doze_casas_cdz', 'Kanon', 'common', 0, 2, 0, 0, 2, 0, 0, 0, 0, 0, 0, 0),
  ('cdz_shura', 'doze_casas_cdz', 'Shura de Capricórnio', 'common', 2, 0, 0, 0, 0, 0, 0, 2, 0, 0, 0, 0),
  ('cdz_aldebaran', 'doze_casas_cdz', 'Aldebaran de Touro', 'common', 0, 0, 2, 0, 0, 0, 0, 0, 0, 0, 0, 2),
  ('cdz_afrodite', 'doze_casas_cdz', 'Afrodite de Peixes', 'common', 0, 0, 0, 2, 0, 0, 0, 0, 2, 0, 0, 0),
  ('cdz_mascara', 'doze_casas_cdz', 'Máscara da Morte', 'common', 0, 2, 0, 0, 0, 2, 0, 0, 0, 0, 0, 0),
  ('cdz_shaina', 'doze_casas_cdz', 'Shaina de Cobra', 'common', 0, 0, 0, 2, 0, 0, 0, 0, 0, 2, 0, 0)
on conflict (id) do update set universe_id = excluded.universe_id, name = excluded.name, rarity = excluded.rarity, str = excluded.str, int = excluded.int, con = excluded.con, per = excluded.per, boss_damage_pct = excluded.boss_damage_pct, gold_pct = excluded.gold_pct, skill_damage_pct = excluded.skill_damage_pct, crit_chance_pct = excluded.crit_chance_pct, drop_chance_pct = excluded.drop_chance_pct, assist_pct = excluded.assist_pct, fragments_pct = excluded.fragments_pct, stamina_mitigation_pct = excluded.stamina_mitigation_pct;

alter table public.game_boss_catalog enable row level security;
revoke all on public.game_boss_catalog from anon, authenticated;
grant select on public.game_boss_catalog to authenticated;
drop policy if exists "Read catalog game_boss_catalog" on public.game_boss_catalog;
create policy "Read catalog game_boss_catalog" on public.game_boss_catalog for select to authenticated using (true);
alter table public.game_gear_catalog enable row level security;
revoke all on public.game_gear_catalog from anon, authenticated;
grant select on public.game_gear_catalog to authenticated;
drop policy if exists "Read catalog game_gear_catalog" on public.game_gear_catalog;
create policy "Read catalog game_gear_catalog" on public.game_gear_catalog for select to authenticated using (true);
alter table public.game_pet_catalog enable row level security;
revoke all on public.game_pet_catalog from anon, authenticated;
grant select on public.game_pet_catalog to authenticated;
drop policy if exists "Read catalog game_pet_catalog" on public.game_pet_catalog;
create policy "Read catalog game_pet_catalog" on public.game_pet_catalog for select to authenticated using (true);
alter table public.game_universe_catalog enable row level security;
revoke all on public.game_universe_catalog from anon, authenticated;
grant select on public.game_universe_catalog to authenticated;
drop policy if exists "Read catalog game_universe_catalog" on public.game_universe_catalog;
create policy "Read catalog game_universe_catalog" on public.game_universe_catalog for select to authenticated using (true);
alter table public.game_universe_cards enable row level security;
revoke all on public.game_universe_cards from anon, authenticated;
grant select on public.game_universe_cards to authenticated;
drop policy if exists "Read catalog game_universe_cards" on public.game_universe_cards;
create policy "Read catalog game_universe_cards" on public.game_universe_cards for select to authenticated using (true);

create table if not exists public.game_classes (
  id text primary key,
  label text not null,
  subtitle text not null,
  primary_attr text not null,
  tier integer not null default 1,
  family text not null,
  parent_class_id text,
  unlock_level integer not null default 5,
  is_selectable boolean not null default true
);

insert into public.game_classes (id, label, subtitle, primary_attr, tier, family, parent_class_id, unlock_level, is_selectable) values
  ('apprentice', 'Aprendiz', 'Classe Inicial', 'Geral', 0, 'apprentice', null, 1, false),
  ('healer', 'Escudeiro', 'Tank & Suporte', 'CON', 1, 'healer', 'apprentice', 5, true),
  ('warrior', 'Espadachim', 'Lutador / Dano Bruto', 'STR', 1, 'warrior', 'apprentice', 5, true),
  ('rogue', 'Batedor', 'Agilidade & Saque', 'PER', 1, 'rogue', 'apprentice', 5, true),
  ('wizard', 'Noviço Arcano', 'Magia & Mana', 'INT', 1, 'wizard', 'apprentice', 5, true)
on conflict (id) do update set
  label = excluded.label,
  subtitle = excluded.subtitle,
  primary_attr = excluded.primary_attr,
  tier = excluded.tier,
  family = excluded.family,
  parent_class_id = excluded.parent_class_id,
  unlock_level = excluded.unlock_level,
  is_selectable = excluded.is_selectable;

alter table public.game_classes enable row level security;
revoke all on public.game_classes from anon, authenticated;
grant select on public.game_classes to authenticated;
drop policy if exists "Read catalog game_classes" on public.game_classes;
create policy "Read catalog game_classes" on public.game_classes for select to authenticated using (true);

create table if not exists public.game_skills (
  id text primary key,
  class_id text not null references public.game_classes(id) on delete cascade,
  name text not null,
  mp_cost integer not null,
  daily_limit integer,
  is_group boolean not null default false,
  kind text not null
);

insert into public.game_skills (id, class_id, name, mp_cost, daily_limit, is_group, kind) values
  ('improvised_strike', 'apprentice', 'Golpe Improvisado', 14, null, false, 'damage'),
  ('quick_breath', 'apprentice', 'Fôlego Rápido', 14, null, false, 'heal'),
  ('shield_bash', 'healer', 'Golpe de Escudo', 16, null, false, 'damage'),
  ('guild_wall', 'healer', 'Muralha da Guilda', 20, 2, true, 'heal'),
  ('defensive_stance', 'healer', 'Postura Defensiva', 16, null, false, 'stance'),
  ('guild_bastion', 'healer', 'Bastião da Guilda', 24, null, true, 'buff'),
  ('heavy_slash', 'warrior', 'Corte Pesado', 20, null, false, 'damage'),
  ('sure_strike', 'warrior', 'Golpe Certeiro', 18, null, false, 'stance'),
  ('guard_break', 'warrior', 'Quebra-Guarda', 22, null, true, 'damage'),
  ('war_cry', 'warrior', 'Grito de Guerra', 24, null, true, 'buff'),
  ('agile_dash', 'rogue', 'Investida Ágil', 16, null, false, 'damage'),
  ('opportunist_loot', 'rogue', 'Saque Oportunista', 18, 2, false, 'gold'),
  ('shadow_steps', 'rogue', 'Passos Sombrios', 16, null, false, 'stance'),
  ('mark_prey', 'rogue', 'Marcar Presa', 24, null, true, 'buff'),
  ('arcane_bolt', 'wizard', 'Raio Arcano', 18, null, false, 'damage'),
  ('arcane_overcharge', 'wizard', 'Sobrecarga Arcana', 20, null, false, 'stance'),
  ('ethereal_wave', 'wizard', 'Onda Etérea', 24, 2, true, 'heal'),
  ('curse_weakness', 'wizard', 'Maldição da Fraqueza', 20, null, true, 'buff')
on conflict (id) do update set
  class_id = excluded.class_id,
  name = excluded.name,
  mp_cost = excluded.mp_cost,
  daily_limit = excluded.daily_limit,
  is_group = excluded.is_group,
  kind = excluded.kind;

alter table public.game_skills enable row level security;
revoke all on public.game_skills from anon, authenticated;
grant select on public.game_skills to authenticated;
drop policy if exists "Read catalog game_skills" on public.game_skills;
create policy "Read catalog game_skills" on public.game_skills for select to authenticated using (true);


-- ============================================================================
-- HELPERS INTERNOS DE SEGURANÇA, RELÓGIO, ATRIBUTOS, BOSS E REGRAS DO JOGO
-- ============================================================================

create or replace function public.get_server_now()
returns timestamptz
language sql
stable
security definer
set search_path = public, pg_temp
as $$
  select now();
$$;

revoke all on function public.get_server_now() from public;
grant execute on function public.get_server_now() to anon, authenticated;

create or replace function public.current_user_party_id()
returns uuid
language sql
stable
security definer
set search_path = public, pg_temp
as $$
  select party_id from public.profiles where id = auth.uid() limit 1;
$$;

revoke all on function public.current_user_party_id() from public;
grant execute on function public.current_user_party_id() to authenticated;

create or replace function public.internal_safe_timestamptz(p_val text)
returns timestamptz
language plpgsql
immutable
set search_path = public, pg_temp
as $$
begin
  if p_val is null or btrim(p_val) = '' then
    return null;
  end if;
  return p_val::timestamptz;
exception when others then
  return null;
end;
$$;

revoke all on function public.internal_safe_timestamptz(text) from public, anon, authenticated;

create or replace function public.internal_br_day_key(p_ts timestamptz default now())
returns text
language sql
stable
set search_path = public, pg_temp
as $$
  select to_char((p_ts at time zone 'America/Sao_Paulo')::date, 'YYYY-MM-DD');
$$;

revoke all on function public.internal_br_day_key(timestamptz) from public, anon, authenticated;

create or replace function public.internal_br_week_key(p_ts timestamptz default now())
returns text
language sql
stable
set search_path = public, pg_temp
as $$
  select to_char((p_ts at time zone 'America/Sao_Paulo')::date, 'IYYY-"W"IW');
$$;

revoke all on function public.internal_br_week_key(timestamptz) from public, anon, authenticated;

create or replace function public.internal_br_month_key(p_ts timestamptz default now())
returns text
language sql
stable
set search_path = public, pg_temp
as $$
  select to_char((p_ts at time zone 'America/Sao_Paulo')::date, 'YYYY-MM');
$$;

revoke all on function public.internal_br_month_key(timestamptz) from public, anon, authenticated;

create or replace function public.internal_xp_to_next(p_level integer)
returns integer
language sql
immutable
set search_path = public, pg_temp
as $$
  select 350 + (greatest(1, p_level) - 1) * 140 + ((greatest(1, p_level) - 1) * (greatest(1, p_level) - 1)) * 9;
$$;

revoke all on function public.internal_xp_to_next(integer) from public, anon, authenticated;

create or replace function public.internal_level_scale(p_level integer)
returns numeric
language sql
immutable
set search_path = public, pg_temp
as $$
  select 1.0 + least(3.5::numeric, greatest(0, p_level - 1) * 0.055);
$$;

revoke all on function public.internal_level_scale(integer) from public, anon, authenticated;

create or replace function public.internal_quest_scale(p_level integer)
returns numeric
language sql
immutable
set search_path = public, pg_temp
as $$
  select 1.0 + least(2.0::numeric, greatest(0, p_level - 1) * 0.03);
$$;

revoke all on function public.internal_quest_scale(integer) from public, anon, authenticated;

create or replace function public.internal_progressive_boss(p_stage integer)
returns table (
  boss_id text,
  boss_name text,
  boss_sprite text,
  max_hp integer,
  attack integer,
  reward_gold integer,
  reward_xp integer,
  drop_count integer
)
language plpgsql
stable
set search_path = public, pg_temp
as $$
declare
  v_safe_stage integer := greatest(1, p_stage);
  v_total integer;
  v_idx integer;
  v_cycle integer;
  v_base record;
  v_guild_hp_mult numeric;
  v_cycle_hp_mult numeric;
begin
  select count(*) into v_total from public.game_boss_catalog;
  if v_total <= 0 then
    raise exception 'CATALOG_MISSING: game_boss_catalog vazio.';
  end if;
  v_idx := (v_safe_stage - 1) % v_total;
  v_cycle := floor((v_safe_stage - 1)::numeric / v_total)::integer;

  select * into v_base from public.game_boss_catalog where idx = v_idx;
  v_guild_hp_mult := case when v_base.max_hp >= 10000 then 3.0 else 5.5 + v_idx * 0.18 end;
  v_cycle_hp_mult := 1.0 + v_cycle * 0.6;

  boss_id := v_base.id;
  boss_name := case when v_cycle > 0 then v_base.name || ' (Ciclo ' || (v_cycle + 1) || ')' else v_base.name end;
  boss_sprite := v_base.sprite;
  max_hp := round(((v_base.max_hp * v_guild_hp_mult * v_cycle_hp_mult) / 50.0)::numeric)::integer * 50;
  attack := round(((v_base.attack + floor(v_idx * 0.18)) * (1.0 + v_cycle * 0.25))::numeric)::integer;
  reward_gold := round((v_base.reward_gold * 2.5 * (1.0 + v_cycle * 0.4))::numeric)::integer;
  reward_xp := round((v_base.reward_xp * 1.5 * (1.0 + v_cycle * 0.35))::numeric)::integer;
  drop_count := greatest(2, v_base.drop_count + 1);
  return next;
end;
$$;

revoke all on function public.internal_progressive_boss(integer) from public, anon, authenticated;

create or replace function public.internal_boss_at_index_cycle(p_index integer, p_cycle integer)
returns table (
  target_stage integer,
  boss_id text,
  boss_name text,
  boss_sprite text,
  max_hp integer,
  attack integer,
  reward_gold integer,
  reward_xp integer,
  drop_count integer
)
language plpgsql
stable
set search_path = public, pg_temp
as $$
declare
  v_total integer;
  v_idx integer;
  v_cycle integer := greatest(0, p_cycle);
begin
  select count(*) into v_total from public.game_boss_catalog;
  v_idx := ((p_index % v_total) + v_total) % v_total;
  target_stage := v_cycle * v_total + v_idx + 1;
  return query
  select
    target_stage,
    b.boss_id, b.boss_name, b.boss_sprite, b.max_hp, b.attack, b.reward_gold, b.reward_xp, b.drop_count
  from public.internal_progressive_boss(target_stage) b;
end;
$$;

revoke all on function public.internal_boss_at_index_cycle(integer, integer) from public, anon, authenticated;

create or replace function public.internal_deck_bonuses(p_metrics jsonb)
returns jsonb
language plpgsql
stable
set search_path = public, pg_temp
as $$
declare
  v_uni jsonb := coalesce(p_metrics->'universes', '{}'::jsonb);
  v_owned jsonb := coalesce(v_uni->'ownedCards', '{}'::jsonb);
  v_deck jsonb := case when jsonb_typeof(v_uni->'equippedDeck') = 'array' then v_uni->'equippedDeck' else '[]'::jsonb end;
  v_card_id text;
  v_card record;
  v_cnt integer := 0;
  v_str integer := 0;
  v_int integer := 0;
  v_con integer := 0;
  v_per integer := 0;
  v_boss_pct numeric := 0;
  v_gold_pct numeric := 0;
  v_skill_pct numeric := 0;
  v_crit_pct numeric := 0;
  v_drop_pct numeric := 0;
  v_assist_pct numeric := 0;
  v_frag_pct numeric := 0;
  v_stam_pct numeric := 0;
begin
  for v_card_id in select jsonb_array_elements_text(v_deck)
  loop
    exit when v_cnt >= 3;
    v_cnt := v_cnt + 1;
    if coalesce((v_owned ->> v_card_id)::integer, 0) < 1 then
      continue;
    end if;
    select * into v_card from public.game_universe_cards where id = v_card_id;
    if found then
      v_str := v_str + v_card.str;
      v_int := v_int + v_card.int;
      v_con := v_con + v_card.con;
      v_per := v_per + v_card.per;
      v_boss_pct := v_boss_pct + v_card.boss_damage_pct;
      v_gold_pct := v_gold_pct + v_card.gold_pct;
      v_skill_pct := v_skill_pct + v_card.skill_damage_pct;
      v_crit_pct := v_crit_pct + v_card.crit_chance_pct;
      v_drop_pct := v_drop_pct + v_card.drop_chance_pct;
      v_assist_pct := v_assist_pct + v_card.assist_pct;
      v_frag_pct := v_frag_pct + v_card.fragments_pct;
      v_stam_pct := v_stam_pct + v_card.stamina_mitigation_pct;
    end if;
  end loop;

  return jsonb_build_object(
    'str', v_str, 'int', v_int, 'con', v_con, 'per', v_per,
    'bossDamagePct', v_boss_pct,
    'goldPct', v_gold_pct,
    'skillDamagePct', v_skill_pct,
    'critChancePct', v_crit_pct,
    'dropChancePct', v_drop_pct,
    'assistPct', v_assist_pct,
    'fragmentsPct', v_frag_pct,
    'staminaMitigationPct', v_stam_pct
  );
end;
$$;

revoke all on function public.internal_deck_bonuses(jsonb) from public, anon, authenticated;

create or replace function public.internal_class_family(p_hero_class text)
returns text
language sql
stable
set search_path = public, pg_temp
as $$
  select coalesce(
    (select family from public.game_classes where id = p_hero_class),
    coalesce(p_hero_class, 'apprentice')
  );
$$;

revoke all on function public.internal_class_family(text) from public, anon, authenticated;

create or replace function public.internal_item_effective_sum(
  p_str integer,
  p_int integer,
  p_con integer,
  p_per integer,
  p_item_class text,
  p_hero_class text,
  p_enh integer
)
returns integer
language plpgsql
stable
set search_path = public, pg_temp
as $$
declare
  v_enh integer := least(5, greatest(0, coalesce(p_enh, 0)));
  v_pct_table numeric[] := ARRAY[0, 0.08, 0.16, 0.25, 0.35, 0.45];
  v_pct numeric;
  v_power integer := coalesce(p_str, 0) + coalesce(p_int, 0) + coalesce(p_con, 0) + coalesce(p_per, 0);
  v_max_stat integer;
  v_es integer; v_ei integer; v_ec integer; v_ep integer;
  v_aff numeric;
  v_family text := public.internal_class_family(p_hero_class);
begin
  if v_enh > 0 and v_power >= 1 then
    v_pct := v_pct_table[v_enh + 1];
    v_max_stat := greatest(p_str, p_int, p_con, p_per);
    v_es := case when p_str <= 0 then 0 else p_str + greatest(case when p_str = v_max_stat then v_enh else 0 end, round((p_str * v_pct)::numeric)::integer) end;
    v_ei := case when p_int <= 0 then 0 else p_int + greatest(case when p_int = v_max_stat then v_enh else 0 end, round((p_int * v_pct)::numeric)::integer) end;
    v_ec := case when p_con <= 0 then 0 else p_con + greatest(case when p_con = v_max_stat then v_enh else 0 end, round((p_con * v_pct)::numeric)::integer) end;
    v_ep := case when p_per <= 0 then 0 else p_per + greatest(case when p_per = v_max_stat then v_enh else 0 end, round((p_per * v_pct)::numeric)::integer) end;
  else
    v_es := p_str;
    v_ei := p_int;
    v_ec := p_con;
    v_ep := p_per;
  end if;
  v_aff := case when v_family <> 'apprentice' and p_item_class = v_family then 1.5::numeric else 1.0::numeric end;
  return (
    round((v_es * v_aff)::numeric)::integer
    + round((v_ei * v_aff)::numeric)::integer
    + round((v_ec * v_aff)::numeric)::integer
    + round((v_ep * v_aff)::numeric)::integer
  );
end;
$$;

revoke all on function public.internal_item_effective_sum(integer, integer, integer, integer, text, text, integer) from public, anon, authenticated;

create or replace function public.internal_total_attributes(
  p_hero_class text,
  p_equipped jsonb,
  p_allocated jsonb,
  p_buffs jsonb,
  p_metrics jsonb
)
returns jsonb
language plpgsql
stable
set search_path = public, pg_temp
as $$
declare
  v_slots text[] := ARRAY['weapon','shield','armor','head','headAccessory','eyewear','body','back'];
  v_slot text;
  v_item_id text;
  v_item record;
  v_enh integer;
  v_pct numeric;
  v_pct_table numeric[] := ARRAY[0, 0.08, 0.16, 0.25, 0.35, 0.45];
  v_power integer;
  v_max_stat integer;
  v_es integer; v_ei integer; v_ec integer; v_ep integer;
  v_aff numeric;
  v_gear_str integer := 0;
  v_gear_int integer := 0;
  v_gear_con integer := 0;
  v_gear_per integer := 0;
  v_alloc jsonb := coalesce(p_allocated, '{"str":0,"int":0,"con":0,"per":0}'::jsonb);
  v_buf jsonb := coalesce(p_buffs, '{"str":0,"int":0,"con":0,"per":0}'::jsonb);
  v_enh_map jsonb := coalesce(p_metrics->'itemEnhancements', '{}'::jsonb);
  v_deck jsonb;
  v_family text := public.internal_class_family(p_hero_class);
begin
  foreach v_slot in array v_slots
  loop
    v_item_id := coalesce(p_equipped ->> v_slot, '');
    if v_item_id = '' then
      continue;
    end if;
    select * into v_item from public.game_gear_catalog where id = v_item_id;
    if found then
      v_enh := least(5, greatest(0, coalesce((v_enh_map ->> v_item_id)::integer, 0)));
      v_power := v_item.str + v_item.int + v_item.con + v_item.per;
      if v_enh > 0 and v_power >= 1 then
        v_pct := v_pct_table[v_enh + 1];
        v_max_stat := greatest(v_item.str, v_item.int, v_item.con, v_item.per);
        v_es := case when v_item.str <= 0 then 0 else v_item.str + greatest(case when v_item.str = v_max_stat then v_enh else 0 end, round((v_item.str * v_pct)::numeric)::integer) end;
        v_ei := case when v_item.int <= 0 then 0 else v_item.int + greatest(case when v_item.int = v_max_stat then v_enh else 0 end, round((v_item.int * v_pct)::numeric)::integer) end;
        v_ec := case when v_item.con <= 0 then 0 else v_item.con + greatest(case when v_item.con = v_max_stat then v_enh else 0 end, round((v_item.con * v_pct)::numeric)::integer) end;
        v_ep := case when v_item.per <= 0 then 0 else v_item.per + greatest(case when v_item.per = v_max_stat then v_enh else 0 end, round((v_item.per * v_pct)::numeric)::integer) end;
      else
        v_es := v_item.str;
        v_ei := v_item.int;
        v_ec := v_item.con;
        v_ep := v_item.per;
      end if;
      v_aff := case when v_family <> 'apprentice' and v_item.hero_class = v_family then 1.5::numeric else 1.0::numeric end;
      v_gear_str := v_gear_str + round((v_es * v_aff)::numeric)::integer;
      v_gear_int := v_gear_int + round((v_ei * v_aff)::numeric)::integer;
      v_gear_con := v_gear_con + round((v_ec * v_aff)::numeric)::integer;
      v_gear_per := v_gear_per + round((v_ep * v_aff)::numeric)::integer;
    end if;
  end loop;

  v_deck := public.internal_deck_bonuses(p_metrics);

  return jsonb_build_object(
    'str', v_gear_str + coalesce((v_alloc->>'str')::integer, 0) + least(25, greatest(0, coalesce((v_buf->>'str')::integer, 0))) + coalesce((v_deck->>'str')::integer, 0),
    'int', v_gear_int + coalesce((v_alloc->>'int')::integer, 0) + least(25, greatest(0, coalesce((v_buf->>'int')::integer, 0))) + coalesce((v_deck->>'int')::integer, 0),
    'con', v_gear_con + coalesce((v_alloc->>'con')::integer, 0) + least(25, greatest(0, coalesce((v_buf->>'con')::integer, 0))) + coalesce((v_deck->>'con')::integer, 0),
    'per', v_gear_per + coalesce((v_alloc->>'per')::integer, 0) + least(25, greatest(0, coalesce((v_buf->>'per')::integer, 0))) + coalesce((v_deck->>'per')::integer, 0),
    'deck', v_deck
  );
end;
$$;

revoke all on function public.internal_total_attributes(text, jsonb, jsonb, jsonb, jsonb) from public, anon, authenticated;

create or replace function public.internal_expected_max_hp(p_level integer, p_total_con integer)
returns integer
language sql
immutable
set search_path = public, pg_temp
as $$
  select 50 + greatest(0, p_level - 1) * 5 + greatest(0, p_total_con) * 2;
$$;

revoke all on function public.internal_expected_max_hp(integer, integer) from public, anon, authenticated;

create or replace function public.internal_expected_max_mp(p_level integer, p_total_int integer)
returns integer
language sql
immutable
set search_path = public, pg_temp
as $$
  select 50 + greatest(1, p_level) + floor(greatest(0, p_total_int) * 0.5)::integer;
$$;

revoke all on function public.internal_expected_max_mp(integer, integer) from public, anon, authenticated;

create or replace function public.internal_skill_level_scale(p_level integer)
returns numeric
language sql
immutable
set search_path = public, pg_temp
as $$
  select 1.0 + (public.internal_level_scale(p_level) - 1.0) * 0.55;
$$;

revoke all on function public.internal_skill_level_scale(integer) from public, anon, authenticated;

create or replace function public.internal_int_skill_power_mult(p_total_int integer, p_hero_class text)
returns numeric
language sql
immutable
set search_path = public, pg_temp
as $$
  select (1.0 + (greatest(0, p_total_int)::numeric * 0.6) / (greatest(0, p_total_int)::numeric + 100.0))
       * (case when p_hero_class = 'wizard' then 1.12 else 1.0 end);
$$;

revoke all on function public.internal_int_skill_power_mult(integer, text) from public, anon, authenticated;

create or replace function public.internal_effective_skill_mp_cost(p_base_cost integer, p_total_int integer)
returns integer
language sql
immutable
set search_path = public, pg_temp
as $$
  select greatest(8, round((p_base_cost * (1.0 - least(0.15::numeric, (greatest(0, p_total_int)::numeric * 0.22) / (greatest(0, p_total_int)::numeric + 100.0))))::numeric)::integer);
$$;

revoke all on function public.internal_effective_skill_mp_cost(integer, integer) from public, anon, authenticated;

create or replace function public.internal_con_mitigation(p_total_con integer)
returns numeric
language sql
immutable
set search_path = public, pg_temp
as $$
  select greatest(0.25::numeric, 1.0 - (greatest(0, p_total_con)::numeric * 0.75) / (greatest(0, p_total_con)::numeric + 45.0));
$$;

revoke all on function public.internal_con_mitigation(integer) from public, anon, authenticated;

create or replace function public.internal_drop_chance(p_total_per integer, p_deck_drop_pct numeric)
returns numeric
language sql
immutable
set search_path = public, pg_temp
as $$
  select least(0.5::numeric, 0.14 + (greatest(0, p_total_per)::numeric * 0.36) / (greatest(0, p_total_per)::numeric + 90.0) + greatest(0.0, coalesce(p_deck_drop_pct, 0.0)) / 100.0);
$$;

revoke all on function public.internal_drop_chance(integer, numeric) from public, anon, authenticated;

create or replace function public.internal_crit_chance(
  p_hero_class text,
  p_str integer,
  p_per integer,
  p_shadow integer,
  p_deck_crit_pct numeric
)
returns numeric
language sql
immutable
set search_path = public, pg_temp
as $$
  select least(
    0.6::numeric,
    0.08
    + greatest(0, p_str)::numeric * 0.0035
    + greatest(0, p_per)::numeric * 0.004
    + (case when p_hero_class = 'rogue' then 0.05 else 0.0 end)
    + (case when coalesce(p_shadow, 0) > 0 then 0.2 else 0.0 end)
    + (coalesce(p_deck_crit_pct, 0.0) / 100.0)
  );
$$;

revoke all on function public.internal_crit_chance(text, integer, integer, integer, numeric) from public, anon, authenticated;

create or replace function public.internal_arcane_overcharge_pct(p_total_int integer)
returns integer
language sql
immutable
set search_path = public, pg_temp
as $$
  select least(50, round((35.0 + (greatest(0, p_total_int)::numeric * 15.0) / (greatest(0, p_total_int)::numeric + 60.0))::numeric)::integer);
$$;

revoke all on function public.internal_arcane_overcharge_pct(integer) from public, anon, authenticated;

create or replace function public.internal_rarity_label_pt(p_rarity text)
returns text
language sql
immutable
set search_path = public, pg_temp
as $$
  select case p_rarity
    when 'uncommon' then 'Incomum'
    when 'rare' then 'Raro'
    when 'epic' then 'Épico'
    when 'legendary' then 'Lendário'
    else 'Comum'
  end;
$$;

revoke all on function public.internal_rarity_label_pt(text) from public, anon, authenticated;

create or replace function public.internal_roll_gear(p_inventory jsonb, p_weights jsonb)
returns jsonb
language plpgsql
set search_path = public, pg_temp
as $$
declare
  v_inv jsonb := case when jsonb_typeof(p_inventory) = 'array' then p_inventory else '[]'::jsonb end;
  v_rarities text[] := ARRAY['common','uncommon','rare','epic','legendary'];
  v_def_weights numeric[] := ARRAY[48, 28, 15, 7, 2];
  v_avail text[] := ARRAY[]::text[];
  v_weights numeric[] := ARRAY[]::numeric[];
  v_total_w numeric := 0;
  v_w numeric;
  v_r text;
  v_cnt integer;
  v_i integer;
  v_roll numeric;
  v_chosen text;
  v_item record;
begin
  for v_i in 1..5
  loop
    v_r := v_rarities[v_i];
    v_w := coalesce((p_weights ->> v_r)::numeric, 0);
    if v_w > 0 then
      select count(*) into v_cnt from public.game_gear_catalog where rarity = v_r and not (v_inv ? id);
      if v_cnt > 0 then
        v_avail := array_append(v_avail, v_r);
        v_weights := array_append(v_weights, v_w);
        v_total_w := v_total_w + v_w;
      end if;
    end if;
  end loop;

  if array_length(v_avail, 1) is null then
    for v_i in 1..5
    loop
      v_r := v_rarities[v_i];
      select count(*) into v_cnt from public.game_gear_catalog where rarity = v_r and not (v_inv ? id);
      if v_cnt > 0 then
        v_avail := array_append(v_avail, v_r);
        v_weights := array_append(v_weights, v_def_weights[v_i]);
        v_total_w := v_total_w + v_def_weights[v_i];
      end if;
    end loop;
  end if;

  if array_length(v_avail, 1) is null or v_total_w <= 0 then
    return null;
  end if;

  v_roll := random() * v_total_w;
  v_chosen := v_avail[1];
  for v_i in 1..array_length(v_avail, 1)
  loop
    v_roll := v_roll - v_weights[v_i];
    if v_roll <= 0 then
      v_chosen := v_avail[v_i];
      exit;
    end if;
  end loop;

  select id, name, rarity into v_item
  from public.game_gear_catalog
  where rarity = v_chosen and not (v_inv ? id)
  order by random()
  limit 1;

  if not found then
    return null;
  end if;

  return jsonb_build_object(
    'id', v_item.id,
    'name', v_item.name,
    'rarity', v_item.rarity,
    'label', '[' || public.internal_rarity_label_pt(v_item.rarity) || '] ' || v_item.name
  );
end;
$$;

revoke all on function public.internal_roll_gear(jsonb, jsonb) from public, anon, authenticated;

create or replace function public.internal_roll_armoire(p_inventory jsonb)
returns jsonb
language plpgsql
set search_path = public, pg_temp
as $$
declare
  v_inv jsonb := case when jsonb_typeof(p_inventory) = 'array' then p_inventory else '[]'::jsonb end;
  v_has_unowned boolean;
  v_gear jsonb;
begin
  select exists (select 1 from public.game_gear_catalog where not (v_inv ? id)) into v_has_unowned;
  if v_has_unowned and random() < 0.75 then
    v_gear := public.internal_roll_gear(v_inv, '{"common":48,"uncommon":28,"rare":15,"epic":7,"legendary":2}'::jsonb);
    if v_gear is not null then
      return jsonb_build_object(
        'kind', 'equipment',
        'item', v_gear,
        'label', v_gear->>'label'
      );
    end if;
  end if;
  return jsonb_build_object(
    'kind', 'stable_pack',
    'eggs', 1,
    'potions', 1,
    'label', '1x Ovo + 1x Poção de Chocar'
  );
end;
$$;

revoke all on function public.internal_roll_armoire(jsonb) from public, anon, authenticated;

create or replace function public.internal_grant_xp_and_resources(
  p_level integer,
  p_xp integer,
  p_hp integer,
  p_max_hp integer,
  p_mp integer,
  p_max_mp integer,
  p_gold integer,
  p_buffs jsonb,
  p_total_int integer,
  p_xp_gain integer,
  p_gold_delta integer,
  p_full_restore boolean,
  p_victory_restore boolean,
  p_reset_buffs boolean,
  p_total_con integer default 0,
  p_hero_class text default 'apprentice'
)
returns jsonb
language plpgsql
set search_path = public, pg_temp
as $$
declare
  v_eff_int integer := case
    when p_reset_buffs then greatest(0, p_total_int - coalesce((p_buffs->>'int')::integer, 0))
    else greatest(0, p_total_int)
  end;
  v_eff_con integer := case
    when p_reset_buffs then greatest(0, p_total_con - coalesce((p_buffs->>'con')::integer, 0))
    else greatest(0, p_total_con)
  end;
  v_base_max_hp integer := greatest(public.internal_expected_max_hp(p_level, v_eff_con), coalesce(p_max_hp, 50));
  v_base_max_mp integer := public.internal_expected_max_mp(p_level, v_eff_int);
  v_level integer := greatest(1, p_level);
  v_xp integer := greatest(0, p_xp + coalesce(p_xp_gain, 0));
  v_xp_to_next integer := public.internal_xp_to_next(v_level);
  v_max_hp integer := v_base_max_hp;
  v_hp integer := case
    when p_full_restore then v_max_hp
    when p_victory_restore then least(v_max_hp, least(v_max_hp, p_hp) + round((v_max_hp * 0.25)::numeric)::integer)
    else least(v_max_hp, greatest(0, p_hp))
  end;
  v_max_mp integer := v_base_max_mp;
  v_boss_mp_restore integer := case when p_hero_class = 'wizard' then 20 else 15 end;
  v_level_mp_restore integer := case when p_hero_class = 'wizard' then 25 else 20 end;
  v_mp integer := case
    when p_full_restore then v_max_mp
    when p_victory_restore then least(v_max_mp, least(v_max_mp, p_mp) + v_boss_mp_restore)
    else least(v_max_mp, greatest(0, p_mp))
  end;
  v_leveled_up boolean := false;
  v_next_gold integer := greatest(0, p_gold + coalesce(p_gold_delta, 0));
  v_next_buffs jsonb := case when p_reset_buffs then '{"str":0,"int":0,"con":0,"per":0}'::jsonb else coalesce(p_buffs, '{"str":0,"int":0,"con":0,"per":0}'::jsonb) end;
begin
  while v_xp >= v_xp_to_next loop
    v_xp := v_xp - v_xp_to_next;
    v_level := v_level + 1;
    v_xp_to_next := public.internal_xp_to_next(v_level);
    v_max_hp := public.internal_expected_max_hp(v_level, v_eff_con);
    v_hp := least(v_max_hp, v_hp + round((v_max_hp * 0.4)::numeric)::integer);
    v_max_mp := public.internal_expected_max_mp(v_level, v_eff_int);
    v_mp := least(v_max_mp, v_mp + v_level_mp_restore);
    v_leveled_up := true;
  end loop;

  if p_full_restore then
    v_hp := v_max_hp;
    v_mp := v_max_mp;
  end if;

  return jsonb_build_object(
    'level', v_level,
    'xp', v_xp,
    'xp_to_next', v_xp_to_next,
    'hp', v_hp,
    'max_hp', v_max_hp,
    'mp', v_mp,
    'max_mp', v_max_mp,
    'gold', v_next_gold,
    'buffs', v_next_buffs,
    'leveledUp', v_leveled_up
  );
end;
$$;

revoke all on function public.internal_grant_xp_and_resources(integer, integer, integer, integer, integer, integer, integer, jsonb, integer, integer, integer, boolean, boolean, boolean, integer, text) from public, anon, authenticated;

create or replace function public.internal_cardio_km_eq(p_entry jsonb)
returns numeric
language plpgsql
immutable
set search_path = public, pg_temp
as $$
declare
  v_cardio boolean := coalesce((p_entry->>'cardio')::boolean, false);
  v_type text := coalesce(p_entry->>'cardioType', 'running');
  v_km numeric;
  v_mins numeric;
  v_pace numeric;
  v_speed numeric;
  v_mult numeric;
begin
  if not v_cardio then
    return 0;
  end if;

  if v_type = 'hiit' then
    v_mins := least(60, greatest(0, coalesce((p_entry->>'durationMinutes')::numeric, 0)));
    return round((v_mins * 0.12)::numeric, 2);
  end if;

  v_km := least(case when v_type = 'cycling' then 45 else 15 end, greatest(0, coalesce((p_entry->>'km')::numeric, 0)));
  v_mins := greatest(0, coalesce((p_entry->>'durationMinutes')::numeric, 0));

  if v_type = 'cycling' then
    if v_km > 0 and v_mins > 0 then
      v_speed := v_km / (v_mins / 60.0);
      if v_speed <= 12 then v_mult := 0.22;
      elsif v_speed <= 18 then v_mult := 0.22 + ((v_speed - 12.0) / 6.0) * (0.33 - 0.22);
      elsif v_speed <= 24 then v_mult := 0.33 + ((v_speed - 18.0) / 6.0) * (0.42 - 0.33);
      elsif v_speed <= 30 then v_mult := 0.42 + ((v_speed - 24.0) / 6.0) * (0.50 - 0.42);
      else v_mult := 0.5;
      end if;
      v_mult := round(v_mult::numeric, 3);
      return round((v_km * v_mult)::numeric, 2);
    end if;
    return round((v_km * (1.0 / 3.0))::numeric, 2);
  end if;

  if v_km > 0 and v_mins > 0 then
    v_pace := v_mins / v_km;
    if v_pace <= 4.0 then v_mult := 1.35;
    elsif v_pace <= 5.0 then v_mult := 1.35 + ((v_pace - 4.0) / 1.0) * (1.2 - 1.35);
    elsif v_pace <= 6.0 then v_mult := 1.2 + ((v_pace - 5.0) / 1.0) * (1.05 - 1.2);
    elsif v_pace <= 7.5 then v_mult := 1.05 + ((v_pace - 6.0) / 1.5) * (0.9 - 1.05);
    elsif v_pace <= 9.0 then v_mult := 0.9 + ((v_pace - 7.5) / 1.5) * (0.75 - 0.9);
    elsif v_pace <= 12.0 then v_mult := 0.75 + ((v_pace - 9.0) / 3.0) * (0.5 - 0.75);
    elsif v_pace <= 15.0 then v_mult := 0.5 + ((v_pace - 12.0) / 3.0) * (0.45 - 0.5);
    else v_mult := 0.45;
    end if;
    v_mult := round(v_mult::numeric, 3);
    return round((v_km * v_mult)::numeric, 2);
  end if;

  v_mult := case when v_type = 'walking' then 0.5 else 1.0 end;
  return round((v_km * v_mult)::numeric, 2);
end;
$$;

revoke all on function public.internal_cardio_km_eq(jsonb) from public, anon, authenticated;

create or replace function public.internal_compute_month_totals(
  p_month_key text,
  p_study jsonb,
  p_workout jsonb,
  p_nov_grant boolean
)
returns jsonb
language plpgsql
stable
set search_path = public, pg_temp
as $$
declare
  v_item jsonb;
  v_ts timestamptz;
  v_m text;
  v_study_min integer := 0;
  v_qs integer := 0;
  v_km numeric := 0;
  v_wk integer := 0;
begin
  if jsonb_typeof(p_study) = 'array' then
    for v_item in select jsonb_array_elements(p_study)
    loop
      v_ts := public.internal_safe_timestamptz(v_item->>'loggedAt');
      if v_ts is null then continue; end if;
      v_m := public.internal_br_month_key(v_ts);
      if v_m = p_month_key then
        v_study_min := v_study_min + greatest(0, coalesce((v_item->>'minutes')::integer, 0));
        if coalesce((v_item->>'didQuestions')::boolean, false) then
          v_qs := v_qs + greatest(0, coalesce((v_item->>'questionsDone')::integer, 0));
        end if;
      end if;
    end loop;
  end if;

  if jsonb_typeof(p_workout) = 'array' then
    for v_item in select jsonb_array_elements(p_workout)
    loop
      v_ts := public.internal_safe_timestamptz(v_item->>'loggedAt');
      if v_ts is null then continue; end if;
      v_m := public.internal_br_month_key(v_ts);
      if v_m = p_month_key then
        v_km := v_km + public.internal_cardio_km_eq(v_item);
        if coalesce((v_item->>'musculacao')::boolean, false) then
          v_wk := v_wk + 1;
        end if;
      end if;
    end loop;
  end if;

  if p_month_key = '2026-11' and p_nov_grant then
    v_wk := greatest(v_wk, 12);
  end if;

  return jsonb_build_object(
    'studyMinutes', v_study_min,
    'questionsDone', v_qs,
    'runKm', round(v_km::numeric, 2),
    'workoutsCount', v_wk
  );
end;
$$;

revoke all on function public.internal_compute_month_totals(text, jsonb, jsonb, boolean) from public, anon, authenticated;

create or replace function public.internal_sync_quests_json(
  p_quests jsonb,
  p_study jsonb,
  p_workout jsonb,
  p_nov_grant boolean,
  p_now timestamptz default now()
)
returns jsonb
language plpgsql
set search_path = public, pg_temp
as $$
declare
  v_day_key text := public.internal_br_day_key(p_now);
  v_week_key text := public.internal_br_week_key(p_now);
  v_month_key text := public.internal_br_month_key(p_now);
  v_daily_pool text[] := ARRAY['daily_study_hours','daily_questions','daily_run_km','daily_workout'];
  v_weekly_pool text[] := ARRAY['weekly_study_hours','weekly_questions','weekly_run_km','weekly_workout'];
  v_all_ids text[] := ARRAY[
    'daily_study_hours','daily_questions','daily_run_km','daily_workout',
    'weekly_study_hours','weekly_questions','weekly_run_km','weekly_workout',
    'monthly_study_hours','monthly_questions','monthly_run_km','monthly_workout'
  ];
  v_cur jsonb := p_quests;
  v_valid_daily text[] := ARRAY[]::text[];
  v_valid_weekly text[] := ARRAY[]::text[];
  v_recent text[] := ARRAY[]::text[];
  v_blocked text[] := ARRAY[]::text[];
  v_candidates text[] := ARRAY[]::text[];
  v_picked text;
  v_id text;
  v_daily_changed boolean;
  v_weekly_changed boolean;
  v_monthly_changed boolean;
  v_chests jsonb := '[]'::jsonb;
  v_chest jsonb;
  v_seen_months text[] := ARRAY[]::text[];
  v_prev_totals jsonb;
  v_done_cnt integer := 0;
  v_old_weekly_cnt integer := 0;
begin
  if v_cur is null or jsonb_typeof(v_cur) <> 'object' then
    select q into v_picked from unnest(v_daily_pool) q order by random() limit 1;
    return jsonb_build_object(
      'dailyKey', v_day_key,
      'dailyQuestIds', jsonb_build_array(v_picked),
      'dailyClaimedIds', '[]'::jsonb,
      'recentDailyQuestIds', jsonb_build_array(v_picked),
      'weeklyKey', v_week_key,
      'weeklyQuestIds', (select jsonb_agg(q) from (select q from unnest(v_weekly_pool) q order by random() limit 2) s),
      'weeklyClaimedIds', '[]'::jsonb,
      'monthlyKey', v_month_key,
      'monthlyClaimedIds', '[]'::jsonb,
      'monthlyBonusClaimed', false,
      'pendingMonthlyChest', null,
      'pendingMonthlyChests', '[]'::jsonb,
      'totalQuestsCompleted', 0
    );
  end if;

  if jsonb_typeof(v_cur->'dailyQuestIds') = 'array' then
    for v_id in select jsonb_array_elements_text(v_cur->'dailyQuestIds')
    loop
      if v_id = any(v_all_ids) then
        v_valid_daily := array_append(v_valid_daily, v_id);
      end if;
    end loop;
  end if;

  if jsonb_typeof(v_cur->'weeklyQuestIds') = 'array' then
    select jsonb_array_length(v_cur->'weeklyQuestIds') into v_old_weekly_cnt;
    for v_id in select jsonb_array_elements_text(v_cur->'weeklyQuestIds')
    loop
      if v_id = any(v_all_ids) then
        v_valid_weekly := array_append(v_valid_weekly, v_id);
      end if;
    end loop;
  end if;

  v_daily_changed := coalesce(v_cur->>'dailyKey', '') <> v_day_key or coalesce(array_length(v_valid_daily, 1), 0) = 0;
  v_weekly_changed := coalesce(v_cur->>'weeklyKey', '') <> v_week_key or coalesce(array_length(v_valid_weekly, 1), 0) < 2 or coalesce(array_length(v_valid_weekly, 1), 0) <> v_old_weekly_cnt;
  v_monthly_changed := coalesce(v_cur->>'monthlyKey', '') <> v_month_key;

  -- Normaliza fila de baus mensais
  if jsonb_typeof(v_cur->'pendingMonthlyChests') = 'array' then
    for v_chest in select jsonb_array_elements(v_cur->'pendingMonthlyChests')
    loop
      if coalesce(v_chest->>'monthKey', '') <> '' and not ((v_chest->>'monthKey') = any(v_seen_months)) then
        v_seen_months := array_append(v_seen_months, v_chest->>'monthKey');
        v_chests := v_chests || jsonb_build_array(jsonb_build_object(
          'monthKey', v_chest->>'monthKey',
          'tier', least(4, greatest(1, coalesce((v_chest->>'tier')::integer, 1)))
        ));
      end if;
    end loop;
  end if;
  if jsonb_typeof(v_cur->'pendingMonthlyChest') = 'object' and coalesce(v_cur->'pendingMonthlyChest'->>'monthKey', '') <> '' then
    if not ((v_cur->'pendingMonthlyChest'->>'monthKey') = any(v_seen_months)) then
      v_seen_months := array_append(v_seen_months, v_cur->'pendingMonthlyChest'->>'monthKey');
      v_chests := v_chests || jsonb_build_array(jsonb_build_object(
        'monthKey', v_cur->'pendingMonthlyChest'->>'monthKey',
        'tier', least(4, greatest(1, coalesce((v_cur->'pendingMonthlyChest'->>'tier')::integer, 1)))
      ));
    end if;
  end if;

  if v_daily_changed then
    if jsonb_typeof(v_cur->'recentDailyQuestIds') = 'array' then
      for v_id in select jsonb_array_elements_text(v_cur->'recentDailyQuestIds')
      loop
        if v_id = any(v_all_ids) then
          v_recent := array_append(v_recent, v_id);
        end if;
      end loop;
    else
      v_recent := v_valid_daily;
    end if;

    if coalesce(array_length(v_recent, 1), 0) > 2 then
      v_blocked := v_recent[(array_length(v_recent, 1) - 1):array_length(v_recent, 1)];
    else
      v_blocked := v_recent;
    end if;

    select array_agg(q) into v_candidates from unnest(v_daily_pool) q where not (q = any(v_blocked));
    if coalesce(array_length(v_candidates, 1), 0) = 0 then
      v_candidates := v_daily_pool;
    end if;
    select q into v_picked from unnest(v_candidates) q order by random() limit 1;
    v_valid_daily := ARRAY[v_picked];
    v_recent := array_append(v_recent, v_picked);
    if coalesce(array_length(v_recent, 1), 0) > 2 then
      v_recent := v_recent[(array_length(v_recent, 1) - 1):array_length(v_recent, 1)];
    end if;
  else
    v_recent := case
      when jsonb_typeof(v_cur->'recentDailyQuestIds') = 'array' then
        ARRAY(select jsonb_array_elements_text(v_cur->'recentDailyQuestIds'))
      else v_valid_daily
    end;
  end if;

  if v_weekly_changed then
    select array_agg(q) into v_valid_weekly from (select q from unnest(v_weekly_pool) q order by random() limit 2) s;
  end if;

  if v_monthly_changed and not coalesce((v_cur->>'monthlyBonusClaimed')::boolean, false) and coalesce(v_cur->>'monthlyKey', '') <> '' then
    if not ((v_cur->>'monthlyKey') = any(v_seen_months)) then
      v_prev_totals := public.internal_compute_month_totals(v_cur->>'monthlyKey', p_study, p_workout, p_nov_grant);
      v_done_cnt := 0;
      if coalesce((v_prev_totals->>'studyMinutes')::integer, 0) >= 4800 then v_done_cnt := v_done_cnt + 1; end if;
      if coalesce((v_prev_totals->>'questionsDone')::integer, 0) >= 1200 then v_done_cnt := v_done_cnt + 1; end if;
      if coalesce((v_prev_totals->>'runKm')::numeric, 0) >= 60 then v_done_cnt := v_done_cnt + 1; end if;
      if coalesce((v_prev_totals->>'workoutsCount')::integer, 0) >= 12 then v_done_cnt := v_done_cnt + 1; end if;
      if v_done_cnt >= 1 then
        v_chests := v_chests || jsonb_build_array(jsonb_build_object(
          'monthKey', v_cur->>'monthlyKey',
          'tier', least(4, v_done_cnt)
        ));
      end if;
    end if;
  end if;

  return jsonb_build_object(
    'dailyKey', v_day_key,
    'dailyQuestIds', to_jsonb(v_valid_daily),
    'dailyClaimedIds', case when v_daily_changed then '[]'::jsonb else coalesce(v_cur->'dailyClaimedIds', '[]'::jsonb) end,
    'recentDailyQuestIds', to_jsonb(v_recent),
    'weeklyKey', v_week_key,
    'weeklyQuestIds', to_jsonb(v_valid_weekly),
    'weeklyClaimedIds', case when v_weekly_changed then '[]'::jsonb else coalesce(v_cur->'weeklyClaimedIds', '[]'::jsonb) end,
    'monthlyKey', v_month_key,
    'monthlyClaimedIds', case when v_monthly_changed then '[]'::jsonb else coalesce(v_cur->'monthlyClaimedIds', '[]'::jsonb) end,
    'monthlyBonusClaimed', case when v_monthly_changed then false else coalesce((v_cur->>'monthlyBonusClaimed')::boolean, false) end,
    'pendingMonthlyChest', null,
    'pendingMonthlyChests', v_chests,
    'totalQuestsCompleted', coalesce((v_cur->>'totalQuestsCompleted')::integer, 0)
  );
end;
$$;

revoke all on function public.internal_sync_quests_json(jsonb, jsonb, jsonb, boolean, timestamptz) from public, anon, authenticated;

create or replace function public.internal_sync_universe_progress(
  p_universes jsonb,
  p_now_ms bigint
)
returns jsonb
language plpgsql
set search_path = public, pg_temp
as $$
declare
  v_max_progress bigint := 86400000; -- 24h (3 cartas)
  v_uni jsonb := coalesce(p_universes, '{"activeUniverseId":null,"lastTickAt":0,"progressByUniverse":{},"ownedCards":{},"equippedDeck":[],"totalCardsCollected":0}'::jsonb);
  v_active_id text := nullif(v_uni->>'activeUniverseId', '');
  v_raw_last bigint := greatest(0, coalesce((v_uni->>'lastTickAt')::bigint, 0));
  v_last_tick bigint := case when v_raw_last > 0 then least(p_now_ms, v_raw_last) else p_now_ms end;
  v_cat record;
  v_prog jsonb := coalesce(v_uni->'progressByUniverse', '{}'::jsonb);
  v_prev_ms bigint;
  v_elapsed bigint;
  v_next_ms bigint;
begin
  if v_active_id is null then
    return jsonb_set(v_uni, '{lastTickAt}', to_jsonb(case when v_raw_last = 0 or v_raw_last > p_now_ms then p_now_ms else v_raw_last end));
  end if;

  select * into v_cat from public.game_universe_catalog where id = v_active_id;
  if not found or v_cat.coming_soon then
    v_uni := jsonb_set(v_uni, '{activeUniverseId}', 'null'::jsonb);
    return jsonb_set(v_uni, '{lastTickAt}', to_jsonb(p_now_ms));
  end if;

  v_elapsed := greatest(0, p_now_ms - v_last_tick);
  v_prev_ms := least(v_max_progress, greatest(0, coalesce((v_prog->>v_active_id)::bigint, 0)));
  v_next_ms := least(v_max_progress, v_prev_ms + v_elapsed);

  v_prog := jsonb_set(v_prog, ARRAY[v_active_id], to_jsonb(v_next_ms), true);
  v_uni := jsonb_set(v_uni, '{lastTickAt}', to_jsonb(p_now_ms), true);
  v_uni := jsonb_set(v_uni, '{progressByUniverse}', v_prog, true);
  return v_uni;
end;
$$;

revoke all on function public.internal_sync_universe_progress(jsonb, bigint) from public, anon, authenticated;

create or replace function public.internal_catch_up_mult(
  p_party_id uuid,
  p_level integer,
  p_peak_level integer
)
returns numeric
language plpgsql
stable
set search_path = public, pg_temp
as $$
declare
  v_ref integer := 1;
  v_eff_lv integer := greatest(1, p_level, coalesce(p_peak_level, p_level));
  v_diff integer;
begin
  if p_party_id is not null then
    select greatest(1, round(avg(top3.level)::numeric)::integer)
    into v_ref
    from (
      select level from public.profiles
      where party_id = p_party_id and level >= 1
      order by level desc
      limit 3
    ) top3;
  end if;

  v_diff := greatest(0, coalesce(v_ref, 1) - v_eff_lv);
  if v_diff < 2 then
    return 1.0;
  end if;
  return least(2.0::numeric, round(((1.0 + v_diff * 0.12) * 100.0)::numeric) / 100.0);
end;
$$;

revoke all on function public.internal_catch_up_mult(uuid, integer, integer) from public, anon, authenticated;

create or replace function public.internal_boss_contrib_reward(
  p_dmg integer,
  p_max_hp integer,
  p_base_xp integer,
  p_base_gold integer,
  p_assist integer
)
returns jsonb
language plpgsql
immutable
set search_path = public, pg_temp
as $$
declare
  v_safe_hp integer := greatest(1, p_max_hp);
  v_safe_dmg integer := greatest(0, p_dmg);
  v_capped_assist integer := least(greatest(0, p_assist), round((v_safe_hp * 0.5)::numeric)::integer);
  v_total integer := v_safe_dmg + v_capped_assist;
  v_pct numeric := least(100::numeric, round(((v_total::numeric / v_safe_hp::numeric) * 1000.0)::numeric) / 10.0);
begin
  if v_total <= 0 then
    return jsonb_build_object(
      'tierId', 'absent', 'badge', '😴 Ausente', 'damagePct', 0,
      'xp', greatest(1, round((p_base_xp * 0.5)::numeric)::integer),
      'gold', 0, 'drops', 0, 'equipMode', 'none'
    );
  elsif v_pct < 10 then
    return jsonb_build_object(
      'tierId', 'support', 'badge', '🥉 Apoio', 'damagePct', v_pct,
      'xp', greatest(1, p_base_xp),
      'gold', greatest(1, round((p_base_gold * 0.75)::numeric)::integer),
      'drops', 1, 'equipMode', 'support'
    );
  elsif v_pct < 25 then
    return jsonb_build_object(
      'tierId', 'frontline', 'badge', '🥈 Linha de Frente', 'damagePct', v_pct,
      'xp', greatest(1, round((p_base_xp * 1.15)::numeric)::integer),
      'gold', greatest(1, round((p_base_gold * 1.1)::numeric)::integer),
      'drops', 2, 'equipMode', 'frontline'
    );
  elsif v_pct < 40 then
    return jsonb_build_object(
      'tierId', 'vanguard', 'badge', '🥇 Vanguarda', 'damagePct', v_pct,
      'xp', greatest(1, round((p_base_xp * 1.3)::numeric)::integer),
      'gold', greatest(1, round((p_base_gold * 1.4)::numeric)::integer),
      'drops', 3, 'equipMode', 'vanguard'
    );
  else
    return jsonb_build_object(
      'tierId', 'mvp', 'badge', '👑 MVP', 'damagePct', v_pct,
      'xp', greatest(1, round((p_base_xp * 1.5)::numeric)::integer),
      'gold', greatest(1, round((p_base_gold * 1.75)::numeric)::integer),
      'drops', 3, 'equipMode', 'mvp'
    );
  end if;
end;
$$;

revoke all on function public.internal_boss_contrib_reward(integer, integer, integer, integer, integer) from public, anon, authenticated;

create or replace function public.internal_roll_boss_gear(
  p_inventory jsonb,
  p_boss_stage integer,
  p_equip_mode text
)
returns jsonb
language plpgsql
set search_path = public, pg_temp
as $$
declare
  v_base_chance numeric;
  v_mult numeric;
  v_final numeric;
  v_weights jsonb;
begin
  if p_equip_mode = 'none' then
    return null;
  end if;
  v_base_chance := case when p_boss_stage >= 61 then 1.0 when p_boss_stage >= 26 then 0.75 else 0.55 end;
  v_mult := case p_equip_mode when 'support' then 0.6 when 'vanguard' then 1.3 when 'mvp' then 2.0 else 1.0 end;
  v_final := case when p_equip_mode = 'mvp' then 1.0 else least(1.0, v_base_chance * v_mult) end;
  if random() > v_final then
    return null;
  end if;

  if p_equip_mode = 'mvp' then
    v_weights := case when p_boss_stage >= 26 then '{"rare":10,"epic":55,"legendary":35}'::jsonb else '{"rare":20,"epic":55,"legendary":25}'::jsonb end;
  elsif p_equip_mode = 'vanguard' then
    v_weights := case when p_boss_stage >= 26 then '{"rare":30,"epic":48,"legendary":22}'::jsonb else '{"rare":45,"epic":40,"legendary":15}'::jsonb end;
  else
    v_weights := case
      when p_boss_stage >= 61 then '{"rare":30,"epic":48,"legendary":22}'::jsonb
      when p_boss_stage >= 26 then '{"rare":45,"epic":40,"legendary":15}'::jsonb
      else '{"rare":60,"epic":32,"legendary":8}'::jsonb
    end;
  end if;

  return public.internal_roll_gear(p_inventory, v_weights);
end;
$$;

revoke all on function public.internal_roll_boss_gear(jsonb, integer, text) from public, anon, authenticated;

create or replace function public.internal_apply_boss_damage(
  p_party_id uuid,
  p_user_id uuid,
  p_username text,
  p_damage integer,
  p_assist integer,
  p_source_label text
)
returns jsonb
language plpgsql
set search_path = public, pg_temp
as $$
declare
  v_party public.parties%rowtype;
  v_rem_dmg integer := greatest(0, coalesce(p_damage, 0));
  v_assist integer := greatest(0, coalesce(p_assist, 0));
  v_defeat_id uuid;
  v_defeated_ids uuid[] := ARRAY[]::uuid[];
  v_last_boss_name text := '';
  v_next_stage integer;
  v_next_boss record;
  v_new_inst uuid;
  v_iter integer := 0;
begin
  select * into v_party from public.parties where id = p_party_id for update;
  if not found then
    return jsonb_build_object('defeated', false, 'defeatIds', '[]'::jsonb, 'party', null);
  end if;

  if v_rem_dmg <= 0 and v_assist <= 0 then
    return jsonb_build_object('defeated', false, 'defeatIds', '[]'::jsonb, 'party', to_jsonb(v_party));
  end if;

  if v_rem_dmg <= 0 and v_assist > 0 then
    insert into public.boss_contributions (boss_instance_id, party_id, user_id, damage, assist, updated_at)
    values (v_party.boss_instance_id, p_party_id, p_user_id, 0, v_assist, now())
    on conflict (boss_instance_id, user_id) do update
      set assist = public.boss_contributions.assist + excluded.assist,
          updated_at = now();
    return jsonb_build_object('defeated', false, 'defeatIds', '[]'::jsonb, 'party', to_jsonb(v_party));
  end if;

  loop
    v_iter := v_iter + 1;
    exit when v_iter > 5 or v_rem_dmg <= 0;

    insert into public.boss_contributions (boss_instance_id, party_id, user_id, damage, assist, updated_at)
    values (
      v_party.boss_instance_id,
      p_party_id,
      p_user_id,
      least(v_rem_dmg, greatest(1, v_party.boss_hp)),
      case when v_iter = 1 then v_assist else 0 end,
      now()
    )
    on conflict (boss_instance_id, user_id) do update
      set damage = public.boss_contributions.damage + excluded.damage,
          assist = public.boss_contributions.assist + excluded.assist,
          updated_at = now();

    if v_party.boss_hp - v_rem_dmg > 0 then
      update public.parties
      set boss_hp = v_party.boss_hp - v_rem_dmg
      where id = p_party_id
      returning * into v_party;

      insert into public.party_messages (party_id, user_id, username, kind, content)
      values (
        p_party_id,
        p_user_id,
        'Sistema',
        'system',
        '⚔️ ' || p_username || ' causou ' || v_rem_dmg || ' de dano em ' || v_party.boss_name || ' (' || p_source_label || ').'
      );
      v_rem_dmg := 0;
      exit;
    else
      -- Boss derrotado atomicamente!
      v_rem_dmg := v_rem_dmg - greatest(0, v_party.boss_hp);
      v_last_boss_name := v_party.boss_name;

      insert into public.party_boss_defeats (
        party_id, boss_instance_id, boss_stage, boss_id, boss_name,
        boss_max_hp, reward_xp, reward_gold, defeated_by, defeated_by_name
      )
      values (
        p_party_id, v_party.boss_instance_id, v_party.boss_stage, v_party.boss_id, v_party.boss_name,
        v_party.boss_max_hp, v_party.reward_xp, v_party.reward_gold, p_user_id, p_username
      )
      returning id into v_defeat_id;

      v_defeated_ids := array_append(v_defeated_ids, v_defeat_id);
      v_next_stage := v_party.boss_stage + 1;
      select * into v_next_boss from public.internal_progressive_boss(v_next_stage);
      v_new_inst := gen_random_uuid();

      update public.parties
      set
        boss_stage = v_next_stage,
        boss_instance_id = v_new_inst,
        last_transition_reason = 'defeat',
        boss_id = v_next_boss.boss_id,
        boss_name = v_next_boss.boss_name,
        boss_sprite = v_next_boss.boss_sprite,
        boss_hp = v_next_boss.max_hp,
        boss_max_hp = v_next_boss.max_hp,
        boss_attack = v_next_boss.attack,
        reward_gold = v_next_boss.reward_gold,
        reward_xp = v_next_boss.reward_xp,
        boss_vulnerable = false,
        boss_weakened = false,
        status_effects = '[]'::jsonb
      where id = p_party_id
      returning * into v_party;

      -- Só continua golpe redirecionado se houve overkill real significativo?
      -- Pela regra de jogo, golpe que derrotou encerra neste Boss e o proximo nasce com HP cheio!
      exit;
    end if;
  end loop;

  return jsonb_build_object(
    'defeated', coalesce(array_length(v_defeated_ids, 1), 0) > 0,
    'defeatIds', to_jsonb(v_defeated_ids),
    'defeatedBossName', v_last_boss_name,
    'nextBossName', v_party.boss_name,
    'party', to_jsonb(v_party)
  );
end;
$$;

revoke all on function public.internal_apply_boss_damage(uuid, uuid, text, integer, integer, text) from public, anon, authenticated;

create or replace function public.internal_claim_boss_defeats_for_user(
  p_user_id uuid,
  p_only_defeat_ids uuid[] default null,
  p_post_killer_log boolean default false
)
returns jsonb
language plpgsql
set search_path = public, pg_temp
as $$
declare
  v_profile public.profiles%rowtype;
  v_party public.parties%rowtype;
  v_defeat record;
  v_metrics jsonb;
  v_claimed jsonb;
  v_contrib record;
  v_dmg integer;
  v_assist integer;
  v_hist jsonb;
  v_reward jsonb;
  v_attrs jsonb;
  v_inv jsonb;
  v_stable jsonb;
  v_eggs integer;
  v_potions integer;
  v_gear jsonb;
  v_res jsonb;
  v_cur_level integer;
  v_cur_xp integer;
  v_cur_hp integer;
  v_cur_max_hp integer;
  v_cur_mp integer;
  v_cur_max_mp integer;
  v_cur_gold integer;
  v_cur_buffs jsonb;
  v_cur_bosses_defeated integer;
  v_cur_total_gold integer;
  v_total_xp integer := 0;
  v_total_gold integer := 0;
  v_total_eggs integer := 0;
  v_total_potions integer := 0;
  v_counted integer := 0;
  v_gear_labels text[] := ARRAY[]::text[];
  v_last_boss_name text := '';
  v_first_boss_name text := '';
  v_claimed_cnt integer := 0;
  v_peak_lv integer;
  v_leveled_up boolean := false;
begin
  select * into v_profile from public.profiles where id = p_user_id for update;
  if not found or v_profile.party_id is null then
    return jsonb_build_object('claimedCount', 0);
  end if;

  select * into v_party from public.parties where id = v_profile.party_id;

  v_metrics := coalesce(v_profile.metrics, '{}'::jsonb);
  v_claimed := case when jsonb_typeof(v_metrics->'claimedBossDefeatIds') = 'array' then v_metrics->'claimedBossDefeatIds' else '[]'::jsonb end;
  v_inv := case when jsonb_typeof(v_profile.inventory) = 'array' then v_profile.inventory else '[]'::jsonb end;
  v_stable := coalesce(v_profile.stable, '{"eggs":0,"potions":0,"pets":{}}'::jsonb);
  v_eggs := greatest(0, coalesce((v_stable->>'eggs')::integer, 0));
  v_potions := greatest(0, coalesce((v_stable->>'potions')::integer, 0));

  v_cur_level := v_profile.level;
  v_cur_xp := v_profile.xp;
  v_cur_hp := v_profile.hp;
  v_cur_max_hp := v_profile.max_hp;
  v_cur_mp := v_profile.mp;
  v_cur_max_mp := v_profile.max_mp;
  v_cur_gold := v_profile.gold;
  v_cur_buffs := coalesce(v_profile.buffs, '{"str":0,"int":0,"con":0,"per":0}'::jsonb);
  v_cur_bosses_defeated := coalesce((v_metrics->>'bossesDefeated')::integer, 0);
  v_cur_total_gold := coalesce((v_metrics->>'totalGoldEarned')::integer, 0);
  v_peak_lv := greatest(v_cur_level, coalesce((v_metrics->>'peakLevel')::integer, v_cur_level));

  for v_defeat in
    select * from public.party_boss_defeats
    where party_id = v_profile.party_id
      and defeated_at >= v_profile.created_at
      and not (v_claimed ? id::text)
      and (p_only_defeat_ids is null or id = any(p_only_defeat_ids))
    order by defeated_at asc
    limit 20
  loop
    select damage, assist into v_contrib
    from public.boss_contributions
    where boss_instance_id = v_defeat.boss_instance_id and user_id = p_user_id;

    v_dmg := coalesce(v_contrib.damage, 0);
    v_assist := coalesce(v_contrib.assist, 0);

    -- Fallback legado caso um Boss em andamento pre-migracao tenha dano no metrics JSONB
    if v_dmg = 0 and v_assist = 0 then
      v_hist := v_metrics->'bossStageHistory'->(v_defeat.boss_stage::text);
      if v_hist is not null then
        v_dmg := coalesce((v_hist->>'damage')::integer, 0);
        v_assist := coalesce((v_hist->>'assist')::integer, 0);
      elsif coalesce((v_metrics->>'currentBossStage')::integer, 0) = v_defeat.boss_stage
         and coalesce(v_metrics->>'currentBossInstanceId', v_defeat.boss_instance_id::text) = v_defeat.boss_instance_id::text then
        v_dmg := coalesce((v_metrics->>'currentBossDamage')::integer, 0);
        v_assist := coalesce((v_metrics->>'currentBossAssist')::integer, 0);
      end if;
    end if;

    v_reward := public.internal_boss_contrib_reward(v_dmg, v_defeat.boss_max_hp, v_defeat.reward_xp, v_defeat.reward_gold, v_assist);
    v_attrs := public.internal_total_attributes(v_profile.hero_class, v_profile.equipped, v_profile.allocated_stats, v_cur_buffs, v_metrics);

    v_res := public.internal_grant_xp_and_resources(
      v_cur_level, v_cur_xp, v_cur_hp, v_cur_max_hp, v_cur_mp, v_cur_max_mp, v_cur_gold,
      v_cur_buffs, coalesce((v_attrs->>'int')::integer, 0),
      (v_reward->>'xp')::integer, (v_reward->>'gold')::integer,
      false, true, true,
      coalesce((v_attrs->>'con')::integer, 0),
      v_profile.hero_class
    );

    v_cur_level := (v_res->>'level')::integer;
    v_cur_xp := (v_res->>'xp')::integer;
    v_cur_hp := (v_res->>'hp')::integer;
    v_cur_max_hp := (v_res->>'max_hp')::integer;
    v_cur_mp := (v_res->>'mp')::integer;
    v_cur_max_mp := (v_res->>'max_mp')::integer;
    v_cur_gold := (v_res->>'gold')::integer;
    v_cur_buffs := v_res->'buffs';
    v_leveled_up := v_leveled_up or coalesce((v_res->>'leveledUp')::boolean, false);
    v_peak_lv := greatest(v_peak_lv, v_cur_level);

    v_total_xp := v_total_xp + (v_reward->>'xp')::integer;
    if (v_reward->>'tierId') <> 'absent' then
      v_total_gold := v_total_gold + (v_reward->>'gold')::integer;
      v_total_eggs := v_total_eggs + (v_reward->>'drops')::integer;
      v_total_potions := v_total_potions + (v_reward->>'drops')::integer;
      v_eggs := v_eggs + (v_reward->>'drops')::integer;
      v_potions := v_potions + (v_reward->>'drops')::integer;
      v_counted := v_counted + 1;

      v_gear := public.internal_roll_boss_gear(v_inv, v_defeat.boss_stage, v_reward->>'equipMode');
      if v_gear is not null and not (v_inv ? (v_gear->>'id')) then
        v_inv := v_inv || jsonb_build_array(v_gear->>'id');
        v_gear_labels := array_append(v_gear_labels, v_gear->>'label');
      end if;
    end if;

    v_claimed := v_claimed || jsonb_build_array(v_defeat.id::text);
    if v_first_boss_name = '' then v_first_boss_name := v_defeat.boss_name; end if;
    v_last_boss_name := v_defeat.boss_name;
    v_claimed_cnt := v_claimed_cnt + 1;

    if p_post_killer_log then
      insert into public.party_messages (party_id, user_id, username, kind, content)
      values (
        v_profile.party_id,
        p_user_id,
        'Sistema',
        'system',
        '🏆 ' || v_profile.username || ' deu o golpe final em ' || v_defeat.boss_name ||
        ' (' || (v_reward->>'badge') || ' · ' || (v_reward->>'damagePct') || '%)! +' ||
        (v_reward->>'gold') || ' GP, +' || (v_reward->>'xp') || ' XP, +' || (v_reward->>'drops') || ' Ovo/Poção' ||
        case when v_gear is not null then ' · 🎁 ' || (v_gear->>'label') else '' end ||
        ', +25% STA / +15% MP! Próximo: #' || v_party.boss_stage || ' ' || v_party.boss_name || '.'
      );
      if coalesce((v_res->>'leveledUp')::boolean, false) then
        insert into public.party_messages (party_id, user_id, username, kind, content)
        values (v_profile.party_id, p_user_id, 'Sistema', 'system', '🎉 ' || v_profile.username || ' alcançou o Nível ' || v_cur_level || '!');
      end if;
    end if;
  end loop;

  -- Se o Boss atual da party mudou (ex: troca manual no catalogo) e nao ha mais kills pendentes, sincroniza buffs/stage
  if v_claimed_cnt = 0 and p_only_defeat_ids is null then
    if coalesce(v_metrics->>'currentBossInstanceId', '') <> v_party.boss_instance_id::text then
      v_cur_buffs := '{"str":0,"int":0,"con":0,"per":0}'::jsonb;
      v_metrics := jsonb_set(v_metrics, '{postureState}', '{"guardCharges":0,"critGuarantee":false,"shadowCharges":0}'::jsonb, true);
      v_metrics := jsonb_set(v_metrics, '{currentBossStage}', to_jsonb(v_party.boss_stage), true);
      v_metrics := jsonb_set(v_metrics, '{currentBossInstanceId}', to_jsonb(v_party.boss_instance_id::text), true);
      v_metrics := jsonb_set(v_metrics, '{currentBossDamage}', '0'::jsonb, true);
      v_metrics := jsonb_set(v_metrics, '{currentBossAssist}', '0'::jsonb, true);
      v_attrs := public.internal_total_attributes(v_profile.hero_class, v_profile.equipped, v_profile.allocated_stats, v_cur_buffs, v_metrics);
      v_cur_max_mp := public.internal_expected_max_mp(v_cur_level, coalesce((v_attrs->>'int')::integer, 0));
      v_cur_mp := least(v_cur_mp, v_cur_max_mp);

      update public.profiles
      set buffs = v_cur_buffs, max_mp = v_cur_max_mp, mp = v_cur_mp, metrics = v_metrics
      where id = p_user_id
      returning * into v_profile;

      return jsonb_build_object('claimedCount', 0, 'syncedNewBoss', true, 'profile', to_jsonb(v_profile), 'party', to_jsonb(v_party));
    end if;
    return jsonb_build_object('claimedCount', 0, 'syncedNewBoss', false, 'profile', to_jsonb(v_profile), 'party', to_jsonb(v_party));
  end if;

  if jsonb_array_length(v_claimed) > 120 then
    select coalesce(jsonb_agg(val), '[]'::jsonb) into v_claimed
    from (select val from jsonb_array_elements_text(v_claimed) with ordinality as t(val, ord) order by ord desc limit 120) sub;
  end if;

  v_stable := jsonb_set(jsonb_set(v_stable, '{eggs}', to_jsonb(v_eggs), true), '{potions}', to_jsonb(v_potions), true);
  v_metrics := jsonb_set(v_metrics, '{claimedBossDefeatIds}', v_claimed, true);
  v_metrics := jsonb_set(v_metrics, '{bossesDefeated}', to_jsonb(v_cur_bosses_defeated + v_counted), true);
  v_metrics := jsonb_set(v_metrics, '{totalGoldEarned}', to_jsonb(v_cur_total_gold + v_total_gold), true);
  v_metrics := jsonb_set(v_metrics, '{peakLevel}', to_jsonb(v_peak_lv), true);
  v_metrics := jsonb_set(v_metrics, '{lastClaimedBossStage}', to_jsonb(greatest(coalesce((v_metrics->>'lastClaimedBossStage')::integer, 0), v_party.boss_stage - 1)), true);
  v_metrics := jsonb_set(v_metrics, '{currentBossStage}', to_jsonb(v_party.boss_stage), true);
  v_metrics := jsonb_set(v_metrics, '{currentBossInstanceId}', to_jsonb(v_party.boss_instance_id::text), true);
  v_metrics := jsonb_set(v_metrics, '{currentBossDamage}', '0'::jsonb, true);
  v_metrics := jsonb_set(v_metrics, '{currentBossAssist}', '0'::jsonb, true);
  v_metrics := jsonb_set(v_metrics, '{postureState}', '{"guardCharges":0,"critGuarantee":false,"shadowCharges":0}'::jsonb, true);

  update public.profiles
  set
    level = v_cur_level,
    xp = v_cur_xp,
    xp_to_next = public.internal_xp_to_next(v_cur_level),
    hp = v_cur_hp,
    max_hp = v_cur_max_hp,
    mp = v_cur_mp,
    max_mp = v_cur_max_mp,
    gold = v_cur_gold,
    buffs = v_cur_buffs,
    inventory = v_inv,
    stable = v_stable,
    metrics = v_metrics
  where id = p_user_id
  returning * into v_profile;

  return jsonb_build_object(
    'claimedCount', v_claimed_cnt,
    'totalXp', v_total_xp,
    'totalGold', v_total_gold,
    'totalEggs', v_total_eggs,
    'totalPotions', v_total_potions,
    'gearLabels', to_jsonb(v_gear_labels),
    'bossName', case when v_claimed_cnt > 1 then v_claimed_cnt || ' Bosses' else v_last_boss_name end,
    'nextBossName', v_party.boss_name,
    'leveledUp', v_leveled_up,
    'nextLevel', v_cur_level,
    'profile', to_jsonb(v_profile),
    'party', to_jsonb(v_party)
  );
end;
$$;

revoke all on function public.internal_claim_boss_defeats_for_user(uuid, uuid[], boolean) from public, anon, authenticated;

-- ============================================================================
-- TRIGGERS DE PROTEÇÃO (PROFILES, PARTY_MESSAGES) & CADASTRO COM CONVITE
-- ============================================================================

create or replace function public.protect_profile_progression()
returns trigger
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_key text;
  v_val text;
  v_allowed_slots text[] := ARRAY['weapon','shield','armor','head','headAccessory','eyewear','body','back'];
begin
  if coalesce(auth.role(), '') <> 'authenticated' then
    return new;
  end if;
  if coalesce(current_setting('habitquest.trusted_rpc', true), '') = 'on' then
    return new;
  end if;

  if new.id is distinct from old.id
     or new.username is distinct from old.username
     or new.party_id is distinct from old.party_id
     or new.hero_class is distinct from old.hero_class
     or new.level is distinct from old.level
     or new.hp is distinct from old.hp
     or new.max_hp is distinct from old.max_hp
     or new.mp is distinct from old.mp
     or new.max_mp is distinct from old.max_mp
     or new.xp is distinct from old.xp
     or new.xp_to_next is distinct from old.xp_to_next
     or new.gold is distinct from old.gold
     or new.rebirths is distinct from old.rebirths
     or new.allocated_stats is distinct from old.allocated_stats
     or new.buffs is distinct from old.buffs
     or new.equipped is distinct from old.equipped
     or new.inventory is distinct from old.inventory
     or new.stable is distinct from old.stable
     or new.metrics is distinct from old.metrics
     or new.study_entries is distinct from old.study_entries
     or new.workout_entries is distinct from old.workout_entries then
    raise exception 'FORBIDDEN_DIRECT_PROFILE_WRITE: Alterações de progressão exigem RPC autenticada no servidor.';
  end if;

  if new.appearance is not null and jsonb_typeof(new.appearance) <> 'object' then
    raise exception 'INVALID_APPEARANCE: Formato de aparência inválido.';
  end if;

  if new.costume is distinct from old.costume then
    if new.costume is null or jsonb_typeof(new.costume) <> 'object' then
      raise exception 'INVALID_COSTUME: Fantasia inválida.';
    end if;
    for v_key, v_val in select key, value from jsonb_each_text(new.costume)
    loop
      if not (v_key = any(v_allowed_slots)) then
        raise exception 'INVALID_COSTUME_SLOT: Slot inválido (%).', v_key;
      end if;
      if v_val is not null and btrim(v_val) <> '' and not (old.inventory ? v_val) then
        raise exception 'COSTUME_ITEM_NOT_OWNED: Você não possui o item (%).', v_val;
      end if;
    end loop;
  end if;

  return new;
end;
$$;

drop trigger if exists trg_protect_profile_progression on public.profiles;
create trigger trg_protect_profile_progression
  before update on public.profiles
  for each row execute function public.protect_profile_progression();

create or replace function public.protect_party_message_insert()
returns trigger
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_real_username text;
  v_real_party_id uuid;
begin
  if coalesce(auth.role(), '') <> 'authenticated' then
    return new;
  end if;
  if coalesce(current_setting('habitquest.trusted_rpc', true), '') = 'on' then
    return new;
  end if;

  if new.kind is distinct from 'chat' then
    raise exception 'FORBIDDEN_SYSTEM_MESSAGE: Mensagens de sistema só podem ser emitidas pelo servidor.';
  end if;
  if new.user_id is distinct from auth.uid() then
    raise exception 'FORBIDDEN_MESSAGE_USER: user_id inválido.';
  end if;

  select username, party_id into v_real_username, v_real_party_id
  from public.profiles
  where id = auth.uid();

  if v_real_party_id is null or new.party_id is distinct from v_real_party_id then
    raise exception 'FORBIDDEN_MESSAGE_PARTY: Usuário não pertence a esta guilda.';
  end if;

  new.username := v_real_username;
  new.content := btrim(coalesce(new.content, ''));
  if new.content = '' or char_length(new.content) > 500 then
    raise exception 'INVALID_CHAT_MESSAGE: Mensagem deve ter entre 1 e 500 caracteres.';
  end if;
  return new;
end;
$$;

drop trigger if exists trg_protect_party_message_insert on public.party_messages;
create trigger trg_protect_party_message_insert
  before insert on public.party_messages
  for each row execute function public.protect_party_message_insert();

create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_party_id uuid;
  v_party_name text;
  v_party_stage integer;
  v_party_inst uuid;
  v_invite_code text;
  v_username text;
begin
  perform set_config('habitquest.trusted_rpc', 'on', true);

  v_invite_code := upper(btrim(coalesce(new.raw_user_meta_data ->> 'invite_code', '')));
  if v_invite_code = '' then
    raise exception 'INVALID_INVITE_CODE: Código de convite da guilda KTZ é obrigatório.';
  end if;

  select id, name, boss_stage, boss_instance_id
  into v_party_id, v_party_name, v_party_stage, v_party_inst
  from public.parties
  where upper(btrim(invite_code)) = v_invite_code
  limit 1;

  if v_party_id is null then
    raise exception 'INVALID_INVITE_CODE: Código de convite inválido para ingressar no clã.';
  end if;

  v_username := left(btrim(coalesce(
    nullif(new.raw_user_meta_data ->> 'username', ''),
    split_part(new.email, '@', 1),
    'Aprendiz'
  )), 24);

  if v_username = '' or lower(v_username) in ('sistema', 'system', 'admin') then
    raise exception 'INVALID_USERNAME: Apelido inválido ou reservado.';
  end if;

  if exists (select 1 from public.profiles where lower(btrim(username)) = lower(v_username)) then
    raise exception 'USERNAME_TAKEN: Este apelido já está em uso na KTZ.';
  end if;

  insert into public.profiles (id, username, hero_class, party_id, metrics)
  values (
    new.id,
    v_username,
    'apprentice',
    v_party_id,
    jsonb_build_object(
      'tasksCompleted', 0,
      'bossesDefeated', 0,
      'criticalHits', 0,
      'totalGoldEarned', 0,
      'armoireOpened', 0,
      'currentBossStage', v_party_stage,
      'currentBossInstanceId', v_party_inst::text,
      'currentBossDamage', 0,
      'currentBossAssist', 0,
      'totalBossDamage', 0,
      'lastClaimedBossStage', 0,
      'claimedBossDefeatIds', '[]'::jsonb,
      'peakLevel', 1,
      'purchasedShopIds', '[]'::jsonb,
      'fragments', 0,
      'itemEnhancements', '{}'::jsonb
    )
  )
  on conflict (id) do update
    set party_id = coalesce(public.profiles.party_id, excluded.party_id);

  insert into public.party_messages (party_id, user_id, username, kind, content)
  values (
    v_party_id,
    new.id,
    'Sistema',
    'system',
    '🎉 ' || v_username || ' entrou no clã ' || v_party_name || ' como Aprendiz!'
  );

  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute procedure public.handle_new_user();

-- ============================================================================
-- RPCS SERVER-AUTHORITATIVE DO JOGO (TODAS VERIFICAM auth.uid() E LOCK FOR UPDATE)
-- ============================================================================

create or replace function public.ensure_ktz_membership()
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_uid uuid := auth.uid();
  v_profile public.profiles%rowtype;
  v_party public.parties%rowtype;
begin
  if v_uid is null then raise exception 'UNAUTHENTICATED'; end if;
  perform set_config('habitquest.trusted_rpc', 'on', true);

  select * into v_profile from public.profiles where id = v_uid for update;
  if not found then
    raise exception 'PROFILE_NOT_FOUND: Perfil não encontrado.';
  end if;

  if v_profile.party_id is null then
    select * into v_party from public.parties where name = 'KTZ - Know The Zero' limit 1;
    if found then
      update public.profiles set party_id = v_party.id where id = v_uid returning * into v_profile;
    end if;
  else
    select * into v_party from public.parties where id = v_profile.party_id;
  end if;

  return jsonb_build_object('profile', to_jsonb(v_profile), 'party', to_jsonb(v_party));
end;
$$;

revoke all on function public.ensure_ktz_membership() from public;
grant execute on function public.ensure_ktz_membership() to authenticated;

create or replace function public.claim_boss_defeat_rewards()
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_uid uuid := auth.uid();
begin
  if v_uid is null then raise exception 'UNAUTHENTICATED'; end if;
  perform set_config('habitquest.trusted_rpc', 'on', true);
  return public.internal_claim_boss_defeats_for_user(v_uid, null, false);
end;
$$;

revoke all on function public.claim_boss_defeat_rewards() from public;
grant execute on function public.claim_boss_defeat_rewards() to authenticated;

create or replace function public.select_party_boss(p_boss_index integer, p_cycle integer)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_uid uuid := auth.uid();
  v_profile public.profiles%rowtype;
  v_party public.parties%rowtype;
  v_total integer;
  v_chosen record;
  v_new_inst uuid := gen_random_uuid();
  v_metrics jsonb;
  v_stage_hist jsonb;
begin
  if v_uid is null then raise exception 'UNAUTHENTICATED'; end if;
  perform set_config('habitquest.trusted_rpc', 'on', true);

  if p_cycle < 0 or p_cycle > 20 then
    raise exception 'INVALID_BOSS_CYCLE';
  end if;
  select count(*) into v_total from public.game_boss_catalog;
  if p_boss_index < 0 or p_boss_index >= v_total then
    raise exception 'INVALID_BOSS_INDEX';
  end if;

  select * into v_profile from public.profiles where id = v_uid for update;
  if not found or v_profile.party_id is null then
    raise exception 'NO_PARTY';
  end if;

  select * into v_party from public.parties where id = v_profile.party_id for update;
  if not found then
    raise exception 'PARTY_NOT_FOUND';
  end if;

  if v_party.leader_id is distinct from v_uid then
    raise exception 'ONLY_LEADER: Apenas o líder da KTZ pode alterar ou reiniciar o Boss no Catálogo.';
  end if;

  select * into v_chosen from public.internal_boss_at_index_cycle(p_boss_index, p_cycle);

  update public.parties
  set
    boss_stage = v_chosen.target_stage,
    boss_instance_id = v_new_inst,
    last_transition_reason = 'manual_select',
    boss_id = v_chosen.boss_id,
    boss_name = v_chosen.boss_name,
    boss_sprite = v_chosen.boss_sprite,
    boss_hp = v_chosen.max_hp,
    boss_max_hp = v_chosen.max_hp,
    boss_attack = v_chosen.attack,
    reward_gold = v_chosen.reward_gold,
    reward_xp = v_chosen.reward_xp,
    boss_vulnerable = false,
    boss_weakened = false,
    status_effects = '[]'::jsonb
  where id = v_party.id
  returning * into v_party;

  -- Limpa buffs temporarios, posturas, statusEffects e dano do Boss em todos os membros da KTZ para esta nova instancia
  update public.profiles
  set
    buffs = '{"str":0,"int":0,"con":0,"per":0}'::jsonb,
    metrics = jsonb_set(
      jsonb_set(
        jsonb_set(
          jsonb_set(
            jsonb_set(
              jsonb_set(
                jsonb_set(
                  coalesce(metrics, '{}'::jsonb),
                  '{currentBossStage}', to_jsonb(v_chosen.target_stage), true
                ),
                '{currentBossInstanceId}', to_jsonb(v_new_inst::text), true
              ),
              '{currentBossDamage}', '0'::jsonb, true
            ),
            '{currentBossAssist}', '0'::jsonb, true
          ),
          '{bossStageHistory}',
          coalesce(metrics->'bossStageHistory', '{}'::jsonb) - (v_chosen.target_stage::text),
          true
        ),
        '{postureState}', '{"guardCharges":0,"critGuarantee":false,"shadowCharges":0}'::jsonb, true
      ),
      '{statusEffects}', '[]'::jsonb, true
    )
  where party_id = v_party.id;

  select * into v_profile from public.profiles where id = v_uid;

  insert into public.party_messages (party_id, user_id, username, kind, content)
  values (
    v_party.id,
    v_uid,
    'Sistema',
    'system',
    '🧭 ' || v_profile.username || ' alterou o Boss da Guilda para #' || v_chosen.target_stage || ' ' || v_chosen.boss_name || ' (' || v_chosen.max_hp || ' HP)!'
  );

  return jsonb_build_object(
    'profile', to_jsonb(v_profile),
    'party', to_jsonb(v_party),
    'result', jsonb_build_object('bossStage', v_chosen.target_stage, 'bossName', v_chosen.boss_name, 'bossMaxHp', v_chosen.max_hp)
  );
end;
$$;

revoke all on function public.select_party_boss(integer, integer) from public;
grant execute on function public.select_party_boss(integer, integer) to authenticated;

create or replace function public.log_study_entry(
  p_subject text,
  p_minutes integer,
  p_did_questions boolean,
  p_questions_done integer
)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_uid uuid := auth.uid();
  v_profile public.profiles%rowtype;
  v_party public.parties%rowtype;
  v_now timestamptz := now();
  v_now_ms bigint := floor(extract(epoch from v_now) * 1000)::bigint;
  v_today_key text := public.internal_br_day_key(v_now);
  v_mins integer := greatest(0, coalesce(p_minutes, 0));
  v_qs integer := case when coalesce(p_did_questions, false) then greatest(0, coalesce(p_questions_done, 0)) else 0 end;
  v_did_q boolean := coalesce(p_did_questions, false) and v_qs > 0;
  v_subject text := left(btrim(coalesce(p_subject, '')), 120);
  v_today_mins integer := 0;
  v_today_qs integer := 0;
  v_item jsonb;
  v_ts timestamptz;
  v_metrics jsonb;
  v_attrs jsonb;
  v_deck jsonb;
  v_boss_attack integer := 12;
  v_boss_vuln boolean := false;
  v_boss_weak boolean := false;
  v_total_factor numeric;
  v_effort_scale numeric;
  v_catchup numeric := 1.0;
  v_posture jsonb;
  v_guard integer;
  v_crit_guar boolean;
  v_shadow integer;
  v_exhaust_mult numeric;
  v_vuln_mult numeric;
  v_level_scale numeric;
  v_crit_chance numeric;
  v_is_crit boolean;
  v_crit_mult numeric;
  v_xp_gain integer;
  v_gold_gain integer;
  v_boss_dmg integer;
  v_mp_gain integer;
  v_stam_loss integer;
  v_con_mit numeric;
  v_weak_mult numeric;
  v_guard_mult numeric;
  v_shadow_mult numeric;
  v_deck_mit numeric;
  v_prog jsonb;
  v_old_hp integer;
  v_old_mp integer;
  v_drop_roll numeric;
  v_drop_kind text := null;
  v_drop_label text := null;
  v_roulette jsonb;
  v_energy numeric;
  v_total_energy numeric;
  v_tokens_earned integer := 0;
  v_uni jsonb;
  v_boost_ms bigint;
  v_prev_ms bigint;
  v_next_ms bigint;
  v_newly_ready integer := 0;
  v_entry jsonb;
  v_label text;
  v_parts text[] := ARRAY[]::text[];
  v_boss_res jsonb;
  v_claim_res jsonb;
  v_prev_inst_id text;
  v_defeated_ids uuid[];
  v_stable jsonb;
  v_status_effects jsonb := '[]'::jsonb;
  v_has_overcharge boolean := false;
  v_overcharge_mult numeric := 1.0;
  v_guard_assist integer := 0;
begin
  if v_uid is null then raise exception 'UNAUTHENTICATED'; end if;
  perform set_config('habitquest.trusted_rpc', 'on', true);

  if v_mins <= 0 and not v_did_q then
    raise exception 'INVALID_STUDY_INPUT: Informe tempo de teoria ou questões.';
  end if;
  if v_mins > 480 then
    raise exception 'STUDY_MAX_ENTRY: Máximo de 480 min (8h) por lançamento.';
  end if;
  if v_qs > 250 then
    raise exception 'STUDY_MAX_QUESTIONS: Máximo de 250 questões por lançamento.';
  end if;

  select * into v_profile from public.profiles where id = v_uid for update;
  if not found then raise exception 'PROFILE_NOT_FOUND'; end if;

  -- Verifica teto diario no servidor (960 min/dia e 600 questoes/dia)
  if jsonb_typeof(v_profile.study_entries) = 'array' then
    for v_item in select jsonb_array_elements(v_profile.study_entries)
    loop
      v_ts := public.internal_safe_timestamptz(v_item->>'loggedAt');
      if v_ts is not null and public.internal_br_day_key(v_ts) = v_today_key then
        v_today_mins := v_today_mins + greatest(0, coalesce((v_item->>'minutes')::integer, 0));
        if coalesce((v_item->>'didQuestions')::boolean, false) then
          v_today_qs := v_today_qs + greatest(0, coalesce((v_item->>'questionsDone')::integer, 0));
        end if;
      end if;
    end loop;
  end if;

  if v_mins > 0 and (v_today_mins + v_mins) > 960 then
    raise exception 'DAILY_STUDY_CAP: Limite diário de 960 min (16h) atingido (restam % min hoje).', greatest(0, 960 - v_today_mins);
  end if;
  if v_qs > 0 and (v_today_qs + v_qs) > 600 then
    raise exception 'DAILY_QUESTIONS_CAP: Limite diário de 600 questões atingido (restam % hoje).', greatest(0, 600 - v_today_qs);
  end if;

  if v_profile.party_id is not null then
    select * into v_party from public.parties where id = v_profile.party_id;
    if found then
      v_boss_attack := v_party.boss_attack;
      v_boss_vuln := v_party.boss_vulnerable;
      v_boss_weak := v_party.boss_weakened;
    end if;
  end if;

  v_metrics := coalesce(v_profile.metrics, '{}'::jsonb);
  v_posture := coalesce(v_metrics->'postureState', '{"guardCharges":0,"critGuarantee":false,"shadowCharges":0}'::jsonb);
  v_guard := greatest(0, coalesce((v_posture->>'guardCharges')::integer, 0));
  v_crit_guar := coalesce((v_posture->>'critGuarantee')::boolean, false);
  v_shadow := greatest(0, coalesce((v_posture->>'shadowCharges')::integer, 0));

  v_attrs := public.internal_total_attributes(v_profile.hero_class, v_profile.equipped, v_profile.allocated_stats, v_profile.buffs, v_metrics);
  v_deck := v_attrs->'deck';
  v_catchup := public.internal_catch_up_mult(v_profile.party_id, v_profile.level, coalesce((v_metrics->>'peakLevel')::integer, v_profile.level));

  v_total_factor := least(20.0::numeric, (v_mins::numeric / 30.0) + (v_qs::numeric * 0.08));
  v_effort_scale := least(2.0::numeric, greatest(0.15::numeric, v_total_factor / 2.0));

  v_status_effects := case when jsonb_typeof(v_metrics->'statusEffects') = 'array' then v_metrics->'statusEffects' else '[]'::jsonb end;
  select exists (
    select 1 from jsonb_array_elements(v_status_effects) elem where elem->>'id' = 'arcane_overcharge'
  ) into v_has_overcharge;
  v_overcharge_mult := case when v_has_overcharge then 1.0 + (public.internal_arcane_overcharge_pct((v_attrs->>'int')::integer)::numeric / 100.0) else 1.0 end;

  v_exhaust_mult := case when v_profile.hp <= 0 and not v_crit_guar and not v_has_overcharge then 0.7 else 1.0 end;
  v_vuln_mult := case when v_boss_vuln then 1.2 else 1.0 end;
  v_level_scale := public.internal_level_scale(v_profile.level);
  v_crit_chance := public.internal_crit_chance(
    v_profile.hero_class,
    (v_attrs->>'str')::integer,
    (v_attrs->>'per')::integer,
    v_shadow,
    (v_deck->>'critChancePct')::numeric
  );
  v_is_crit := v_crit_guar or (random()::numeric < v_crit_chance);
  v_crit_mult := case
    when v_crit_guar then (case when v_profile.hero_class = 'warrior' then 1.9 else 1.75 end)
    when v_is_crit then (case when v_profile.hero_class = 'warrior' then 1.65 else 1.5 end)
    else 1.0
  end;

  v_xp_gain := greatest(1, round(((26.0 * v_total_factor) * v_level_scale * greatest(1.0, v_catchup))::numeric)::integer);
  v_gold_gain := greatest(1, round(((6.0 * v_total_factor) * (1.0 + (v_attrs->>'per')::numeric * 0.02) * (case when v_profile.hero_class = 'rogue' then 1.1 else 1.0 end) * (case when v_shadow > 0 then 1.15 else 1.0 end) * v_crit_mult * v_exhaust_mult * (1.0 + (v_deck->>'goldPct')::numeric / 100.0))::numeric)::integer);
  v_boss_dmg := greatest(1, round(((10.0 * v_total_factor) * (1.0 + (v_attrs->>'str')::numeric * 0.02 + (v_attrs->>'int')::numeric * 0.014 + (v_attrs->>'con')::numeric * 0.012 + (v_attrs->>'per')::numeric * 0.01) * (case when v_profile.hero_class = 'warrior' then 1.05 else 1.0 end) * v_overcharge_mult * v_level_scale * v_crit_mult * v_exhaust_mult * v_vuln_mult * (1.0 + (v_deck->>'bossDamagePct')::numeric / 100.0))::numeric)::integer);
  v_mp_gain := case when v_total_factor > 0 then greatest(1, floor(3.5 * least(4.0::numeric, v_total_factor))::integer) else 0 end;

  v_con_mit := public.internal_con_mitigation((v_attrs->>'con')::integer);
  v_weak_mult := case when v_boss_weak then 0.75 else 1.0 end;
  v_guard_mult := case when v_guard > 0 then 0.5 else 1.0 end;
  v_shadow_mult := case when v_shadow > 0 then 0.6 else 1.0 end;
  v_deck_mit := greatest(0.7::numeric, 1.0 - (v_deck->>'staminaMitigationPct')::numeric / 100.0);
  v_stam_loss := greatest(1, round((v_boss_attack * 0.85 * v_con_mit * (case when v_profile.hero_class = 'healer' then 0.85 else 1.0 end) * v_weak_mult * v_guard_mult * v_shadow_mult * v_effort_scale * v_deck_mit)::numeric)::integer);

  if v_guard > 0 and v_stam_loss > 0 then
    v_guard_assist := round(((18.0 + (v_attrs->>'con')::numeric * 0.35) * public.internal_skill_level_scale(v_profile.level))::numeric)::integer;
  end if;

  v_old_hp := v_profile.hp;
  v_old_mp := v_profile.mp;
  v_prog := public.internal_grant_xp_and_resources(
    v_profile.level,
    v_profile.xp,
    greatest(0, v_profile.hp - v_stam_loss),
    public.internal_expected_max_hp(v_profile.level, (v_attrs->>'con')::integer),
    least(public.internal_expected_max_mp(v_profile.level, (v_attrs->>'int')::integer), least(public.internal_expected_max_mp(v_profile.level, (v_attrs->>'int')::integer), v_profile.mp) + v_mp_gain),
    public.internal_expected_max_mp(v_profile.level, (v_attrs->>'int')::integer),
    v_profile.gold,
    v_profile.buffs,
    (v_attrs->>'int')::integer,
    v_xp_gain, v_gold_gain, false, false, false,
    (v_attrs->>'con')::integer,
    v_profile.hero_class
  );

  -- Drop de tarefa
  v_stable := coalesce(v_profile.stable, '{"eggs":0,"potions":0,"pets":{}}'::jsonb);
  v_drop_roll := least(0.5::numeric, (public.internal_drop_chance((v_attrs->>'per')::integer, 0) * least(2.5::numeric, greatest(0.05::numeric, v_total_factor / 1.5))) + greatest(0, (v_deck->>'dropChancePct')::numeric) / 100.0);
  if random()::numeric <= v_drop_roll then
    if random() < 0.5 then
      v_drop_kind := 'egg'; v_drop_label := 'Ovo';
      v_stable := jsonb_set(v_stable, '{eggs}', to_jsonb(coalesce((v_stable->>'eggs')::integer, 0) + 1), true);
    else
      v_drop_kind := 'potion'; v_drop_label := 'Poção de Chocar';
      v_stable := jsonb_set(v_stable, '{potions}', to_jsonb(coalesce((v_stable->>'potions')::integer, 0) + 1), true);
    end if;
  end if;

  -- Roleta energia
  v_roulette := coalesce(v_metrics->'roulette', '{"energy":0,"tokens":0,"pityCounter":0,"totalSpins":0}'::jsonb);
  v_energy := round(((v_mins::numeric * 0.5) + (v_qs::numeric * 1.2))::numeric, 1);
  if v_now >= '2026-11-27T00:00:00-03:00'::timestamptz and v_energy > 0 then
    v_total_energy := coalesce((v_roulette->>'energy')::numeric, 0) + v_energy;
    v_tokens_earned := floor(v_total_energy / 100.0)::integer;
    v_roulette := jsonb_set(v_roulette, '{energy}', to_jsonb(round((mod(v_total_energy, 100.0))::numeric, 1)), true);
    v_roulette := jsonb_set(v_roulette, '{tokens}', to_jsonb(coalesce((v_roulette->>'tokens')::integer, 0) + v_tokens_earned), true);
  end if;

  -- Expedicao Universos (relogio do servidor)
  v_uni := public.internal_sync_universe_progress(v_metrics->'universes', v_now_ms);
  v_boost_ms := round(((v_mins + v_qs * 2) * 60000.0)::numeric)::bigint;
  if coalesce(v_uni->>'activeUniverseId', '') <> '' and v_boost_ms > 0 then
    v_prev_ms := greatest(0, coalesce((v_uni->'progressByUniverse'->>(v_uni->>'activeUniverseId'))::bigint, 0));
    v_next_ms := least(86400000::bigint, v_prev_ms + v_boost_ms);
    v_newly_ready := greatest(0, floor(v_next_ms / 28800000)::integer - floor(v_prev_ms / 28800000)::integer);
    v_uni := jsonb_set(v_uni, ARRAY['progressByUniverse', v_uni->>'activeUniverseId'], to_jsonb(v_next_ms), true);
  end if;

  v_entry := jsonb_build_object(
    'id', gen_random_uuid()::text,
    'subject', v_subject,
    'minutes', v_mins,
    'didQuestions', v_did_q,
    'questionsDone', v_qs,
    'createdAt', to_char(v_now at time zone 'America/Sao_Paulo', 'HH24:MI'),
    'loggedAt', v_now,
    'rewardApplied', true
  );

  v_metrics := jsonb_set(v_metrics, '{tasksCompleted}', to_jsonb(coalesce((v_metrics->>'tasksCompleted')::integer, 0) + 1), true);
  v_metrics := jsonb_set(v_metrics, '{criticalHits}', to_jsonb(coalesce((v_metrics->>'criticalHits')::integer, 0) + (case when v_is_crit then 1 else 0 end)), true);
  v_metrics := jsonb_set(v_metrics, '{totalGoldEarned}', to_jsonb(coalesce((v_metrics->>'totalGoldEarned')::integer, 0) + v_gold_gain), true);
  v_metrics := jsonb_set(v_metrics, '{totalBossDamage}', to_jsonb(coalesce((v_metrics->>'totalBossDamage')::integer, 0) + v_boss_dmg), true);
  v_metrics := jsonb_set(v_metrics, '{peakLevel}', to_jsonb(greatest(coalesce((v_metrics->>'peakLevel')::integer, 1), (v_prog->>'level')::integer)), true);
  v_metrics := jsonb_set(v_metrics, '{roulette}', v_roulette, true);
  v_metrics := jsonb_set(v_metrics, '{universes}', v_uni, true);
  v_metrics := jsonb_set(v_metrics, '{postureState}', jsonb_build_object('guardCharges', greatest(0, v_guard - 1), 'critGuarantee', false, 'shadowCharges', greatest(0, v_shadow - 1)), true);
  if v_has_overcharge then
    select coalesce(jsonb_agg(elem), '[]'::jsonb) into v_status_effects
    from jsonb_array_elements(v_status_effects) elem
    where elem->>'id' <> 'arcane_overcharge';
    v_metrics := jsonb_set(v_metrics, '{statusEffects}', v_status_effects, true);
  end if;
  if v_party.id is not null then
    v_prev_inst_id := coalesce(v_metrics->>'currentBossInstanceId', '');
    v_metrics := jsonb_set(v_metrics, '{currentBossStage}', to_jsonb(v_party.boss_stage), true);
    v_metrics := jsonb_set(v_metrics, '{currentBossInstanceId}', to_jsonb(v_party.boss_instance_id::text), true);
    v_metrics := jsonb_set(v_metrics, '{currentBossDamage}', to_jsonb(
      (case when v_prev_inst_id = v_party.boss_instance_id::text then coalesce((v_metrics->>'currentBossDamage')::integer, 0) else 0 end) + v_boss_dmg
    ), true);
    v_metrics := jsonb_set(v_metrics, '{currentBossAssist}', to_jsonb(
      (case when v_prev_inst_id = v_party.boss_instance_id::text then coalesce((v_metrics->>'currentBossAssist')::integer, 0) else 0 end) + v_guard_assist
    ), true);
  end if;

  update public.profiles
  set
    level = (v_prog->>'level')::integer,
    xp = (v_prog->>'xp')::integer,
    xp_to_next = (v_prog->>'xp_to_next')::integer,
    hp = (v_prog->>'hp')::integer,
    max_hp = (v_prog->>'max_hp')::integer,
    mp = (v_prog->>'mp')::integer,
    max_mp = (v_prog->>'max_mp')::integer,
    gold = (v_prog->>'gold')::integer,
    stable = v_stable,
    metrics = v_metrics,
    study_entries = jsonb_build_array(v_entry) || (case when jsonb_typeof(study_entries) = 'array' then study_entries else '[]'::jsonb end)
  where id = v_uid
  returning * into v_profile;

  if v_subject <> '' then
    v_label := 'Estudo: ' || v_subject;
  elsif v_did_q and v_mins <= 0 then
    v_label := 'Bateria de Questões';
  else
    v_label := 'Estudo Teórico';
  end if;
  if v_mins > 0 then v_parts := array_append(v_parts, v_mins || ' min'); end if;
  if v_did_q then v_parts := array_append(v_parts, v_qs || ' questões'); end if;

  if v_party.id is not null then
    insert into public.party_messages (party_id, user_id, username, kind, content)
    values (v_party.id, v_uid, 'Sistema', 'system', v_profile.username || ' registrou ' || v_label || ' (' || array_to_string(v_parts, ', ') || ').');

    v_boss_res := public.internal_apply_boss_damage(v_party.id, v_uid, v_profile.username, v_boss_dmg, v_guard_assist, v_label);
    if v_drop_label is not null then
      insert into public.party_messages (party_id, user_id, username, kind, content)
      values (v_party.id, v_uid, 'Sistema', 'system', '🎁 ' || v_profile.username || ' encontrou: ' || v_drop_label || '!');
    end if;
    if v_tokens_earned > 0 then
      insert into public.party_messages (party_id, user_id, username, kind, content)
      values (v_party.id, v_uid, 'Sistema', 'system', '🎡 ' || v_profile.username || ' ganhou +' || v_tokens_earned || ' Ficha(s) da Roleta!');
    end if;
    if v_newly_ready > 0 then
      insert into public.party_messages (party_id, user_id, username, kind, content)
      values (v_party.id, v_uid, 'Sistema', 'system', '🌌 ' || v_profile.username || ' completou +' || v_newly_ready || ' carta(s) na Expedição!');
    end if;

    if coalesce((v_boss_res->>'defeated')::boolean, false) then
      select array_agg(val::uuid) into v_defeated_ids from jsonb_array_elements_text(v_boss_res->'defeatIds') val;
      v_claim_res := public.internal_claim_boss_defeats_for_user(v_uid, v_defeated_ids, true);
      select * into v_profile from public.profiles where id = v_uid;
      select * into v_party from public.parties where id = v_profile.party_id;
    else
      if coalesce((v_prog->>'leveledUp')::boolean, false) then
        insert into public.party_messages (party_id, user_id, username, kind, content)
        values (v_party.id, v_uid, 'Sistema', 'system', '🎉 ' || v_profile.username || ' alcançou o Nível ' || v_profile.level || '!');
      end if;
      if v_old_hp > 0 and v_profile.hp = 0 then
        insert into public.party_messages (party_id, user_id, username, kind, content)
        values (v_party.id, v_uid, 'Sistema', 'system', '⚠️ ' || v_profile.username || ' ficou Exausto (0 Estamina)!');
      end if;
      select * into v_party from public.parties where id = v_profile.party_id;
    end if;
  end if;

  return jsonb_build_object(
    'profile', to_jsonb(v_profile),
    'party', to_jsonb(v_party),
    'result', jsonb_build_object(
      'deltaXp', v_xp_gain,
      'deltaGold', v_gold_gain,
      'staminaLost', v_stam_loss,
      'bossDamage', v_boss_dmg,
      'isCritical', v_is_crit,
      'leveledUp', coalesce((v_prog->>'leveledUp')::boolean, false) or coalesce((v_claim_res->>'leveledUp')::boolean, false),
      'nextLevel', v_profile.level,
      'becameExhausted', (v_old_hp > 0 and v_profile.hp = 0),
      'dropLabel', v_drop_label,
      'bossDefeated', coalesce((v_boss_res->>'defeated')::boolean, false),
      'bossName', coalesce(v_boss_res->>'defeatedBossName', v_party.boss_name, ''),
      'nextBossName', v_party.boss_name
    )
  );
end;
$$;

revoke all on function public.log_study_entry(text, integer, boolean, integer) from public;
grant execute on function public.log_study_entry(text, integer, boolean, integer) to authenticated;

create or replace function public.log_workout_entry(
  p_cardio boolean,
  p_musculacao boolean,
  p_cardio_type text,
  p_km numeric,
  p_duration_minutes integer,
  p_muscle_group text,
  p_notes text
)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_uid uuid := auth.uid();
  v_profile public.profiles%rowtype;
  v_party public.parties%rowtype;
  v_now timestamptz := now();
  v_now_ms bigint := floor(extract(epoch from v_now) * 1000)::bigint;
  v_today_key text := public.internal_br_day_key(v_now);
  v_cardio boolean := coalesce(p_cardio, false);
  v_musc boolean := coalesce(p_musculacao, false);
  v_ctype text := coalesce(nullif(p_cardio_type, ''), 'running');
  v_km numeric := coalesce(p_km, 0);
  v_dur integer := coalesce(p_duration_minutes, 0);
  v_pace numeric;
  v_speed numeric;
  v_today_musc integer := 0;
  v_today_km_eq numeric := 0;
  v_item jsonb;
  v_ts timestamptz;
  v_entry jsonb;
  v_km_eq numeric := 0;
  v_metrics jsonb;
  v_attrs jsonb;
  v_deck jsonb;
  v_boss_attack integer := 12;
  v_boss_vuln boolean := false;
  v_boss_weak boolean := false;
  v_base_xp numeric;
  v_base_gold numeric;
  v_base_dmg numeric;
  v_base_mp numeric;
  v_effort_scale numeric;
  v_effort_factor numeric;
  v_catchup numeric := 1.0;
  v_posture jsonb;
  v_guard integer;
  v_crit_guar boolean;
  v_shadow integer;
  v_exhaust_mult numeric;
  v_vuln_mult numeric;
  v_level_scale numeric;
  v_crit_chance numeric;
  v_is_crit boolean;
  v_crit_mult numeric;
  v_xp_gain integer;
  v_gold_gain integer;
  v_boss_dmg integer;
  v_mp_gain integer;
  v_stam_loss integer;
  v_prog jsonb;
  v_old_hp integer;
  v_drop_roll numeric;
  v_drop_label text := null;
  v_stable jsonb;
  v_roulette jsonb;
  v_energy numeric;
  v_total_energy numeric;
  v_tokens_earned integer := 0;
  v_uni jsonb;
  v_boost_ms bigint;
  v_prev_ms bigint;
  v_next_ms bigint;
  v_newly_ready integer := 0;
  v_label text;
  v_boss_res jsonb;
  v_claim_res jsonb;
  v_prev_inst_id text;
  v_defeated_ids uuid[];
  v_guard_assist integer := 0;
  v_workout_fury_mult numeric := 1.0;
begin
  if v_uid is null then raise exception 'UNAUTHENTICATED'; end if;
  perform set_config('habitquest.trusted_rpc', 'on', true);

  if not v_cardio and not v_musc then
    raise exception 'INVALID_WORKOUT: Selecione musculação ou cárdio.';
  end if;

  if v_musc then
    if v_dur < 20 or v_dur > 240 then
      raise exception 'INVALID_MUSC_DURATION: Treino muscular requer duração entre 20 e 240 minutos.';
    end if;
  end if;

  if v_cardio then
    if v_ctype not in ('running', 'walking', 'cycling', 'hiit') then
      raise exception 'INVALID_CARDIO_TYPE';
    end if;
    if v_ctype = 'hiit' then
      if v_dur < 5 or v_dur > 60 then
        raise exception 'INVALID_HIIT: HIIT requer entre 5 e 60 minutos.';
      end if;
    elsif v_ctype = 'cycling' then
      if v_km < 0.5 or v_km > 45 or v_dur < 3 or v_dur > 360 then
        raise exception 'INVALID_CYCLING: Valores fora do limite permitido (0.5-45km, 3-360min).';
      end if;
      v_speed := v_km / (v_dur::numeric / 60.0);
      if v_speed < 5 or v_speed > 55 then
        raise exception 'UNREAL_CYCLING_SPEED: Velocidade média inválida (% km/h).', round(v_speed, 1);
      end if;
    else
      if v_km < 0.1 or v_km > 15 or v_dur < 2 or v_dur > 300 then
        raise exception 'INVALID_RUN: Valores fora do limite permitido (0.1-15km, 2-300min).';
      end if;
      v_pace := v_dur::numeric / v_km;
      if v_pace < 2.5 or v_pace > 30 then
        raise exception 'UNREAL_RUN_PACE: Pace físico inválido (% min/km).', round(v_pace, 2);
      end if;
    end if;
  end if;

  select * into v_profile from public.profiles where id = v_uid for update;
  if not found then raise exception 'PROFILE_NOT_FOUND'; end if;

  if jsonb_typeof(v_profile.workout_entries) = 'array' then
    for v_item in select jsonb_array_elements(v_profile.workout_entries)
    loop
      v_ts := public.internal_safe_timestamptz(v_item->>'loggedAt');
      if v_ts is not null and public.internal_br_day_key(v_ts) = v_today_key then
        if coalesce((v_item->>'musculacao')::boolean, false) then
          v_today_musc := v_today_musc + 1;
        end if;
        v_today_km_eq := v_today_km_eq + public.internal_cardio_km_eq(v_item);
      end if;
    end loop;
  end if;

  if v_musc and v_today_musc >= 1 then
    raise exception 'DAILY_MUSC_CAP: Limite diário de 1 treino de musculação por dia atingido.';
  end if;

  v_entry := jsonb_build_object(
    'id', gen_random_uuid()::text,
    'cardio', v_cardio,
    'musculacao', v_musc,
    'cardioType', case when v_cardio then v_ctype else null end,
    'km', case when v_cardio and v_ctype <> 'hiit' then v_km else null end,
    'durationMinutes', v_dur,
    'muscleGroup', case when v_musc and btrim(coalesce(p_muscle_group, '')) <> '' then left(btrim(p_muscle_group), 80) else null end,
    'notes', case when btrim(coalesce(p_notes, '')) <> '' then left(btrim(p_notes), 160) else null end,
    'createdAt', to_char(v_now at time zone 'America/Sao_Paulo', 'HH24:MI'),
    'loggedAt', v_now,
    'rewardApplied', true
  );

  v_km_eq := case when v_cardio then least(22.5::numeric, greatest(0::numeric, public.internal_cardio_km_eq(v_entry))) else 0::numeric end;
  if v_cardio and not v_musc and v_km_eq <= 0 then
    raise exception 'INVALID_CARDIO_KM_EQ';
  end if;
  if v_cardio and (v_today_km_eq + v_km_eq) > 30 then
    raise exception 'DAILY_CARDIO_CAP: Limite diário de 30 km eq. de cárdio atingido.';
  end if;

  if v_profile.party_id is not null then
    select * into v_party from public.parties where id = v_profile.party_id;
    if found then
      v_boss_attack := v_party.boss_attack;
      v_boss_vuln := v_party.boss_vulnerable;
      v_boss_weak := v_party.boss_weakened;
    end if;
  end if;

  v_metrics := coalesce(v_profile.metrics, '{}'::jsonb);
  v_posture := coalesce(v_metrics->'postureState', '{"guardCharges":0,"critGuarantee":false,"shadowCharges":0}'::jsonb);
  v_guard := greatest(0, coalesce((v_posture->>'guardCharges')::integer, 0));
  v_crit_guar := coalesce((v_posture->>'critGuarantee')::boolean, false);
  v_shadow := greatest(0, coalesce((v_posture->>'shadowCharges')::integer, 0));

  v_attrs := public.internal_total_attributes(v_profile.hero_class, v_profile.equipped, v_profile.allocated_stats, v_profile.buffs, v_metrics);
  v_deck := v_attrs->'deck';
  v_catchup := public.internal_catch_up_mult(v_profile.party_id, v_profile.level, coalesce((v_metrics->>'peakLevel')::integer, v_profile.level));

  v_base_xp := (case when v_musc then 68 else 0 end) + (case when v_cardio then 32.0 * v_km_eq else 0 end);
  v_base_gold := (case when v_musc then 10 else 0 end) + (case when v_cardio then 5.0 * v_km_eq else 0 end);
  v_base_dmg := (case when v_musc then 17 else 0 end) + (case when v_cardio then 9.0 * v_km_eq else 0 end);
  v_base_mp := (case when v_musc then 5 else 0 end) + (case when v_cardio then least(9.0::numeric, greatest(2.0::numeric, v_km_eq * 1.4)) else 0 end);
  v_effort_scale := least(2.0::numeric, greatest(0.2::numeric, (case when v_musc then 1.0 else 0 end) + v_km_eq / 3.0));
  v_effort_factor := least(2.5::numeric, greatest(0.3::numeric, (case when v_musc then 1.5 else 0 end) + v_km_eq * 0.25));

  v_exhaust_mult := case when v_profile.hp <= 0 and not v_crit_guar then 0.7 else 1.0 end;
  v_vuln_mult := case when v_boss_vuln then 1.2 else 1.0 end;
  v_level_scale := public.internal_level_scale(v_profile.level);
  v_crit_chance := public.internal_crit_chance(
    v_profile.hero_class,
    (v_attrs->>'str')::integer,
    (v_attrs->>'per')::integer,
    v_shadow,
    (v_deck->>'critChancePct')::numeric
  );
  v_is_crit := v_crit_guar or (random()::numeric < v_crit_chance);
  v_crit_mult := case
    when v_crit_guar then (case when v_profile.hero_class = 'warrior' then 1.9 else 1.75 end)
    when v_is_crit then (case when v_profile.hero_class = 'warrior' then 1.65 else 1.5 end)
    else 1.0
  end;
  v_workout_fury_mult := case when v_crit_guar and v_profile.hero_class = 'warrior' then 1.25 else 1.0 end;

  v_xp_gain := greatest(1, round((v_base_xp * v_level_scale * greatest(1.0, v_catchup))::numeric)::integer);
  v_gold_gain := greatest(1, round((v_base_gold * (1.0 + (v_attrs->>'per')::numeric * 0.02) * (case when v_profile.hero_class = 'rogue' then 1.1 else 1.0 end) * (case when v_shadow > 0 then 1.15 else 1.0 end) * v_crit_mult * v_exhaust_mult * (1.0 + (v_deck->>'goldPct')::numeric / 100.0))::numeric)::integer);
  v_boss_dmg := greatest(1, round((v_base_dmg * (1.0 + (v_attrs->>'str')::numeric * 0.02 + (v_attrs->>'int')::numeric * 0.014 + (v_attrs->>'con')::numeric * 0.012 + (v_attrs->>'per')::numeric * 0.01) * (case when v_profile.hero_class = 'warrior' then 1.05 else 1.0 end) * v_workout_fury_mult * v_level_scale * v_crit_mult * v_exhaust_mult * v_vuln_mult * (1.0 + (v_deck->>'bossDamagePct')::numeric / 100.0))::numeric)::integer);
  v_mp_gain := case when v_base_mp > 0 then greatest(1, floor(v_base_mp)::integer) else 0 end;

  v_stam_loss := greatest(1, round((v_boss_attack * 0.85 * public.internal_con_mitigation((v_attrs->>'con')::integer) * (case when v_profile.hero_class = 'healer' then 0.85 else 1.0 end) * (case when v_boss_weak then 0.75 else 1.0 end) * (case when v_guard > 0 then 0.5 else 1.0 end) * (case when v_shadow > 0 then 0.6 else 1.0 end) * v_effort_scale * greatest(0.7::numeric, 1.0 - (v_deck->>'staminaMitigationPct')::numeric / 100.0))::numeric)::integer);

  if v_guard > 0 and v_stam_loss > 0 then
    v_guard_assist := round(((18.0 + (v_attrs->>'con')::numeric * 0.35) * public.internal_skill_level_scale(v_profile.level))::numeric)::integer;
  end if;

  v_old_hp := v_profile.hp;
  v_prog := public.internal_grant_xp_and_resources(
    v_profile.level,
    v_profile.xp,
    greatest(0, v_profile.hp - v_stam_loss),
    public.internal_expected_max_hp(v_profile.level, (v_attrs->>'con')::integer),
    least(public.internal_expected_max_mp(v_profile.level, (v_attrs->>'int')::integer), least(public.internal_expected_max_mp(v_profile.level, (v_attrs->>'int')::integer), v_profile.mp) + v_mp_gain),
    public.internal_expected_max_mp(v_profile.level, (v_attrs->>'int')::integer),
    v_profile.gold,
    v_profile.buffs,
    (v_attrs->>'int')::integer,
    v_xp_gain, v_gold_gain, false, false, false,
    (v_attrs->>'con')::integer,
    v_profile.hero_class
  );

  v_stable := coalesce(v_profile.stable, '{"eggs":0,"potions":0,"pets":{}}'::jsonb);
  v_drop_roll := least(0.5::numeric, (public.internal_drop_chance((v_attrs->>'per')::integer, 0) * least(2.5::numeric, greatest(0.05::numeric, v_effort_factor / 1.5))) + greatest(0, (v_deck->>'dropChancePct')::numeric) / 100.0);
  if random()::numeric <= v_drop_roll then
    if random() < 0.5 then
      v_drop_label := 'Ovo';
      v_stable := jsonb_set(v_stable, '{eggs}', to_jsonb(coalesce((v_stable->>'eggs')::integer, 0) + 1), true);
    else
      v_drop_label := 'Poção de Chocar';
      v_stable := jsonb_set(v_stable, '{potions}', to_jsonb(coalesce((v_stable->>'potions')::integer, 0) + 1), true);
    end if;
  end if;

  v_roulette := coalesce(v_metrics->'roulette', '{"energy":0,"tokens":0,"pityCounter":0,"totalSpins":0}'::jsonb);
  v_energy := round(((case when v_musc then 35.0 else 0 end) + (case when v_cardio then v_km_eq * 15.0 else 0 end))::numeric, 1);
  if v_now >= '2026-11-27T00:00:00-03:00'::timestamptz and v_energy > 0 then
    v_total_energy := coalesce((v_roulette->>'energy')::numeric, 0) + v_energy;
    v_tokens_earned := floor(v_total_energy / 100.0)::integer;
    v_roulette := jsonb_set(v_roulette, '{energy}', to_jsonb(round((mod(v_total_energy, 100.0))::numeric, 1)), true);
    v_roulette := jsonb_set(v_roulette, '{tokens}', to_jsonb(coalesce((v_roulette->>'tokens')::integer, 0) + v_tokens_earned), true);
  end if;

  v_uni := public.internal_sync_universe_progress(v_metrics->'universes', v_now_ms);
  v_boost_ms := round((((case when v_musc then 60.0 else 0 end) + (case when v_cardio then v_km_eq * 25.0 else 0 end)) * 60000.0)::numeric)::bigint;
  if coalesce(v_uni->>'activeUniverseId', '') <> '' and v_boost_ms > 0 then
    v_prev_ms := greatest(0, coalesce((v_uni->'progressByUniverse'->>(v_uni->>'activeUniverseId'))::bigint, 0));
    v_next_ms := least(86400000::bigint, v_prev_ms + v_boost_ms);
    v_newly_ready := greatest(0, floor(v_next_ms / 28800000)::integer - floor(v_prev_ms / 28800000)::integer);
    v_uni := jsonb_set(v_uni, ARRAY['progressByUniverse', v_uni->>'activeUniverseId'], to_jsonb(v_next_ms), true);
  end if;

  v_metrics := jsonb_set(v_metrics, '{tasksCompleted}', to_jsonb(coalesce((v_metrics->>'tasksCompleted')::integer, 0) + 1), true);
  v_metrics := jsonb_set(v_metrics, '{criticalHits}', to_jsonb(coalesce((v_metrics->>'criticalHits')::integer, 0) + (case when v_is_crit then 1 else 0 end)), true);
  v_metrics := jsonb_set(v_metrics, '{totalGoldEarned}', to_jsonb(coalesce((v_metrics->>'totalGoldEarned')::integer, 0) + v_gold_gain), true);
  v_metrics := jsonb_set(v_metrics, '{totalBossDamage}', to_jsonb(coalesce((v_metrics->>'totalBossDamage')::integer, 0) + v_boss_dmg), true);
  v_metrics := jsonb_set(v_metrics, '{peakLevel}', to_jsonb(greatest(coalesce((v_metrics->>'peakLevel')::integer, 1), (v_prog->>'level')::integer)), true);
  v_metrics := jsonb_set(v_metrics, '{roulette}', v_roulette, true);
  v_metrics := jsonb_set(v_metrics, '{universes}', v_uni, true);
  v_metrics := jsonb_set(v_metrics, '{postureState}', jsonb_build_object('guardCharges', greatest(0, v_guard - 1), 'critGuarantee', false, 'shadowCharges', greatest(0, v_shadow - 1)), true);
  if v_party.id is not null then
    v_prev_inst_id := coalesce(v_metrics->>'currentBossInstanceId', '');
    v_metrics := jsonb_set(v_metrics, '{currentBossStage}', to_jsonb(v_party.boss_stage), true);
    v_metrics := jsonb_set(v_metrics, '{currentBossInstanceId}', to_jsonb(v_party.boss_instance_id::text), true);
    v_metrics := jsonb_set(v_metrics, '{currentBossDamage}', to_jsonb(
      (case when v_prev_inst_id = v_party.boss_instance_id::text then coalesce((v_metrics->>'currentBossDamage')::integer, 0) else 0 end) + v_boss_dmg
    ), true);
    v_metrics := jsonb_set(v_metrics, '{currentBossAssist}', to_jsonb(
      (case when v_prev_inst_id = v_party.boss_instance_id::text then coalesce((v_metrics->>'currentBossAssist')::integer, 0) else 0 end) + v_guard_assist
    ), true);
  end if;

  update public.profiles
  set
    level = (v_prog->>'level')::integer,
    xp = (v_prog->>'xp')::integer,
    xp_to_next = (v_prog->>'xp_to_next')::integer,
    hp = (v_prog->>'hp')::integer,
    max_hp = (v_prog->>'max_hp')::integer,
    mp = (v_prog->>'mp')::integer,
    max_mp = (v_prog->>'max_mp')::integer,
    gold = (v_prog->>'gold')::integer,
    stable = v_stable,
    metrics = v_metrics,
    workout_entries = jsonb_build_array(v_entry) || (case when jsonb_typeof(workout_entries) = 'array' then workout_entries else '[]'::jsonb end)
  where id = v_uid
  returning * into v_profile;

  v_label := array_to_string(array_remove(ARRAY[
    case when v_cardio then 'Cárdio ' || v_km_eq || ' km eq.' else null end,
    case when v_musc then 'Musculação (' || v_dur || ' min)' else null end
  ], null), ' + ');

  if v_party.id is not null then
    insert into public.party_messages (party_id, user_id, username, kind, content)
    values (v_party.id, v_uid, 'Sistema', 'system', '💪 ' || v_profile.username || ' registrou Treino: ' || v_label || '.');

    v_boss_res := public.internal_apply_boss_damage(v_party.id, v_uid, v_profile.username, v_boss_dmg, v_guard_assist, 'Treino: ' || v_label);
    if v_drop_label is not null then
      insert into public.party_messages (party_id, user_id, username, kind, content)
      values (v_party.id, v_uid, 'Sistema', 'system', '🎁 ' || v_profile.username || ' encontrou: ' || v_drop_label || '!');
    end if;
    if v_tokens_earned > 0 then
      insert into public.party_messages (party_id, user_id, username, kind, content)
      values (v_party.id, v_uid, 'Sistema', 'system', '🎡 ' || v_profile.username || ' ganhou +' || v_tokens_earned || ' Ficha(s) da Roleta!');
    end if;
    if v_newly_ready > 0 then
      insert into public.party_messages (party_id, user_id, username, kind, content)
      values (v_party.id, v_uid, 'Sistema', 'system', '🌌 ' || v_profile.username || ' completou +' || v_newly_ready || ' carta(s) na Expedição!');
    end if;

    if coalesce((v_boss_res->>'defeated')::boolean, false) then
      select array_agg(val::uuid) into v_defeated_ids from jsonb_array_elements_text(v_boss_res->'defeatIds') val;
      v_claim_res := public.internal_claim_boss_defeats_for_user(v_uid, v_defeated_ids, true);
      select * into v_profile from public.profiles where id = v_uid;
      select * into v_party from public.parties where id = v_profile.party_id;
    else
      if coalesce((v_prog->>'leveledUp')::boolean, false) then
        insert into public.party_messages (party_id, user_id, username, kind, content)
        values (v_party.id, v_uid, 'Sistema', 'system', '🎉 ' || v_profile.username || ' alcançou o Nível ' || v_profile.level || '!');
      end if;
      if v_old_hp > 0 and v_profile.hp = 0 then
        insert into public.party_messages (party_id, user_id, username, kind, content)
        values (v_party.id, v_uid, 'Sistema', 'system', '⚠️ ' || v_profile.username || ' ficou Exausto (0 Estamina)!');
      end if;
      select * into v_party from public.parties where id = v_profile.party_id;
    end if;
  end if;

  return jsonb_build_object(
    'profile', to_jsonb(v_profile),
    'party', to_jsonb(v_party),
    'result', jsonb_build_object(
      'deltaXp', v_xp_gain,
      'deltaGold', v_gold_gain,
      'staminaLost', v_stam_loss,
      'bossDamage', v_boss_dmg,
      'isCritical', v_is_crit,
      'leveledUp', coalesce((v_prog->>'leveledUp')::boolean, false) or coalesce((v_claim_res->>'leveledUp')::boolean, false),
      'nextLevel', v_profile.level,
      'becameExhausted', (v_old_hp > 0 and v_profile.hp = 0),
      'dropLabel', v_drop_label,
      'bossDefeated', coalesce((v_boss_res->>'defeated')::boolean, false),
      'bossName', coalesce(v_boss_res->>'defeatedBossName', v_party.boss_name, ''),
      'nextBossName', v_party.boss_name
    )
  );
end;
$$;

revoke all on function public.log_workout_entry(boolean, boolean, text, numeric, integer, text, text) from public;
grant execute on function public.log_workout_entry(boolean, boolean, text, numeric, integer, text, text) to authenticated;

create or replace function public.cast_class_skill(p_skill_id text)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_uid uuid := auth.uid();
  v_profile public.profiles%rowtype;
  v_party public.parties%rowtype;
  v_now timestamptz := now();
  v_today_key text := public.internal_br_day_key(v_now);
  v_skill record;
  v_skill_name text;
  v_mp_cost integer;
  v_daily_limit integer := null;
  v_is_group boolean := false;
  v_any_can_buff boolean := false;
  v_metrics jsonb;
  v_daily_casts jsonb;
  v_counts jsonb;
  v_used integer := 0;
  v_attrs jsonb;
  v_deck jsonb;
  v_str integer; v_int integer; v_con integer; v_per integer;
  v_posture jsonb;
  v_guard integer;
  v_crit_guar boolean;
  v_shadow integer;
  v_level_scale numeric;
  v_skill_level_scale numeric;
  v_skill_power_mult numeric;
  v_healer_heal_mult numeric;
  v_exhaust_mult numeric;
  v_vuln_mult numeric;
  v_shadow_crit boolean;
  v_crit_chance numeric;
  v_crit_mult numeric;
  v_status_effects jsonb := '[]'::jsonb;
  v_has_overcharge boolean := false;
  v_loot_lv_mult numeric;
  v_boss_dmg integer := 0;
  v_assist integer := 0;
  v_healed_hp integer := 0;
  v_gold_gain integer := 0;
  v_stam_loss integer := 0;
  v_dodged boolean := false;
  v_group_heal integer := 0;
  v_group_mana integer := 0;
  v_applied_buff_key text := null;
  v_applied_buff_amt integer := 0;
  v_buff_bonus integer := 0;
  v_next_buff_val integer := 0;
  v_buffs jsonb;
  v_hp integer;
  v_mp integer;
  v_gold integer;
  v_boss_attack integer := 12;
  v_boss_vuln boolean := false;
  v_boss_weak boolean := false;
  v_any_needs_heal boolean := false;
  v_any_ally_needs_mana boolean := false;
  v_drop_roll numeric;
  v_drop_label text := null;
  v_stable jsonb;
  v_log_msg text := null;
  v_boss_res jsonb := '{}'::jsonb;
  v_claim_res jsonb := '{}'::jsonb;
  v_defeated_ids uuid[];
  v_weak_mult numeric;
  v_con_mit numeric;
  v_guard_mult numeric;
  v_shadow_mult numeric;
  v_deck_mit numeric;
  v_applied_vuln boolean := false;
  v_applied_weak boolean := false;
  v_prev_inst_id text;
  v_already_vuln boolean := false;
begin
  if v_uid is null then raise exception 'UNAUTHENTICATED'; end if;
  perform set_config('habitquest.trusted_rpc', 'on', true);

  select * into v_profile from public.profiles where id = v_uid for update;
  if not found then raise exception 'PROFILE_NOT_FOUND'; end if;

  if v_profile.party_id is not null then
    select * into v_party from public.parties where id = v_profile.party_id for update;
    if found then
      v_boss_attack := v_party.boss_attack;
      v_boss_vuln := v_party.boss_vulnerable;
      v_boss_weak := v_party.boss_weakened;
    end if;
  end if;

  -- Verifica classe + metadados da skill via catálogo game_skills
  select * into v_skill from public.game_skills where id = p_skill_id;
  if not found then
    raise exception 'UNKNOWN_SKILL';
  end if;
  if v_skill.class_id <> v_profile.hero_class then
    raise exception 'SKILL_WRONG_CLASS';
  end if;
  v_skill_name := v_skill.name;
  v_daily_limit := v_skill.daily_limit;
  v_is_group := v_skill.is_group;

  v_metrics := coalesce(v_profile.metrics, '{}'::jsonb);
  v_attrs := public.internal_total_attributes(v_profile.hero_class, v_profile.equipped, v_profile.allocated_stats, v_profile.buffs, v_metrics);
  v_deck := v_attrs->'deck';
  v_str := (v_attrs->>'str')::integer;
  v_int := (v_attrs->>'int')::integer;
  v_con := (v_attrs->>'con')::integer;
  v_per := (v_attrs->>'per')::integer;

  v_mp_cost := public.internal_effective_skill_mp_cost(v_skill.mp_cost, v_int);
  if v_profile.mp < v_mp_cost then
    raise exception 'NO_MP: Mana insuficiente!';
  end if;

  v_daily_casts := coalesce(v_metrics->'dailySkillCasts', '{}'::jsonb);
  if coalesce(v_daily_casts->>'dayKey', '') = v_today_key then
    v_counts := coalesce(v_daily_casts->'counts', '{}'::jsonb);
  else
    v_counts := '{}'::jsonb;
  end if;

  if v_daily_limit is not null then
    v_used := coalesce((v_counts->>p_skill_id)::integer, 0);
    if v_used >= v_daily_limit then
      raise exception 'DAILY_SKILL_LIMIT: Limite diário desta habilidade atingido.';
    end if;
  end if;

  if p_skill_id = 'quick_breath' and v_profile.hp >= v_profile.max_hp then
    raise exception 'FULL_STAMINA: Sua Estamina já está cheia!';
  end if;

  if p_skill_id = 'guild_wall' then
    select exists (
      select 1 from public.profiles
      where (id = v_uid or (v_party.id is not null and party_id = v_party.id)) and hp < max_hp
    ) into v_any_needs_heal;
    if not v_any_needs_heal then
      raise exception 'PARTY_FULL_STAMINA: Toda a Guilda KTZ já está com a Estamina cheia!';
    end if;
  end if;

  if p_skill_id = 'ethereal_wave' and v_party.id is not null then
    select exists (
      select 1 from public.profiles where party_id = v_party.id and id <> v_uid and mp < max_mp
    ) into v_any_ally_needs_mana;
    if not v_any_ally_needs_mana then
      raise exception 'ALLIES_FULL_MANA: Todos os aliados da KTZ já estão com a Mana cheia!';
    end if;
  end if;

  if p_skill_id = 'curse_weakness' and v_boss_weak then
    raise exception 'BOSS_ALREADY_WEAKENED: O Boss já está Enfraquecido!';
  end if;

  v_buffs := coalesce(v_profile.buffs, '{"str":0,"int":0,"con":0,"per":0}'::jsonb);
  v_posture := coalesce(v_metrics->'postureState', '{"guardCharges":0,"critGuarantee":false,"shadowCharges":0}'::jsonb);
  v_guard := greatest(0, coalesce((v_posture->>'guardCharges')::integer, 0));
  v_crit_guar := coalesce((v_posture->>'critGuarantee')::boolean, false);
  v_shadow := greatest(0, coalesce((v_posture->>'shadowCharges')::integer, 0));

  v_status_effects := case when jsonb_typeof(v_metrics->'statusEffects') = 'array' then v_metrics->'statusEffects' else '[]'::jsonb end;
  if p_skill_id = 'arcane_bolt' then
    select exists (
      select 1 from jsonb_array_elements(v_status_effects) elem where elem->>'id' = 'arcane_overcharge'
    ) into v_has_overcharge;
  end if;

  v_level_scale := public.internal_level_scale(v_profile.level);
  v_skill_level_scale := public.internal_skill_level_scale(v_profile.level);
  v_skill_power_mult := public.internal_int_skill_power_mult(v_int, v_profile.hero_class);
  v_healer_heal_mult := case when v_profile.hero_class = 'healer' then 1.15 else 1.0 end;
  v_exhaust_mult := case when v_profile.hp <= 0 and not v_crit_guar and not v_has_overcharge then 0.7 else 1.0 end;
  v_vuln_mult := case when v_boss_vuln then 1.2 else 1.0 end;
  v_crit_chance := public.internal_crit_chance(v_profile.hero_class, v_str, v_per, v_shadow, (v_deck->>'critChancePct')::numeric);
  v_shadow_crit := (not v_crit_guar) and (random()::numeric < v_crit_chance);
  v_crit_mult := case
    when v_crit_guar then (case when v_profile.hero_class = 'warrior' then 1.9 else 1.75 end)
    when v_shadow_crit then (case when v_profile.hero_class = 'warrior' then 1.65 else 1.5 end)
    else 1.0
  end;

  v_hp := v_profile.hp;
  v_mp := v_profile.mp - v_mp_cost;
  v_gold := v_profile.gold;
  v_stable := coalesce(v_profile.stable, '{"eggs":0,"potions":0,"pets":{}}'::jsonb);

  v_con_mit := public.internal_con_mitigation(v_con);
  v_weak_mult := case when v_boss_weak then 0.75 else 1.0 end;
  v_guard_mult := case when v_guard > 0 then 0.5 else 1.0 end;
  v_shadow_mult := case when v_shadow > 0 then 0.6 else 1.0 end;
  v_deck_mit := greatest(0.7::numeric, 1.0 - (v_deck->>'staminaMitigationPct')::numeric / 100.0);

  case p_skill_id
    when 'improvised_strike' then
      v_boss_dmg := greatest(1, round(((8 + v_str * 0.6 + v_int * 0.3) * v_skill_level_scale * v_skill_power_mult * v_exhaust_mult * v_vuln_mult * v_crit_mult)::numeric)::integer);
      v_stam_loss := greatest(1, round((v_boss_attack * 0.85 * v_con_mit * (case when v_profile.hero_class = 'healer' then 0.85 else 1.0 end) * v_weak_mult * v_guard_mult * v_shadow_mult * 0.9 * v_deck_mit)::numeric)::integer);
      v_hp := greatest(0, v_hp - v_stam_loss);
      v_crit_guar := false;
    when 'quick_breath' then
      v_healed_hp := least(v_profile.max_hp - v_hp, round(((10 + v_con * 0.6) * v_skill_power_mult * v_healer_heal_mult)::numeric)::integer);
      v_hp := v_hp + v_healed_hp;
    when 'shield_bash' then
      v_boss_dmg := greatest(1, round(((12 + v_con * 1.05 + v_str * 0.45) * v_skill_level_scale * v_skill_power_mult * v_exhaust_mult * v_vuln_mult * v_crit_mult)::numeric)::integer);
      v_stam_loss := greatest(1, round((v_boss_attack * 0.85 * v_con_mit * (case when v_profile.hero_class = 'healer' then 0.85 else 1.0 end) * v_weak_mult * v_guard_mult * v_shadow_mult * 0.5 * v_deck_mit)::numeric)::integer);
      v_hp := greatest(0, v_hp - v_stam_loss);
      v_crit_guar := false;
    when 'guild_wall' then
      v_group_heal := least(240, greatest(1, round(((16 + v_con * 1.0) * v_healer_heal_mult * v_skill_power_mult)::numeric)::integer));
      v_healed_hp := least(v_profile.max_hp - v_hp, v_group_heal);
      v_hp := v_hp + v_healed_hp;
      v_assist := round(((45 + v_con * 0.6) * v_skill_level_scale * v_skill_power_mult)::numeric)::integer;
      v_gold_gain := 12; v_gold := v_gold + v_gold_gain;
    when 'defensive_stance' then
      v_guard := 3;
    when 'guild_bastion' then
      v_buff_bonus := greatest(8, round((v_con * 0.15)::numeric)::integer);
      v_next_buff_val := least(25, coalesce((v_buffs->>'con')::integer, 0) + v_buff_bonus);
      v_applied_buff_amt := v_next_buff_val - coalesce((v_buffs->>'con')::integer, 0);
      v_any_can_buff := v_applied_buff_amt > 0;
      if not v_any_can_buff and v_party.id is not null then
        select exists (
          select 1 from public.profiles
          where party_id = v_party.id and id <> v_uid and coalesce((buffs->>'con')::integer, 0) < 25
        ) into v_any_can_buff;
      end if;
      if not v_any_can_buff then raise exception 'BUFF_MAXED'; end if;
      v_buffs := jsonb_set(v_buffs, '{con}', to_jsonb(v_next_buff_val), true);
      v_applied_buff_key := 'con';
      if v_applied_buff_amt <= 0 then v_applied_buff_amt := v_buff_bonus; end if;
      v_assist := round((50 * v_skill_level_scale * v_skill_power_mult)::numeric)::integer;
      v_gold_gain := 12; v_gold := v_gold + v_gold_gain;
    when 'heavy_slash' then
      v_boss_dmg := greatest(1, round(((15 + v_str * 1.35 + v_con * 0.25) * v_skill_level_scale * v_skill_power_mult * v_exhaust_mult * v_vuln_mult * v_crit_mult)::numeric)::integer);
      v_stam_loss := greatest(1, round((v_boss_attack * 0.85 * v_con_mit * (case when v_profile.hero_class = 'healer' then 0.85 else 1.0 end) * v_weak_mult * v_guard_mult * v_shadow_mult * 1.0 * v_deck_mit)::numeric)::integer);
      v_hp := greatest(0, v_hp - v_stam_loss);
      v_crit_guar := false;
    when 'sure_strike' then
      v_crit_guar := true;
    when 'guard_break' then
      v_boss_dmg := greatest(1, round(((10 + v_str * 0.85) * v_skill_level_scale * v_skill_power_mult * v_exhaust_mult * v_vuln_mult * v_crit_mult)::numeric)::integer);
      v_stam_loss := greatest(1, round((v_boss_attack * 0.85 * v_con_mit * (case when v_profile.hero_class = 'healer' then 0.85 else 1.0 end) * v_weak_mult * v_guard_mult * v_shadow_mult * 1.0 * v_deck_mit)::numeric)::integer);
      v_hp := greatest(0, v_hp - v_stam_loss);
      v_crit_guar := false;
      v_already_vuln := v_boss_vuln;
      v_applied_vuln := true;
      if not v_already_vuln then
        v_assist := round((45 * v_skill_level_scale * v_skill_power_mult)::numeric)::integer;
        v_gold_gain := 12; v_gold := v_gold + v_gold_gain;
      end if;
    when 'war_cry' then
      v_buff_bonus := greatest(8, round((v_str * 0.15)::numeric)::integer);
      v_next_buff_val := least(25, coalesce((v_buffs->>'str')::integer, 0) + v_buff_bonus);
      v_applied_buff_amt := v_next_buff_val - coalesce((v_buffs->>'str')::integer, 0);
      v_any_can_buff := v_applied_buff_amt > 0;
      if not v_any_can_buff and v_party.id is not null then
        select exists (
          select 1 from public.profiles
          where party_id = v_party.id and id <> v_uid and coalesce((buffs->>'str')::integer, 0) < 25
        ) into v_any_can_buff;
      end if;
      if not v_any_can_buff then raise exception 'BUFF_MAXED'; end if;
      v_buffs := jsonb_set(v_buffs, '{str}', to_jsonb(v_next_buff_val), true);
      v_applied_buff_key := 'str';
      if v_applied_buff_amt <= 0 then v_applied_buff_amt := v_buff_bonus; end if;
      v_assist := round((50 * v_skill_level_scale * v_skill_power_mult)::numeric)::integer;
      v_gold_gain := 12; v_gold := v_gold + v_gold_gain;
    when 'agile_dash' then
      v_boss_dmg := greatest(1, round(((12 + v_per * 1.2 + v_str * 0.25) * v_skill_level_scale * v_skill_power_mult * v_exhaust_mult * v_vuln_mult * v_crit_mult)::numeric)::integer);
      v_dodged := random() < 0.5;
      if not v_dodged then
        v_stam_loss := greatest(1, round((v_boss_attack * 0.85 * v_con_mit * (case when v_profile.hero_class = 'healer' then 0.85 else 1.0 end) * v_weak_mult * v_guard_mult * v_shadow_mult * 1.0 * v_deck_mit)::numeric)::integer);
        v_hp := greatest(0, v_hp - v_stam_loss);
      end if;
      v_crit_guar := false;
    when 'opportunist_loot' then
      v_loot_lv_mult := 1.0 + least(0.6::numeric, greatest(0, v_profile.level - 1)::numeric * 0.015);
      v_gold_gain := least(80, greatest(1, round(((14 + v_per * 0.75) * v_loot_lv_mult * v_skill_power_mult * v_exhaust_mult)::numeric)::integer));
      v_gold := v_gold + v_gold_gain;
      v_assist := round((25 * v_skill_level_scale * v_skill_power_mult)::numeric)::integer;
      v_drop_roll := public.internal_drop_chance(v_per, (v_deck->>'dropChancePct')::numeric);
      if random()::numeric <= v_drop_roll then
        if random() < 0.5 then
          v_drop_label := 'Ovo';
          v_stable := jsonb_set(v_stable, '{eggs}', to_jsonb(coalesce((v_stable->>'eggs')::integer, 0) + 1), true);
        else
          v_drop_label := 'Poção de Chocar';
          v_stable := jsonb_set(v_stable, '{potions}', to_jsonb(coalesce((v_stable->>'potions')::integer, 0) + 1), true);
        end if;
      end if;
    when 'shadow_steps' then
      v_shadow := 3;
    when 'mark_prey' then
      v_buff_bonus := greatest(8, round((v_per * 0.15)::numeric)::integer);
      v_next_buff_val := least(25, coalesce((v_buffs->>'per')::integer, 0) + v_buff_bonus);
      v_applied_buff_amt := v_next_buff_val - coalesce((v_buffs->>'per')::integer, 0);
      v_any_can_buff := v_applied_buff_amt > 0;
      if not v_any_can_buff and v_party.id is not null then
        select exists (
          select 1 from public.profiles
          where party_id = v_party.id and id <> v_uid and coalesce((buffs->>'per')::integer, 0) < 25
        ) into v_any_can_buff;
      end if;
      if not v_any_can_buff then raise exception 'BUFF_MAXED'; end if;
      v_buffs := jsonb_set(v_buffs, '{per}', to_jsonb(v_next_buff_val), true);
      v_applied_buff_key := 'per';
      if v_applied_buff_amt <= 0 then v_applied_buff_amt := v_buff_bonus; end if;
      v_assist := round((50 * v_skill_level_scale * v_skill_power_mult)::numeric)::integer;
      v_gold_gain := 15; v_gold := v_gold + v_gold_gain;
    when 'arcane_bolt' then
      v_boss_dmg := greatest(1, round(((14 + v_int * 1.25 + v_per * 0.2) * v_skill_level_scale * v_skill_power_mult * (case when v_has_overcharge then 1.35 else 1.0 end) * v_exhaust_mult * v_vuln_mult * v_crit_mult)::numeric)::integer);
      v_stam_loss := greatest(1, round((v_boss_attack * 0.85 * v_con_mit * (case when v_profile.hero_class = 'healer' then 0.85 else 1.0 end) * v_weak_mult * v_guard_mult * v_shadow_mult * 0.9 * v_deck_mit)::numeric)::integer);
      v_hp := greatest(0, v_hp - v_stam_loss);
      v_crit_guar := false;
      if v_has_overcharge then
        select coalesce(jsonb_agg(elem), '[]'::jsonb) into v_status_effects
        from jsonb_array_elements(v_status_effects) elem
        where elem->>'id' <> 'arcane_overcharge';
        v_metrics := jsonb_set(v_metrics, '{statusEffects}', v_status_effects, true);
      end if;
    when 'arcane_overcharge' then
      select coalesce(jsonb_agg(elem), '[]'::jsonb) into v_status_effects
      from jsonb_array_elements(v_status_effects) elem
      where elem->>'id' <> 'arcane_overcharge';
      v_status_effects := v_status_effects || jsonb_build_array(
        jsonb_build_object('id', 'arcane_overcharge', 'stacks', 1, 'value', public.internal_arcane_overcharge_pct(v_int), 'expiresOn', 'consumed')
      );
      v_metrics := jsonb_set(v_metrics, '{statusEffects}', v_status_effects, true);
    when 'ethereal_wave' then
      v_group_mana := least(18, greatest(8, round((10 + v_int * 0.1)::numeric)::integer));
      v_assist := round(((50 + v_int * 0.4) * v_skill_level_scale * v_skill_power_mult)::numeric)::integer;
      v_gold_gain := 10; v_gold := v_gold + v_gold_gain;
    when 'curse_weakness' then
      v_applied_weak := true;
      v_assist := round((55 * v_skill_level_scale * v_skill_power_mult)::numeric)::integer;
      v_gold_gain := 12; v_gold := v_gold + v_gold_gain;
  end case;

  if v_boss_dmg > 0 then
    v_boss_dmg := greatest(1, round((v_boss_dmg * (1.0 + ((v_deck->>'skillDamagePct')::numeric + (v_deck->>'bossDamagePct')::numeric) / 100.0))::numeric)::integer);
    v_shadow := greatest(0, v_shadow - 1);
  end if;
  if v_stam_loss > 0 then
    v_guard := greatest(0, v_guard - 1);
  end if;
  if v_assist > 0 and coalesce((v_deck->>'assistPct')::numeric, 0) > 0 then
    v_assist := round((v_assist * (1.0 + (v_deck->>'assistPct')::numeric / 100.0))::numeric)::integer;
  end if;

  if v_daily_limit is not null then
    v_counts := jsonb_set(v_counts, ARRAY[p_skill_id], to_jsonb(v_used + 1), true);
    v_metrics := jsonb_set(v_metrics, '{dailySkillCasts}', jsonb_build_object('dayKey', v_today_key, 'counts', v_counts), true);
  end if;
  if v_gold_gain > 0 then
    v_metrics := jsonb_set(v_metrics, '{totalGoldEarned}', to_jsonb(coalesce((v_metrics->>'totalGoldEarned')::integer, 0) + v_gold_gain), true);
  end if;
  v_metrics := jsonb_set(v_metrics, '{postureState}', jsonb_build_object('guardCharges', v_guard, 'critGuarantee', v_crit_guar, 'shadowCharges', v_shadow), true);

  if v_party.id is not null and v_boss_dmg > 0 then
    v_metrics := jsonb_set(v_metrics, '{totalBossDamage}', to_jsonb(coalesce((v_metrics->>'totalBossDamage')::integer, 0) + v_boss_dmg), true);
  end if;
  if v_party.id is not null and (v_boss_dmg > 0 or v_assist > 0) then
    v_prev_inst_id := coalesce(v_metrics->>'currentBossInstanceId', '');
    v_metrics := jsonb_set(v_metrics, '{currentBossStage}', to_jsonb(v_party.boss_stage), true);
    v_metrics := jsonb_set(v_metrics, '{currentBossInstanceId}', to_jsonb(v_party.boss_instance_id::text), true);
    v_metrics := jsonb_set(v_metrics, '{currentBossDamage}', to_jsonb(
      (case when v_prev_inst_id = v_party.boss_instance_id::text then coalesce((v_metrics->>'currentBossDamage')::integer, 0) else 0 end) + v_boss_dmg
    ), true);
    v_metrics := jsonb_set(v_metrics, '{currentBossAssist}', to_jsonb(
      (case when v_prev_inst_id = v_party.boss_instance_id::text then coalesce((v_metrics->>'currentBossAssist')::integer, 0) else 0 end) + v_assist
    ), true);
  end if;

  update public.profiles
  set hp = v_hp, mp = v_mp, gold = v_gold, buffs = v_buffs, stable = v_stable, metrics = v_metrics
  where id = v_uid
  returning * into v_profile;

  -- Aplica efeitos coletivos DIRETAMENTE no servidor nos aliados da guilda e no Boss!
  if v_party.id is not null then
    if v_group_heal > 0 then
      update public.profiles
      set hp = least(max_hp, hp + v_group_heal)
      where party_id = v_party.id and id <> v_uid;
      v_log_msg := '🤝 ' || v_profile.username || ' lançou ' || v_skill_name || ' (+' || v_group_heal || ' STA para toda a KTZ)!';
    elsif v_group_mana > 0 then
      update public.profiles
      set mp = least(max_mp, mp + v_group_mana)
      where party_id = v_party.id and id <> v_uid;
      v_log_msg := '🤝 ' || v_profile.username || ' lançou ' || v_skill_name || ' (+' || v_group_mana || ' MP para toda a KTZ)!';
    elsif v_applied_buff_key is not null then
      update public.profiles
      set buffs = jsonb_set(
        coalesce(buffs, '{"str":0,"int":0,"con":0,"per":0}'::jsonb),
        ARRAY[v_applied_buff_key],
        to_jsonb(least(25, coalesce((buffs->>v_applied_buff_key)::integer, 0) + v_buff_bonus)),
        true
      )
      where party_id = v_party.id and id <> v_uid;
      v_log_msg := '🤝 ' || v_profile.username || ' lançou ' || v_skill_name || ' (+' || v_applied_buff_amt || ' ' || upper(v_applied_buff_key) || ' para toda a KTZ)!';
    elsif v_applied_vuln and not v_already_vuln then
      update public.parties set boss_vulnerable = true where id = v_party.id returning * into v_party;
      v_log_msg := '🤝 ' || v_profile.username || ' usou ' || v_skill_name || ' (Boss Vulnerável: +20% dano para toda a KTZ)!';
    elsif v_applied_weak then
      update public.parties set boss_weakened = true where id = v_party.id returning * into v_party;
      v_log_msg := '🤝 ' || v_profile.username || ' lançou ' || v_skill_name || ' (Boss Enfraquecido: -25% ataque para toda a KTZ)!';
    else
      v_log_msg := '✨ ' || v_profile.username || ' usou ' || v_skill_name || '.';
    end if;

    insert into public.party_messages (party_id, user_id, username, kind, content)
    values (v_party.id, v_uid, 'Sistema', 'system', v_log_msg);

    if v_drop_label is not null then
      insert into public.party_messages (party_id, user_id, username, kind, content)
      values (v_party.id, v_uid, 'Sistema', 'system', '🎁 ' || v_profile.username || ' encontrou ' || v_drop_label || ' usando ' || v_skill_name || '!');
    end if;

    if v_boss_dmg > 0 or v_assist > 0 then
      v_boss_res := public.internal_apply_boss_damage(v_party.id, v_uid, v_profile.username, v_boss_dmg, v_assist, v_skill_name);
      if coalesce((v_boss_res->>'defeated')::boolean, false) then
        select array_agg(val::uuid) into v_defeated_ids from jsonb_array_elements_text(v_boss_res->'defeatIds') val;
        v_claim_res := public.internal_claim_boss_defeats_for_user(v_uid, v_defeated_ids, true);
        select * into v_profile from public.profiles where id = v_uid;
      end if;
    end if;

    select * into v_party from public.parties where id = v_party.id;
  end if;

  return jsonb_build_object(
    'profile', to_jsonb(v_profile),
    'party', to_jsonb(v_party),
    'result', jsonb_build_object(
      'skillName', v_skill_name,
      'bossDamage', v_boss_dmg,
      'assistPoints', v_assist,
      'healedHp', v_healed_hp,
      'gainedGold', v_gold_gain,
      'staminaLost', v_stam_loss,
      'dodged', v_dodged,
      'groupHealAmount', v_group_heal,
      'groupManaAmount', v_group_mana,
      'groupBuffStat', v_applied_buff_key,
      'groupBuffAmount', v_applied_buff_amt,
      'appliedBossVulnerable', (v_applied_vuln and not v_already_vuln),
      'appliedBossWeakened', v_applied_weak,
      'dropLabel', v_drop_label,
      'bossDefeated', coalesce((v_boss_res->>'defeated')::boolean, false),
      'bossName', coalesce(v_boss_res->>'defeatedBossName', v_party.boss_name, ''),
      'nextBossName', v_party.boss_name,
      'leveledUp', coalesce((v_claim_res->>'leveledUp')::boolean, false),
      'nextLevel', v_profile.level
    )
  );
end;
$$;

revoke all on function public.cast_class_skill(text) from public;
grant execute on function public.cast_class_skill(text) to authenticated;

create or replace function public.claim_daily_checkin()
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_uid uuid := auth.uid();
  v_profile public.profiles%rowtype;
  v_now timestamptz := now();
  v_today_date date := (v_now at time zone 'America/Sao_Paulo')::date;
  v_today_key text := to_char(v_today_date, 'YYYY-MM-DD');
  v_yesterday_key text := to_char(v_today_date - 1, 'YYYY-MM-DD');
  v_metrics jsonb;
  v_checkin jsonb;
  v_last_key text;
  v_streak integer;
  v_next_streak integer;
  v_mult numeric;
  v_gold integer;
  v_sta_restore integer;
  v_mp_restore integer;
  v_cycle_day integer;
  v_extra_eggs integer := 0;
  v_extra_potions integer := 0;
  v_armoire_label text := '';
  v_armoire jsonb;
  v_inv jsonb;
  v_stable jsonb;
  v_party_id uuid;
begin
  if v_uid is null then raise exception 'UNAUTHENTICATED'; end if;
  perform set_config('habitquest.trusted_rpc', 'on', true);

  select * into v_profile from public.profiles where id = v_uid for update;
  if not found then raise exception 'PROFILE_NOT_FOUND'; end if;

  v_metrics := coalesce(v_profile.metrics, '{}'::jsonb);
  v_checkin := coalesce(v_metrics->'checkin', '{"lastClaimDayKey":null,"streak":0,"bestStreak":0,"totalCheckIns":0}'::jsonb);
  v_last_key := v_checkin->>'lastClaimDayKey';

  if v_last_key = v_today_key then
    raise exception 'CHECKIN_ALREADY_CLAIMED: Check-in de hoje já realizado!';
  end if;

  v_streak := coalesce((v_checkin->>'streak')::integer, 0);
  if v_last_key = v_yesterday_key then
    v_next_streak := greatest(1, v_streak) + 1;
  else
    v_next_streak := 1;
  end if;

  v_mult := 1.0 + least(6, v_next_streak - 1) * 0.1;
  v_gold := round(((15 + greatest(1, v_profile.level) * 3) * v_mult)::numeric)::integer;
  v_sta_restore := greatest(6, round((v_profile.max_hp * 0.2)::numeric)::integer);
  v_mp_restore := 15;
  v_cycle_day := ((v_next_streak - 1) % 7) + 1;

  v_inv := case when jsonb_typeof(v_profile.inventory) = 'array' then v_profile.inventory else '[]'::jsonb end;
  v_stable := coalesce(v_profile.stable, '{"eggs":0,"potions":0,"pets":{}}'::jsonb);

  if v_cycle_day = 3 then
    if random() < 0.5 then v_extra_eggs := 1; else v_extra_potions := 1; end if;
  elsif v_cycle_day = 5 then
    v_extra_eggs := 1; v_extra_potions := 1;
  elsif v_cycle_day = 7 then
    v_armoire := public.internal_roll_armoire(v_inv);
    v_armoire_label := v_armoire->>'label';
    if (v_armoire->>'kind') = 'equipment' then
      if not (v_inv ? (v_armoire->'item'->>'id')) then
        v_inv := v_inv || jsonb_build_array(v_armoire->'item'->>'id');
      end if;
    else
      v_extra_eggs := coalesce((v_armoire->>'eggs')::integer, 0);
      v_extra_potions := coalesce((v_armoire->>'potions')::integer, 0);
    end if;
  end if;

  if v_extra_eggs > 0 or v_extra_potions > 0 then
    v_stable := jsonb_set(v_stable, '{eggs}', to_jsonb(coalesce((v_stable->>'eggs')::integer, 0) + v_extra_eggs), true);
    v_stable := jsonb_set(v_stable, '{potions}', to_jsonb(coalesce((v_stable->>'potions')::integer, 0) + v_extra_potions), true);
  end if;

  v_metrics := jsonb_set(v_metrics, '{totalGoldEarned}', to_jsonb(coalesce((v_metrics->>'totalGoldEarned')::integer, 0) + v_gold), true);
  v_metrics := jsonb_set(v_metrics, '{checkin}', jsonb_build_object(
    'lastClaimDayKey', v_today_key,
    'streak', v_next_streak,
    'bestStreak', greatest(coalesce((v_checkin->>'bestStreak')::integer, v_streak), v_next_streak),
    'totalCheckIns', coalesce((v_checkin->>'totalCheckIns')::integer, 0) + 1
  ), true);

  update public.profiles
  set
    gold = gold + v_gold,
    hp = least(max_hp, hp + v_sta_restore),
    mp = least(max_mp, mp + v_mp_restore),
    inventory = v_inv,
    stable = v_stable,
    metrics = v_metrics
  where id = v_uid
  returning * into v_profile;

  if v_profile.party_id is not null then
    insert into public.party_messages (party_id, user_id, username, kind, content)
    values (
      v_profile.party_id,
      v_uid,
      'Sistema',
      'system',
      '📅 ' || v_profile.username || ' fez Check-in Diário (' || v_next_streak || 'd): +' || v_gold || ' GP, +' || v_sta_restore || ' STA, +' || v_mp_restore || ' MP' ||
      case when v_extra_eggs > 0 then ' · +' || v_extra_eggs || ' Ovo' else '' end ||
      case when v_extra_potions > 0 then ' · +' || v_extra_potions || ' Poção' else '' end ||
      case when v_armoire_label <> '' then ' · 🎁 ' || v_armoire_label else '' end || '!'
    );
  end if;

  return jsonb_build_object(
    'profile', to_jsonb(v_profile),
    'result', jsonb_build_object(
      'streak', v_next_streak,
      'gold', v_gold,
      'staRestore', v_sta_restore,
      'mpRestore', v_mp_restore,
      'extraEggs', v_extra_eggs,
      'extraPotions', v_extra_potions,
      'armoireLabel', v_armoire_label
    )
  );
end;
$$;

revoke all on function public.claim_daily_checkin() from public;
grant execute on function public.claim_daily_checkin() to authenticated;

create or replace function public.sync_quests_period()
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_uid uuid := auth.uid();
  v_profile public.profiles%rowtype;
  v_nov_grant boolean := false;
  v_synced jsonb;
  v_metrics jsonb;
begin
  if v_uid is null then raise exception 'UNAUTHENTICATED'; end if;
  perform set_config('habitquest.trusted_rpc', 'on', true);

  select * into v_profile from public.profiles where id = v_uid for update;
  if not found then raise exception 'PROFILE_NOT_FOUND'; end if;

  select coalesce(nov2026_workout_grant, false) into v_nov_grant from public.player_grants where user_id = v_uid;
  v_metrics := coalesce(v_profile.metrics, '{}'::jsonb);
  v_synced := public.internal_sync_quests_json(v_metrics->'quests', v_profile.study_entries, v_profile.workout_entries, coalesce(v_nov_grant, false), now());

  if v_synced is distinct from (v_metrics->'quests') then
    v_metrics := jsonb_set(v_metrics, '{quests}', v_synced, true);
    update public.profiles set metrics = v_metrics where id = v_uid returning * into v_profile;
  end if;

  return jsonb_build_object('profile', to_jsonb(v_profile));
end;
$$;

revoke all on function public.sync_quests_period() from public;
grant execute on function public.sync_quests_period() to authenticated;

create or replace function public.claim_quest_reward(p_quest_id text, p_cycle text)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_uid uuid := auth.uid();
  v_profile public.profiles%rowtype;
  v_now timestamptz := now();
  v_day_key text := public.internal_br_day_key(v_now);
  v_week_key text := public.internal_br_week_key(v_now);
  v_month_key text := public.internal_br_month_key(v_now);
  v_nov_grant boolean := false;
  v_metrics jsonb;
  v_quests jsonb;
  v_item jsonb;
  v_ts timestamptz;
  v_d_min integer := 0; v_d_q integer := 0; v_d_km numeric := 0; v_d_wk integer := 0;
  v_w_min integer := 0; v_w_q integer := 0; v_w_km numeric := 0; v_w_wk integer := 0;
  v_m_min integer := 0; v_m_q integer := 0; v_m_km numeric := 0; v_m_wk integer := 0;
  v_cur_val numeric := 0;
  v_target numeric;
  v_base_xp integer;
  v_gold integer;
  v_title text;
  v_eggs integer := 0;
  v_potions integer := 0;
  v_scaled_xp integer;
  v_attrs jsonb;
  v_res jsonb;
  v_inv jsonb;
  v_stable jsonb;
  v_weekly_gear jsonb := null;
  v_claimed_arr jsonb;
  v_claimed_field text;
begin
  if v_uid is null then raise exception 'UNAUTHENTICATED'; end if;
  perform set_config('habitquest.trusted_rpc', 'on', true);

  if p_cycle not in ('daily', 'weekly', 'monthly') then raise exception 'INVALID_CYCLE'; end if;

  select * into v_profile from public.profiles where id = v_uid for update;
  if not found then raise exception 'PROFILE_NOT_FOUND'; end if;

  select coalesce(nov2026_workout_grant, false) into v_nov_grant from public.player_grants where user_id = v_uid;
  v_metrics := coalesce(v_profile.metrics, '{}'::jsonb);
  v_quests := public.internal_sync_quests_json(v_metrics->'quests', v_profile.study_entries, v_profile.workout_entries, coalesce(v_nov_grant, false), v_now);

  -- Verifica se quest pertence ao ciclo sorteado e ainda nao foi resgatada
  if p_cycle = 'daily' then
    if not (coalesce(v_quests->'dailyQuestIds', '[]'::jsonb) ? p_quest_id) then raise exception 'QUEST_NOT_ACTIVE'; end if;
    v_claimed_field := 'dailyClaimedIds';
  elsif p_cycle = 'weekly' then
    if not (coalesce(v_quests->'weeklyQuestIds', '[]'::jsonb) ? p_quest_id) then raise exception 'QUEST_NOT_ACTIVE'; end if;
    v_claimed_field := 'weeklyClaimedIds';
  else
    v_claimed_field := 'monthlyClaimedIds';
  end if;

  v_claimed_arr := coalesce(v_quests->v_claimed_field, '[]'::jsonb);
  if v_claimed_arr ? p_quest_id then
    raise exception 'QUEST_ALREADY_CLAIMED';
  end if;

  -- Calcula totais do periodo no servidor
  if jsonb_typeof(v_profile.study_entries) = 'array' then
    for v_item in select jsonb_array_elements(v_profile.study_entries)
    loop
      v_ts := public.internal_safe_timestamptz(v_item->>'loggedAt');
      if v_ts is null then continue; end if;
      if public.internal_br_day_key(v_ts) = v_day_key then
        v_d_min := v_d_min + greatest(0, coalesce((v_item->>'minutes')::integer, 0));
        if coalesce((v_item->>'didQuestions')::boolean, false) then v_d_q := v_d_q + greatest(0, coalesce((v_item->>'questionsDone')::integer, 0)); end if;
      end if;
      if public.internal_br_week_key(v_ts) = v_week_key then
        v_w_min := v_w_min + greatest(0, coalesce((v_item->>'minutes')::integer, 0));
        if coalesce((v_item->>'didQuestions')::boolean, false) then v_w_q := v_w_q + greatest(0, coalesce((v_item->>'questionsDone')::integer, 0)); end if;
      end if;
      if public.internal_br_month_key(v_ts) = v_month_key then
        v_m_min := v_m_min + greatest(0, coalesce((v_item->>'minutes')::integer, 0));
        if coalesce((v_item->>'didQuestions')::boolean, false) then v_m_q := v_m_q + greatest(0, coalesce((v_item->>'questionsDone')::integer, 0)); end if;
      end if;
    end loop;
  end if;

  if jsonb_typeof(v_profile.workout_entries) = 'array' then
    for v_item in select jsonb_array_elements(v_profile.workout_entries)
    loop
      v_ts := public.internal_safe_timestamptz(v_item->>'loggedAt');
      if v_ts is null then continue; end if;
      if public.internal_br_day_key(v_ts) = v_day_key then
        v_d_km := v_d_km + public.internal_cardio_km_eq(v_item);
        if coalesce((v_item->>'musculacao')::boolean, false) then v_d_wk := v_d_wk + 1; end if;
      end if;
      if public.internal_br_week_key(v_ts) = v_week_key then
        v_w_km := v_w_km + public.internal_cardio_km_eq(v_item);
        if coalesce((v_item->>'musculacao')::boolean, false) then v_w_wk := v_w_wk + 1; end if;
      end if;
      if public.internal_br_month_key(v_ts) = v_month_key then
        v_m_km := v_m_km + public.internal_cardio_km_eq(v_item);
        if coalesce((v_item->>'musculacao')::boolean, false) then v_m_wk := v_m_wk + 1; end if;
      end if;
    end loop;
  end if;

  if v_month_key = '2026-11' and coalesce(v_nov_grant, false) then
    v_m_wk := greatest(v_m_wk, 12);
  end if;

  case p_quest_id
    when 'daily_study_hours' then if p_cycle <> 'daily' then raise exception 'MISMATCH'; end if; v_cur_val := v_d_min; v_target := 180; v_base_xp := 80; v_gold := 45; v_title := 'Ritmo de Estudos: Horas Líquidas';
    when 'daily_questions' then if p_cycle <> 'daily' then raise exception 'MISMATCH'; end if; v_cur_val := v_d_q; v_target := 50; v_base_xp := 80; v_gold := 45; v_title := 'Bateria Diária de Questões';
    when 'daily_run_km' then if p_cycle <> 'daily' then raise exception 'MISMATCH'; end if; v_cur_val := round(v_d_km::numeric, 2); v_target := 3; v_base_xp := 80; v_gold := 45; v_title := 'Fôlego do Dia: Cárdio';
    when 'daily_workout' then if p_cycle <> 'daily' then raise exception 'MISMATCH'; end if; v_cur_val := v_d_wk; v_target := 1; v_base_xp := 80; v_gold := 45; v_title := 'Treinamento Muscular (Diária)';
    when 'weekly_study_hours' then if p_cycle <> 'weekly' then raise exception 'MISMATCH'; end if; v_cur_val := v_w_min; v_target := 1200; v_base_xp := 250; v_gold := 180; v_title := 'Carga Horária Consistente (Semanal)';
    when 'weekly_questions' then if p_cycle <> 'weekly' then raise exception 'MISMATCH'; end if; v_cur_val := v_w_q; v_target := 300; v_base_xp := 250; v_gold := 180; v_title := 'Maratona de Questões (Semanal)';
    when 'weekly_run_km' then if p_cycle <> 'weekly' then raise exception 'MISMATCH'; end if; v_cur_val := round(v_w_km::numeric, 2); v_target := 15; v_base_xp := 250; v_gold := 180; v_title := 'Resistência no Cárdio (Semanal)';
    when 'weekly_workout' then if p_cycle <> 'weekly' then raise exception 'MISMATCH'; end if; v_cur_val := v_w_wk; v_target := 3; v_base_xp := 250; v_gold := 180; v_title := 'Treinamento Muscular (Semanal)';
    when 'monthly_study_hours' then if p_cycle <> 'monthly' then raise exception 'MISMATCH'; end if; v_cur_val := v_m_min; v_target := 4800; v_base_xp := 600; v_gold := 500; v_title := 'Base Teórica Sólida (Mensal)';
    when 'monthly_questions' then if p_cycle <> 'monthly' then raise exception 'MISMATCH'; end if; v_cur_val := v_m_q; v_target := 1200; v_base_xp := 600; v_gold := 500; v_title := 'Domínio das Questões (Mensal)';
    when 'monthly_run_km' then if p_cycle <> 'monthly' then raise exception 'MISMATCH'; end if; v_cur_val := round(v_m_km::numeric, 2); v_target := 60; v_base_xp := 600; v_gold := 500; v_title := 'Resistência Aeróbica (Mensal)';
    when 'monthly_workout' then if p_cycle <> 'monthly' then raise exception 'MISMATCH'; end if; v_cur_val := v_m_wk; v_target := 12; v_base_xp := 600; v_gold := 500; v_title := 'Treinamento Muscular (Mensal)';
    else raise exception 'UNKNOWN_QUEST';
  end case;

  if v_cur_val < v_target then
    raise exception 'QUEST_NOT_COMPLETED';
  end if;

  if p_cycle = 'daily' and random() < 0.25 then
    if random() < 0.5 then v_eggs := 1; else v_potions := 1; end if;
  elsif p_cycle = 'weekly' then
    if random() < 0.5 then v_eggs := 1; else v_potions := 1; end if;
  elsif p_cycle = 'monthly' then
    v_eggs := 1; v_potions := 1;
  end if;

  v_scaled_xp := greatest(1, round((v_base_xp * public.internal_quest_scale(v_profile.level))::numeric)::integer);
  v_attrs := public.internal_total_attributes(v_profile.hero_class, v_profile.equipped, v_profile.allocated_stats, v_profile.buffs, v_metrics);
  v_res := public.internal_grant_xp_and_resources(
    v_profile.level, v_profile.xp, v_profile.hp, v_profile.max_hp, v_profile.mp, v_profile.max_mp,
    v_profile.gold, v_profile.buffs, (v_attrs->>'int')::integer,
    v_scaled_xp, v_gold, false, false, false
  );

  v_inv := case when jsonb_typeof(v_profile.inventory) = 'array' then v_profile.inventory else '[]'::jsonb end;
  v_stable := coalesce(v_profile.stable, '{"eggs":0,"potions":0,"pets":{}}'::jsonb);
  if v_eggs > 0 or v_potions > 0 then
    v_stable := jsonb_set(v_stable, '{eggs}', to_jsonb(coalesce((v_stable->>'eggs')::integer, 0) + v_eggs), true);
    v_stable := jsonb_set(v_stable, '{potions}', to_jsonb(coalesce((v_stable->>'potions')::integer, 0) + v_potions), true);
  end if;

  if p_cycle = 'weekly' and random() <= 0.15 then
    v_weekly_gear := public.internal_roll_gear(v_inv, '{"rare":75,"epic":22,"legendary":3}'::jsonb);
    if v_weekly_gear is not null and not (v_inv ? (v_weekly_gear->>'id')) then
      v_inv := v_inv || jsonb_build_array(v_weekly_gear->>'id');
    end if;
  end if;

  v_quests := jsonb_set(v_quests, ARRAY[v_claimed_field], v_claimed_arr || jsonb_build_array(p_quest_id), true);
  v_quests := jsonb_set(v_quests, '{totalQuestsCompleted}', to_jsonb(coalesce((v_quests->>'totalQuestsCompleted')::integer, 0) + 1), true);
  v_metrics := jsonb_set(v_metrics, '{quests}', v_quests, true);
  v_metrics := jsonb_set(v_metrics, '{totalGoldEarned}', to_jsonb(coalesce((v_metrics->>'totalGoldEarned')::integer, 0) + v_gold), true);
  v_metrics := jsonb_set(v_metrics, '{peakLevel}', to_jsonb(greatest(coalesce((v_metrics->>'peakLevel')::integer, 1), (v_res->>'level')::integer)), true);

  update public.profiles
  set
    level = (v_res->>'level')::integer,
    xp = (v_res->>'xp')::integer,
    xp_to_next = (v_res->>'xp_to_next')::integer,
    hp = (v_res->>'hp')::integer,
    max_hp = (v_res->>'max_hp')::integer,
    mp = (v_res->>'mp')::integer,
    max_mp = (v_res->>'max_mp')::integer,
    gold = (v_res->>'gold')::integer,
    inventory = v_inv,
    stable = v_stable,
    metrics = v_metrics
  where id = v_uid
  returning * into v_profile;

  if v_profile.party_id is not null then
    insert into public.party_messages (party_id, user_id, username, kind, content)
    values (
      v_profile.party_id, v_uid, 'Sistema', 'system',
      '🎯 ' || v_profile.username || ' concluiu a missão "' || v_title || '": +' || v_scaled_xp || ' XP, +' || v_gold || ' GP' ||
      case when v_eggs > 0 then ' · +' || v_eggs || ' Ovo' else '' end ||
      case when v_potions > 0 then ' · +' || v_potions || ' Poção' else '' end ||
      case when v_weekly_gear is not null then ' · 🎁 ' || (v_weekly_gear->>'label') else '' end || '!'
    );
  end if;

  return jsonb_build_object(
    'profile', to_jsonb(v_profile),
    'result', jsonb_build_object(
      'xp', v_scaled_xp, 'gold', v_gold, 'eggs', v_eggs, 'potions', v_potions,
      'gearLabel', coalesce(v_weekly_gear->>'label', null)
    )
  );
end;
$$;

revoke all on function public.claim_quest_reward(text, text) from public;
grant execute on function public.claim_quest_reward(text, text) to authenticated;

create or replace function public.open_monthly_chest(p_mode text, p_month_key text default null)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_uid uuid := auth.uid();
  v_profile public.profiles%rowtype;
  v_now timestamptz := now();
  v_nov_grant boolean := false;
  v_metrics jsonb;
  v_quests jsonb;
  v_tier integer;
  v_spec_name text;
  v_spec_xp integer;
  v_spec_gold integer;
  v_spec_eggs integer;
  v_spec_potions integer;
  v_weights jsonb;
  v_totals jsonb;
  v_chests jsonb;
  v_new_chests jsonb := '[]'::jsonb;
  v_c jsonb;
  v_found_chest jsonb := null;
  v_scaled_xp integer;
  v_attrs jsonb;
  v_res jsonb;
  v_inv jsonb;
  v_stable jsonb;
  v_gear jsonb;
begin
  if v_uid is null then raise exception 'UNAUTHENTICATED'; end if;
  perform set_config('habitquest.trusted_rpc', 'on', true);

  select * into v_profile from public.profiles where id = v_uid for update;
  if not found then raise exception 'PROFILE_NOT_FOUND'; end if;

  select coalesce(nov2026_workout_grant, false) into v_nov_grant from public.player_grants where user_id = v_uid;
  v_metrics := coalesce(v_profile.metrics, '{}'::jsonb);
  v_quests := public.internal_sync_quests_json(v_metrics->'quests', v_profile.study_entries, v_profile.workout_entries, coalesce(v_nov_grant, false), v_now);

  if p_mode = 'current' then
    if coalesce((v_quests->>'monthlyBonusClaimed')::boolean, false) then
      raise exception 'MONTHLY_BONUS_ALREADY_CLAIMED';
    end if;
    v_totals := public.internal_compute_month_totals(v_quests->>'monthlyKey', v_profile.study_entries, v_profile.workout_entries, coalesce(v_nov_grant, false));
    if coalesce((v_totals->>'studyMinutes')::integer, 0) < 4800
       or coalesce((v_totals->>'questionsDone')::integer, 0) < 1200
       or coalesce((v_totals->>'runKm')::numeric, 0) < 60
       or coalesce((v_totals->>'workoutsCount')::integer, 0) < 12 then
      raise exception 'MONTHLY_GOALS_INCOMPLETE';
    end if;
    v_tier := 4;
    v_quests := jsonb_set(v_quests, '{monthlyBonusClaimed}', 'true'::jsonb, true);
  elsif p_mode = 'pending' then
    v_chests := coalesce(v_quests->'pendingMonthlyChests', '[]'::jsonb);
    for v_c in select jsonb_array_elements(v_chests)
    loop
      if v_found_chest is null and (p_month_key is null or (v_c->>'monthKey') = p_month_key) then
        v_found_chest := v_c;
      else
        v_new_chests := v_new_chests || jsonb_build_array(v_c);
      end if;
    end loop;
    if v_found_chest is null then
      raise exception 'NO_PENDING_CHEST';
    end if;
    v_tier := least(4, greatest(1, coalesce((v_found_chest->>'tier')::integer, 1)));
    v_quests := jsonb_set(v_quests, '{pendingMonthlyChests}', v_new_chests, true);
    v_quests := jsonb_set(v_quests, '{pendingMonthlyChest}', 'null'::jsonb, true);
  else
    raise exception 'INVALID_CHEST_MODE';
  end if;

  case v_tier
    when 1 then v_spec_name := 'Baú Incomum'; v_spec_xp := 250; v_spec_gold := 220; v_spec_eggs := 1; v_spec_potions := 1; v_weights := '{"uncommon":65,"rare":35}'::jsonb;
    when 2 then v_spec_name := 'Baú Raro'; v_spec_xp := 400; v_spec_gold := 350; v_spec_eggs := 2; v_spec_potions := 2; v_weights := '{"rare":65,"epic":30,"legendary":5}'::jsonb;
    when 3 then v_spec_name := 'Baú Épico'; v_spec_xp := 520; v_spec_gold := 450; v_spec_eggs := 2; v_spec_potions := 2; v_weights := '{"epic":80,"legendary":20}'::jsonb;
    else v_spec_name := 'Baú Lendário'; v_spec_xp := 650; v_spec_gold := 600; v_spec_eggs := 3; v_spec_potions := 3; v_weights := '{"legendary":100}'::jsonb;
  end case;

  v_scaled_xp := greatest(1, round((v_spec_xp * public.internal_quest_scale(v_profile.level))::numeric)::integer);
  v_attrs := public.internal_total_attributes(v_profile.hero_class, v_profile.equipped, v_profile.allocated_stats, v_profile.buffs, v_metrics);
  v_res := public.internal_grant_xp_and_resources(
    v_profile.level, v_profile.xp, v_profile.hp, v_profile.max_hp, v_profile.mp, v_profile.max_mp,
    v_profile.gold, v_profile.buffs, (v_attrs->>'int')::integer,
    v_scaled_xp, v_spec_gold, false, false, false
  );

  v_inv := case when jsonb_typeof(v_profile.inventory) = 'array' then v_profile.inventory else '[]'::jsonb end;
  v_gear := public.internal_roll_gear(v_inv, v_weights);
  if v_gear is not null and not (v_inv ? (v_gear->>'id')) then
    v_inv := v_inv || jsonb_build_array(v_gear->>'id');
  end if;

  v_stable := coalesce(v_profile.stable, '{"eggs":0,"potions":0,"pets":{}}'::jsonb);
  v_stable := jsonb_set(v_stable, '{eggs}', to_jsonb(coalesce((v_stable->>'eggs')::integer, 0) + v_spec_eggs), true);
  v_stable := jsonb_set(v_stable, '{potions}', to_jsonb(coalesce((v_stable->>'potions')::integer, 0) + v_spec_potions), true);

  v_metrics := jsonb_set(v_metrics, '{quests}', v_quests, true);
  v_metrics := jsonb_set(v_metrics, '{totalGoldEarned}', to_jsonb(coalesce((v_metrics->>'totalGoldEarned')::integer, 0) + v_spec_gold), true);
  v_metrics := jsonb_set(v_metrics, '{peakLevel}', to_jsonb(greatest(coalesce((v_metrics->>'peakLevel')::integer, 1), (v_res->>'level')::integer)), true);

  update public.profiles
  set
    level = (v_res->>'level')::integer,
    xp = (v_res->>'xp')::integer,
    xp_to_next = (v_res->>'xp_to_next')::integer,
    hp = (v_res->>'hp')::integer,
    max_hp = (v_res->>'max_hp')::integer,
    mp = (v_res->>'mp')::integer,
    max_mp = (v_res->>'max_mp')::integer,
    gold = (v_res->>'gold')::integer,
    inventory = v_inv,
    stable = v_stable,
    metrics = v_metrics
  where id = v_uid
  returning * into v_profile;

  if v_profile.party_id is not null then
    insert into public.party_messages (party_id, user_id, username, kind, content)
    values (
      v_profile.party_id, v_uid, 'Sistema', 'system',
      '👑 ' || v_profile.username || ' abriu o ' || v_spec_name || ' (' || v_tier || '/4 Metas Mensais): +' || v_scaled_xp || ' XP, +' || v_spec_gold || ' GP, +' || v_spec_eggs || ' Ovo, +' || v_spec_potions || ' Poção' ||
      case when v_gear is not null then ', 🎁 ' || (v_gear->>'label') else '' end || '!'
    );
  end if;

  return jsonb_build_object(
    'profile', to_jsonb(v_profile),
    'result', jsonb_build_object(
      'chestName', v_spec_name, 'tier', v_tier, 'xp', v_scaled_xp, 'gold', v_spec_gold,
      'eggs', v_spec_eggs, 'potions', v_spec_potions, 'gearLabel', coalesce(v_gear->>'label', null)
    )
  );
end;
$$;

revoke all on function public.open_monthly_chest(text, text) from public;
grant execute on function public.open_monthly_chest(text, text) to authenticated;

create or replace function public.claim_compensation()
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_uid uuid := auth.uid();
  v_profile public.profiles%rowtype;
  v_grant public.player_grants%rowtype;
  v_pkg jsonb;
  v_comp_id text := 'boss_exploit_comp_1_0_6_1';
  v_metrics jsonb;
  v_claimed jsonb;
  v_attrs jsonb;
  v_res jsonb;
  v_inv jsonb;
  v_stable jsonb;
  v_missed integer;
  v_xp integer;
  v_gold integer;
  v_eggs integer;
  v_potions integer;
  v_weights jsonb;
  v_gear jsonb;
begin
  if v_uid is null then raise exception 'UNAUTHENTICATED'; end if;
  perform set_config('habitquest.trusted_rpc', 'on', true);

  select * into v_profile from public.profiles where id = v_uid for update;
  select * into v_grant from public.player_grants where user_id = v_uid for update;
  if not found or v_grant.pending_compensation is null then
    raise exception 'NO_COMPENSATION';
  end if;

  v_pkg := v_grant.pending_compensation;
  v_metrics := coalesce(v_profile.metrics, '{}'::jsonb);
  v_claimed := coalesce(v_metrics->'claimedCompensations', '[]'::jsonb);
  if v_claimed ? v_comp_id then
    raise exception 'COMPENSATION_ALREADY_CLAIMED';
  end if;

  v_missed := coalesce((v_pkg->>'missedBosses')::integer, 3);
  v_xp := coalesce((v_pkg->>'xp')::integer, 0);
  v_gold := coalesce((v_pkg->>'gold')::integer, 0);
  v_eggs := coalesce((v_pkg->>'eggs')::integer, 0);
  v_potions := coalesce((v_pkg->>'potions')::integer, 0);
  v_weights := case when v_missed = 4 then '{"rare":45,"epic":40,"legendary":15}'::jsonb else '{"rare":55,"epic":35,"legendary":10}'::jsonb end;

  v_inv := case when jsonb_typeof(v_profile.inventory) = 'array' then v_profile.inventory else '[]'::jsonb end;
  v_gear := public.internal_roll_gear(v_inv, v_weights);
  if v_gear is not null and not (v_inv ? (v_gear->>'id')) then
    v_inv := v_inv || jsonb_build_array(v_gear->>'id');
  end if;

  v_attrs := public.internal_total_attributes(v_profile.hero_class, v_profile.equipped, v_profile.allocated_stats, v_profile.buffs, v_metrics);
  v_res := public.internal_grant_xp_and_resources(
    v_profile.level, v_profile.xp, v_profile.hp, v_profile.max_hp, v_profile.mp, v_profile.max_mp,
    v_profile.gold, v_profile.buffs, (v_attrs->>'int')::integer,
    v_xp, v_gold, true, false, false
  );

  v_stable := coalesce(v_profile.stable, '{"eggs":0,"potions":0,"pets":{}}'::jsonb);
  v_stable := jsonb_set(v_stable, '{eggs}', to_jsonb(coalesce((v_stable->>'eggs')::integer, 0) + v_eggs), true);
  v_stable := jsonb_set(v_stable, '{potions}', to_jsonb(coalesce((v_stable->>'potions')::integer, 0) + v_potions), true);

  v_metrics := jsonb_set(v_metrics, '{bossesDefeated}', to_jsonb(coalesce((v_metrics->>'bossesDefeated')::integer, 0) + v_missed), true);
  v_metrics := jsonb_set(v_metrics, '{totalGoldEarned}', to_jsonb(coalesce((v_metrics->>'totalGoldEarned')::integer, 0) + v_gold), true);
  v_metrics := jsonb_set(v_metrics, '{claimedCompensations}', v_claimed || jsonb_build_array(v_comp_id), true);
  v_metrics := jsonb_set(v_metrics, '{peakLevel}', to_jsonb(greatest(coalesce((v_metrics->>'peakLevel')::integer, 1), (v_res->>'level')::integer)), true);

  update public.profiles
  set
    level = (v_res->>'level')::integer, xp = (v_res->>'xp')::integer, xp_to_next = (v_res->>'xp_to_next')::integer,
    hp = (v_res->>'hp')::integer, max_hp = (v_res->>'max_hp')::integer, mp = (v_res->>'mp')::integer, max_mp = (v_res->>'max_mp')::integer,
    gold = (v_res->>'gold')::integer, inventory = v_inv, stable = v_stable, metrics = v_metrics
  where id = v_uid
  returning * into v_profile;

  update public.player_grants set pending_compensation = null where user_id = v_uid;

  if v_profile.party_id is not null then
    insert into public.party_messages (party_id, user_id, username, kind, content)
    values (
      v_profile.party_id, v_uid, 'Sistema', 'system',
      '🛡️ ' || v_profile.username || ' resgatou o Baú de Compensação (' || v_missed || ' Bosses): +' || v_xp || ' XP, +' || v_gold || ' GP, +' || v_eggs || ' Ovos/Poções' ||
      case when v_gear is not null then ' · 🎁 ' || (v_gear->>'label') else '' end || '!'
    );
  end if;

  return jsonb_build_object(
    'profile', to_jsonb(v_profile),
    'result', jsonb_build_object('xp', v_xp, 'gold', v_gold, 'gearLabel', coalesce(v_gear->>'label', null))
  );
end;
$$;

revoke all on function public.claim_compensation() from public;
grant execute on function public.claim_compensation() to authenticated;

create or replace function public.spin_roulette()
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_uid uuid := auth.uid();
  v_profile public.profiles%rowtype;
  v_now timestamptz := now();
  v_now_ms bigint := floor(extract(epoch from v_now) * 1000)::bigint;
  v_metrics jsonb;
  v_roulette jsonb;
  v_tokens integer;
  v_pity integer;
  v_total_spins integer;
  v_inv jsonb;
  v_stable jsonb;
  v_slots text[];
  v_slot_idx integer;
  v_hit_pity boolean := false;
  v_target_prize text;
  v_candidates integer[] := ARRAY[]::integer[];
  v_i integer;
  v_prize_id text;
  v_gold_gain integer := 0;
  v_frag_gain integer := 0;
  v_eggs_gain integer := 0;
  v_pots_gain integer := 0;
  v_gear record;
  v_gear_id text := null;
  v_gear_name text := null;
  v_prize_summary text;
  v_is_jackpot boolean;
  v_fallback_frags integer := 0;
begin
  if v_uid is null then raise exception 'UNAUTHENTICATED'; end if;
  perform set_config('habitquest.trusted_rpc', 'on', true);

  if v_now < '2026-11-27T00:00:00-03:00'::timestamptz then
    raise exception 'ROULETTE_LOCKED';
  end if;

  -- Constroi os exatos 100 slots identicos ao buildRouletteSlots100() para garantir fidelidade 1:1
  v_slots := ARRAY_FILL(null::text, ARRAY[100]);
  v_slots[51] := 'gear_legendary'; -- index 50
  v_slots[17] := 'gear_epic';      -- index 16
  v_slots[50] := 'gear_epic';      -- index 49
  v_slots[84] := 'gear_epic';      -- index 83
  declare
    v_rem_ids text[] := ARRAY['gear_rare','frag_big','gold_big','stable_pack','frag_small','gold_small'];
    v_rem_cnts integer[] := ARRAY[9, 10, 12, 19, 23, 23];
    v_r_idx integer;
    v_empty integer[];
    v_step numeric;
    v_k integer;
    v_pos integer;
  begin
    for v_r_idx in 1..6 loop
      v_empty := ARRAY[]::integer[];
      for v_i in 1..100 loop
        if v_slots[v_i] is null then
          v_empty := array_append(v_empty, v_i);
        end if;
      end loop;
      v_step := array_length(v_empty, 1)::numeric / v_rem_cnts[v_r_idx]::numeric;
      for v_k in 0..(v_rem_cnts[v_r_idx] - 1) loop
        v_pos := least(array_length(v_empty, 1) - 1, floor((v_k + 0.5) * v_step)::integer) + 1;
        v_slots[v_empty[v_pos]] := v_rem_ids[v_r_idx];
      end loop;
    end loop;
  end;

  select * into v_profile from public.profiles where id = v_uid for update;
  if not found then raise exception 'PROFILE_NOT_FOUND'; end if;

  v_metrics := coalesce(v_profile.metrics, '{}'::jsonb);
  v_roulette := coalesce(v_metrics->'roulette', '{"energy":0,"tokens":0,"pityCounter":0,"totalSpins":0}'::jsonb);
  v_tokens := coalesce((v_roulette->>'tokens')::integer, 0);
  v_pity := coalesce((v_roulette->>'pityCounter')::integer, 0);
  v_total_spins := coalesce((v_roulette->>'totalSpins')::integer, 0);

  if v_tokens < 1 then
    raise exception 'NO_ROULETTE_TOKENS';
  end if;

  v_slot_idx := floor(random() * 100)::integer; -- 0..99
  if v_pity >= 9 then
    v_target_prize := case when random() < 0.25 then 'gear_legendary' else 'gear_epic' end;
    v_hit_pity := true;
  elsif v_pity >= 5 and random() < ((v_pity - 4) * 0.03) then
    v_target_prize := case when random() < 0.25 then 'gear_legendary' else 'gear_epic' end;
    v_hit_pity := true;
  end if;

  if v_hit_pity then
    for v_i in 1..100 loop
      if v_slots[v_i] = v_target_prize then
        v_candidates := array_append(v_candidates, v_i - 1);
      end if;
    end loop;
    v_slot_idx := v_candidates[1 + floor(random() * array_length(v_candidates, 1))::integer];
  end if;

  v_prize_id := v_slots[v_slot_idx + 1];
  v_inv := case when jsonb_typeof(v_profile.inventory) = 'array' then v_profile.inventory else '[]'::jsonb end;
  v_stable := coalesce(v_profile.stable, '{"eggs":0,"potions":0,"pets":{}}'::jsonb);

  case v_prize_id
    when 'gold_small' then v_gold_gain := 35; v_prize_summary := '🪙 +35 GP';
    when 'frag_small' then v_frag_gain := 15; v_prize_summary := '💎 +15 Fragmentos';
    when 'stable_pack' then v_eggs_gain := 1; v_pots_gain := 1; v_prize_summary := '🥚 1x Ovo + 1x Poção';
    when 'gold_big' then v_gold_gain := 75; v_prize_summary := '💰 +75 GP';
    when 'frag_big' then v_frag_gain := 40; v_prize_summary := '🔮 +40 Fragmentos';
    when 'gear_rare' then
      select id, name into v_gear from public.game_gear_catalog where rarity = 'rare' and not (v_inv ? id) order by random() limit 1;
      if found then
        v_gear_id := v_gear.id;
        v_gear_name := v_gear.name;
        v_inv := v_inv || jsonb_build_array(v_gear_id);
        v_prize_summary := '🔵 ' || v_gear_name || ' (Raro)';
      else
        v_fallback_frags := 60; v_frag_gain := 60; v_prize_summary := '🔵 Coleção Rara completa → +60 Fragmentos';
      end if;
    when 'gear_epic' then
      select id, name into v_gear from public.game_gear_catalog where rarity = 'epic' and not (v_inv ? id) order by random() limit 1;
      if found then
        v_gear_id := v_gear.id;
        v_gear_name := v_gear.name;
        v_inv := v_inv || jsonb_build_array(v_gear_id);
        v_prize_summary := '🟣 ' || v_gear_name || ' (Épico)';
      else
        v_fallback_frags := 110; v_frag_gain := 110; v_prize_summary := '🟣 Coleção Épica completa → +110 Fragmentos';
      end if;
    when 'gear_legendary' then
      select id, name into v_gear from public.game_gear_catalog where rarity = 'legendary' and not (v_inv ? id) order by random() limit 1;
      if found then
        v_gear_id := v_gear.id;
        v_gear_name := v_gear.name;
        v_inv := v_inv || jsonb_build_array(v_gear_id);
        v_prize_summary := '🌟 ' || v_gear_name || ' (Lendário)';
      else
        v_fallback_frags := 200; v_frag_gain := 200; v_prize_summary := '🌟 Coleção Lendária completa → +200 Fragmentos';
      end if;
  end case;

  v_is_jackpot := v_prize_id in ('gear_epic', 'gear_legendary');
  v_roulette := jsonb_build_object(
    'energy', coalesce((v_roulette->>'energy')::numeric, 0),
    'tokens', v_tokens - 1,
    'pityCounter', case when v_is_jackpot then 0 else v_pity + 1 end,
    'totalSpins', v_total_spins + 1,
    'lastPrizeLabel', v_prize_summary,
    'lastSlotIndex', v_slot_idx,
    'lastSpinAt', v_now_ms
  );

  if v_eggs_gain > 0 or v_pots_gain > 0 then
    v_stable := jsonb_set(v_stable, '{eggs}', to_jsonb(coalesce((v_stable->>'eggs')::integer, 0) + v_eggs_gain), true);
    v_stable := jsonb_set(v_stable, '{potions}', to_jsonb(coalesce((v_stable->>'potions')::integer, 0) + v_pots_gain), true);
  end if;

  v_metrics := jsonb_set(v_metrics, '{totalGoldEarned}', to_jsonb(coalesce((v_metrics->>'totalGoldEarned')::integer, 0) + v_gold_gain), true);
  v_metrics := jsonb_set(v_metrics, '{fragments}', to_jsonb(coalesce((v_metrics->>'fragments')::integer, 0) + v_frag_gain), true);
  v_metrics := jsonb_set(v_metrics, '{roulette}', v_roulette, true);

  update public.profiles
  set
    gold = gold + v_gold_gain,
    inventory = v_inv,
    stable = v_stable,
    metrics = v_metrics
  where id = v_uid
  returning * into v_profile;

  if v_profile.party_id is not null then
    insert into public.party_messages (party_id, user_id, username, kind, content)
    values (v_profile.party_id, v_uid, 'Sistema', 'system', '🎡 ' || v_profile.username || ' girou a Roleta e ganhou: ' || v_prize_summary || '!');
  end if;

  return jsonb_build_object(
    'profile', to_jsonb(v_profile),
    'result', jsonb_build_object(
      'ok', true,
      'slotIndex', v_slot_idx,
      'prizeId', v_prize_id,
      'hitPity', v_hit_pity,
      'nextState', v_roulette,
      'reward', jsonb_build_object(
        'gold', v_gold_gain,
        'fragments', v_frag_gain,
        'eggs', v_eggs_gain,
        'potions', v_pots_gain,
        'itemId', case when v_gear_id is not null and v_fallback_frags = 0 then v_gear_id else null end,
        'itemName', case when v_gear_id is not null and v_fallback_frags = 0 then v_gear_name else null end,
        'fallbackFragments', v_fallback_frags
      )
    )
  );
end;
$$;

revoke all on function public.spin_roulette() from public;
grant execute on function public.spin_roulette() to authenticated;

create or replace function public.switch_active_universe(p_universe_id text)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_uid uuid := auth.uid();
  v_profile public.profiles%rowtype;
  v_cat record;
  v_now_ms bigint := floor(extract(epoch from now()) * 1000)::bigint;
  v_metrics jsonb;
  v_uni jsonb;
begin
  if v_uid is null then raise exception 'UNAUTHENTICATED'; end if;
  perform set_config('habitquest.trusted_rpc', 'on', true);

  select * into v_cat from public.game_universe_catalog where id = p_universe_id;
  if not found or v_cat.coming_soon then
    raise exception 'INVALID_UNIVERSE';
  end if;

  select * into v_profile from public.profiles where id = v_uid for update;
  if not found then raise exception 'PROFILE_NOT_FOUND'; end if;

  v_metrics := coalesce(v_profile.metrics, '{}'::jsonb);
  v_uni := public.internal_sync_universe_progress(v_metrics->'universes', v_now_ms);
  v_uni := jsonb_set(v_uni, '{activeUniverseId}', to_jsonb(p_universe_id), true);
  v_uni := jsonb_set(v_uni, '{lastTickAt}', to_jsonb(v_now_ms), true);
  v_metrics := jsonb_set(v_metrics, '{universes}', v_uni, true);

  update public.profiles set metrics = v_metrics where id = v_uid returning * into v_profile;
  return jsonb_build_object('profile', to_jsonb(v_profile));
end;
$$;

revoke all on function public.switch_active_universe(text) from public;
grant execute on function public.switch_active_universe(text) to authenticated;

create or replace function public.collect_universe_cards(p_universe_id text default null)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_uid uuid := auth.uid();
  v_profile public.profiles%rowtype;
  v_now_ms bigint := floor(extract(epoch from now()) * 1000)::bigint;
  v_metrics jsonb;
  v_uni jsonb;
  v_target_id text;
  v_cat record;
  v_cur_ms bigint;
  v_ready integer;
  v_owned jsonb;
  v_rarities text[] := ARRAY['common','uncommon','rare','epic','legendary'];
  v_weights numeric[] := ARRAY[48, 28, 15, 7, 2];
  v_roll numeric;
  v_r text;
  v_chosen_rarity text;
  v_card record;
  v_prev_cnt integer;
  v_new_cnt integer;
  v_drops jsonb := '[]'::jsonb;
  v_labels text[] := ARRAY[]::text[];
  v_i integer;
  v_j integer;
  v_rem_ms bigint;
begin
  if v_uid is null then raise exception 'UNAUTHENTICATED'; end if;
  perform set_config('habitquest.trusted_rpc', 'on', true);

  select * into v_profile from public.profiles where id = v_uid for update;
  if not found then raise exception 'PROFILE_NOT_FOUND'; end if;

  v_metrics := coalesce(v_profile.metrics, '{}'::jsonb);
  v_uni := public.internal_sync_universe_progress(v_metrics->'universes', v_now_ms);
  v_target_id := coalesce(nullif(p_universe_id, ''), nullif(v_uni->>'activeUniverseId', ''));
  if v_target_id is null then raise exception 'NO_TARGET_UNIVERSE'; end if;

  select * into v_cat from public.game_universe_catalog where id = v_target_id;
  if not found or v_cat.coming_soon then raise exception 'INVALID_UNIVERSE'; end if;

  v_cur_ms := greatest(0, coalesce((v_uni->'progressByUniverse'->>v_target_id)::bigint, 0));
  v_ready := least(3, floor(v_cur_ms / 28800000)::integer);
  if v_ready <= 0 then
    return jsonb_build_object('profile', to_jsonb(v_profile), 'result', jsonb_build_object('collected', '[]'::jsonb));
  end if;

  v_owned := coalesce(v_uni->'ownedCards', '{}'::jsonb);

  for v_i in 1..v_ready loop
    v_roll := random() * 100.0;
    v_chosen_rarity := 'common';
    for v_j in 1..5 loop
      v_r := v_rarities[v_j];
      if v_roll < v_weights[v_j] then
        v_chosen_rarity := v_r;
        exit;
      end if;
      v_roll := v_roll - v_weights[v_j];
    end loop;

    select * into v_card from public.game_universe_cards
    where universe_id = v_target_id and rarity = v_chosen_rarity
    order by random() limit 1;
    if not found then
      select * into v_card from public.game_universe_cards where universe_id = v_target_id order by random() limit 1;
    end if;

    v_prev_cnt := coalesce((v_owned->>v_card.id)::integer, 0);
    v_new_cnt := v_prev_cnt + 1;
    v_owned := jsonb_set(v_owned, ARRAY[v_card.id], to_jsonb(v_new_cnt), true);
    v_drops := v_drops || jsonb_build_array(jsonb_build_object('cardId', v_card.id, 'isNew', v_prev_cnt = 0, 'newCount', v_new_cnt));
    v_labels := array_append(v_labels, v_card.name || case when v_prev_cnt = 0 then ' (NOVA!)' else ' (x' || v_new_cnt || ')' end);
  end loop;

  v_rem_ms := greatest(0, v_cur_ms - (v_ready::bigint * 28800000));
  v_uni := jsonb_set(v_uni, '{lastTickAt}', to_jsonb(v_now_ms), true);
  v_uni := jsonb_set(v_uni, '{ownedCards}', v_owned, true);
  v_uni := jsonb_set(v_uni, '{totalCardsCollected}', to_jsonb(coalesce((v_uni->>'totalCardsCollected')::integer, 0) + v_ready), true);
  v_uni := jsonb_set(v_uni, ARRAY['progressByUniverse', v_target_id], to_jsonb(v_rem_ms), true);
  v_metrics := jsonb_set(v_metrics, '{universes}', v_uni, true);

  update public.profiles set metrics = v_metrics where id = v_uid returning * into v_profile;

  if v_profile.party_id is not null then
    insert into public.party_messages (party_id, user_id, username, kind, content)
    values (v_profile.party_id, v_uid, 'Sistema', 'system', '🃏 ' || v_profile.username || ' coletou ' || v_ready || ' carta(s) na Expedição: ' || array_to_string(v_labels, ', ') || '!');
  end if;

  return jsonb_build_object('profile', to_jsonb(v_profile), 'result', jsonb_build_object('collected', v_drops));
end;
$$;

revoke all on function public.collect_universe_cards(text) from public;
grant execute on function public.collect_universe_cards(text) to authenticated;

create or replace function public.toggle_deck_card(p_card_id text)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_uid uuid := auth.uid();
  v_profile public.profiles%rowtype;
  v_metrics jsonb;
  v_uni jsonb;
  v_owned jsonb;
  v_deck jsonb;
  v_action text;
  v_attrs jsonb;
  v_max_mp integer;
begin
  if v_uid is null then raise exception 'UNAUTHENTICATED'; end if;
  perform set_config('habitquest.trusted_rpc', 'on', true);

  select * into v_profile from public.profiles where id = v_uid for update;
  if not found then raise exception 'PROFILE_NOT_FOUND'; end if;

  v_metrics := coalesce(v_profile.metrics, '{}'::jsonb);
  v_uni := coalesce(v_metrics->'universes', '{}'::jsonb);
  v_owned := coalesce(v_uni->'ownedCards', '{}'::jsonb);
  v_deck := case when jsonb_typeof(v_uni->'equippedDeck') = 'array' then v_uni->'equippedDeck' else '[]'::jsonb end;

  if v_deck ? p_card_id then
    select coalesce(jsonb_agg(to_jsonb(t.val) order by t.ord), '[]'::jsonb)
    into v_deck
    from jsonb_array_elements_text(v_deck) with ordinality as t(val, ord)
    where t.val <> p_card_id;
    v_action := 'unequipped';
  else
    if coalesce((v_owned->>p_card_id)::integer, 0) < 1 then
      return jsonb_build_object('profile', to_jsonb(v_profile), 'result', jsonb_build_object('action', 'not_owned'));
    end if;
    if jsonb_array_length(v_deck) >= 3 then
      return jsonb_build_object('profile', to_jsonb(v_profile), 'result', jsonb_build_object('action', 'deck_full'));
    end if;
    v_deck := v_deck || jsonb_build_array(p_card_id);
    v_action := 'equipped';
  end if;

  v_uni := jsonb_set(v_uni, '{equippedDeck}', v_deck, true);
  v_metrics := jsonb_set(v_metrics, '{universes}', v_uni, true);
  v_attrs := public.internal_total_attributes(v_profile.hero_class, v_profile.equipped, v_profile.allocated_stats, v_profile.buffs, v_metrics);
  v_max_mp := public.internal_expected_max_mp(v_profile.level, (v_attrs->>'int')::integer);

  update public.profiles
  set metrics = v_metrics,
      max_hp = public.internal_expected_max_hp(v_profile.level, (v_attrs->>'con')::integer),
      hp = least(public.internal_expected_max_hp(v_profile.level, (v_attrs->>'con')::integer), hp + greatest(0, public.internal_expected_max_hp(v_profile.level, (v_attrs->>'con')::integer) - max_hp)),
      max_mp = v_max_mp, mp = least(mp, v_max_mp)
  where id = v_uid
  returning * into v_profile;

  return jsonb_build_object('profile', to_jsonb(v_profile), 'result', jsonb_build_object('action', v_action));
end;
$$;

revoke all on function public.toggle_deck_card(text) from public;
grant execute on function public.toggle_deck_card(text) to authenticated;

create or replace function public.buy_shop_item(p_item_id text, p_after_buy text default 'bag')
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_uid uuid := auth.uid();
  v_profile public.profiles%rowtype;
  v_gear record;
  v_inv jsonb;
  v_metrics jsonb;
  v_bought jsonb;
  v_equipped jsonb;
  v_costume jsonb;
  v_weapon_id text;
  v_weapon_2h boolean := false;
  v_removed_other boolean := false;
  v_attrs jsonb;
  v_max_mp integer;
  v_after text := coalesce(nullif(p_after_buy, ''), 'bag');
begin
  if v_uid is null then raise exception 'UNAUTHENTICATED'; end if;
  perform set_config('habitquest.trusted_rpc', 'on', true);

  if v_after not in ('bag', 'equip', 'costume') then raise exception 'INVALID_AFTER_BUY'; end if;
  select * into v_gear from public.game_gear_catalog where id = p_item_id;
  if not found then raise exception 'ITEM_NOT_FOUND'; end if;
  if v_gear.drop_only then raise exception 'DROP_ONLY_ITEM: Itens épicos e lendários só podem ser obtidos por drop!'; end if;

  select * into v_profile from public.profiles where id = v_uid for update;
  if not found then raise exception 'PROFILE_NOT_FOUND'; end if;

  v_inv := case when jsonb_typeof(v_profile.inventory) = 'array' then v_profile.inventory else '[]'::jsonb end;
  v_metrics := coalesce(v_profile.metrics, '{}'::jsonb);
  v_bought := case when jsonb_typeof(v_metrics->'purchasedShopIds') = 'array' then v_metrics->'purchasedShopIds' else '[]'::jsonb end;

  if v_inv ? p_item_id or v_bought ? p_item_id then
    raise exception 'ITEM_ALREADY_PURCHASED: Este item da loja já foi adquirido anteriormente.';
  end if;
  if v_profile.gold < v_gear.price then
    raise exception 'INSUFFICIENT_GOLD';
  end if;

  v_inv := v_inv || jsonb_build_array(p_item_id);
  v_bought := v_bought || jsonb_build_array(p_item_id);
  v_metrics := jsonb_set(v_metrics, '{purchasedShopIds}', v_bought, true);

  v_equipped := coalesce(v_profile.equipped, '{}'::jsonb);
  v_costume := coalesce(v_profile.costume, '{}'::jsonb);

  if v_after = 'equip' then
    if v_gear.slot = 'weapon' and v_gear.two_handed and coalesce(v_equipped->>'shield', '') <> '' then
      v_equipped := v_equipped - 'shield';
      v_removed_other := true;
    elsif v_gear.slot = 'shield' and coalesce(v_equipped->>'weapon', '') <> '' then
      select two_handed into v_weapon_2h from public.game_gear_catalog where id = (v_equipped->>'weapon');
      if coalesce(v_weapon_2h, false) then
        v_equipped := v_equipped - 'weapon';
        v_removed_other := true;
      end if;
    end if;
    v_equipped := jsonb_set(v_equipped, ARRAY[v_gear.slot], to_jsonb(p_item_id), true);
  elsif v_after = 'costume' then
    if v_gear.slot = 'weapon' and v_gear.two_handed and coalesce(v_costume->>'shield', '') <> '' then
      v_costume := v_costume - 'shield';
    elsif v_gear.slot = 'shield' and coalesce(v_costume->>'weapon', '') <> '' then
      select two_handed into v_weapon_2h from public.game_gear_catalog where id = (v_costume->>'weapon');
      if coalesce(v_weapon_2h, false) then
        v_costume := v_costume - 'weapon';
      end if;
    end if;
    v_costume := jsonb_set(v_costume, ARRAY[v_gear.slot], to_jsonb(p_item_id), true);
  end if;

  v_attrs := public.internal_total_attributes(v_profile.hero_class, v_equipped, v_profile.allocated_stats, v_profile.buffs, v_metrics);
  v_max_mp := public.internal_expected_max_mp(v_profile.level, (v_attrs->>'int')::integer);

  update public.profiles
  set
    gold = gold - v_gear.price,
    inventory = v_inv,
    equipped = v_equipped,
    costume = v_costume,
    metrics = v_metrics,
    max_hp = public.internal_expected_max_hp(v_profile.level, (v_attrs->>'con')::integer),
    hp = least(public.internal_expected_max_hp(v_profile.level, (v_attrs->>'con')::integer), hp + greatest(0, public.internal_expected_max_hp(v_profile.level, (v_attrs->>'con')::integer) - max_hp)),
    max_mp = v_max_mp,
    mp = least(mp, v_max_mp)
  where id = v_uid
  returning * into v_profile;

  if v_profile.party_id is not null then
    insert into public.party_messages (party_id, user_id, username, kind, content)
    values (
      v_profile.party_id, v_uid, 'Sistema', 'system',
      case v_after
        when 'equip' then '🛡️ ' || v_profile.username || ' comprou e equipou ' || v_gear.name || ' (-' || v_gear.price || ' GP).'
        when 'costume' then '🎭 ' || v_profile.username || ' comprou ' || v_gear.name || ' para Fantasia (-' || v_gear.price || ' GP).'
        else '🛍️ ' || v_profile.username || ' comprou ' || v_gear.name || ' (-' || v_gear.price || ' GP).'
      end
    );
  end if;

  return jsonb_build_object(
    'profile', to_jsonb(v_profile),
    'result', jsonb_build_object('itemName', v_gear.name, 'price', v_gear.price, 'afterBuy', v_after, 'removedOther', v_removed_other)
  );
end;
$$;

revoke all on function public.buy_shop_item(text, text) from public;
grant execute on function public.buy_shop_item(text, text) to authenticated;

create or replace function public.buy_shop_batch(p_item_ids text[], p_after_buy text default 'bag')
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_uid uuid := auth.uid();
  v_profile public.profiles%rowtype;
  v_after text := coalesce(nullif(p_after_buy, ''), 'bag');
  v_inv jsonb;
  v_metrics jsonb;
  v_bought jsonb;
  v_equipped jsonb;
  v_costume jsonb;
  v_rem_gold integer;
  v_total_cost integer := 0;
  v_bought_cnt integer := 0;
  v_item_id text;
  v_gear record;
  v_equipped_slots text[] := ARRAY[]::text[];
  v_weapon_2h boolean := false;
  v_attrs jsonb;
  v_max_mp integer;
begin
  if v_uid is null then raise exception 'UNAUTHENTICATED'; end if;
  perform set_config('habitquest.trusted_rpc', 'on', true);

  if v_after not in ('bag', 'equip', 'costume') then raise exception 'INVALID_AFTER_BUY'; end if;
  if coalesce(array_length(p_item_ids, 1), 0) = 0 or array_length(p_item_ids, 1) > 80 then
    raise exception 'INVALID_BATCH_SIZE';
  end if;

  select * into v_profile from public.profiles where id = v_uid for update;
  if not found then raise exception 'PROFILE_NOT_FOUND'; end if;

  v_inv := case when jsonb_typeof(v_profile.inventory) = 'array' then v_profile.inventory else '[]'::jsonb end;
  v_metrics := coalesce(v_profile.metrics, '{}'::jsonb);
  v_bought := case when jsonb_typeof(v_metrics->'purchasedShopIds') = 'array' then v_metrics->'purchasedShopIds' else '[]'::jsonb end;
  v_equipped := coalesce(v_profile.equipped, '{}'::jsonb);
  v_costume := coalesce(v_profile.costume, '{}'::jsonb);
  v_rem_gold := v_profile.gold;

  foreach v_item_id in array p_item_ids
  loop
    if v_inv ? v_item_id or v_bought ? v_item_id then continue; end if;
    select * into v_gear from public.game_gear_catalog where id = v_item_id;
    if not found or v_gear.drop_only then continue; end if;
    if v_rem_gold < v_gear.price then continue; end if;

    v_rem_gold := v_rem_gold - v_gear.price;
    v_total_cost := v_total_cost + v_gear.price;
    v_bought_cnt := v_bought_cnt + 1;
    v_inv := v_inv || jsonb_build_array(v_item_id);
    v_bought := v_bought || jsonb_build_array(v_item_id);

    if v_after = 'equip' and not (v_gear.slot = any(v_equipped_slots)) then
      if v_gear.slot = 'weapon' and v_gear.two_handed and coalesce(v_equipped->>'shield', '') <> '' then
        v_equipped := v_equipped - 'shield';
      elsif v_gear.slot = 'shield' and coalesce(v_equipped->>'weapon', '') <> '' then
        select two_handed into v_weapon_2h from public.game_gear_catalog where id = (v_equipped->>'weapon');
        if coalesce(v_weapon_2h, false) then
          if 'weapon' = any(v_equipped_slots) then
            continue;
          end if;
          v_equipped := v_equipped - 'weapon';
        end if;
      end if;
      v_equipped := jsonb_set(v_equipped, ARRAY[v_gear.slot], to_jsonb(v_item_id), true);
      v_equipped_slots := array_append(v_equipped_slots, v_gear.slot);
      if v_gear.slot = 'weapon' and v_gear.two_handed then
        v_equipped_slots := array_append(v_equipped_slots, 'shield');
      end if;
    elsif v_after = 'costume' and not (v_gear.slot = any(v_equipped_slots)) then
      if v_gear.slot = 'weapon' and v_gear.two_handed and coalesce(v_costume->>'shield', '') <> '' then
        v_costume := v_costume - 'shield';
      elsif v_gear.slot = 'shield' and coalesce(v_costume->>'weapon', '') <> '' then
        select two_handed into v_weapon_2h from public.game_gear_catalog where id = (v_costume->>'weapon');
        if coalesce(v_weapon_2h, false) then
          if 'weapon' = any(v_equipped_slots) then
            continue;
          end if;
          v_costume := v_costume - 'weapon';
        end if;
      end if;
      v_costume := jsonb_set(v_costume, ARRAY[v_gear.slot], to_jsonb(v_item_id), true);
      v_equipped_slots := array_append(v_equipped_slots, v_gear.slot);
      if v_gear.slot = 'weapon' and v_gear.two_handed then
        v_equipped_slots := array_append(v_equipped_slots, 'shield');
      end if;
    end if;
  end loop;

  if v_bought_cnt = 0 then
    raise exception 'INSUFFICIENT_GOLD_OR_NONE_ELIGIBLE';
  end if;

  v_metrics := jsonb_set(v_metrics, '{purchasedShopIds}', v_bought, true);
  v_attrs := public.internal_total_attributes(v_profile.hero_class, v_equipped, v_profile.allocated_stats, v_profile.buffs, v_metrics);
  v_max_mp := public.internal_expected_max_mp(v_profile.level, (v_attrs->>'int')::integer);

  update public.profiles
  set
    gold = v_rem_gold,
    inventory = v_inv,
    equipped = v_equipped,
    costume = v_costume,
    metrics = v_metrics,
    max_hp = public.internal_expected_max_hp(v_profile.level, (v_attrs->>'con')::integer),
    hp = least(public.internal_expected_max_hp(v_profile.level, (v_attrs->>'con')::integer), hp + greatest(0, public.internal_expected_max_hp(v_profile.level, (v_attrs->>'con')::integer) - max_hp)),
    max_mp = v_max_mp,
    mp = least(mp, v_max_mp)
  where id = v_uid
  returning * into v_profile;

  if v_profile.party_id is not null then
    insert into public.party_messages (party_id, user_id, username, kind, content)
    values (
      v_profile.party_id, v_uid, 'Sistema', 'system',
      '🛍️ ' || v_profile.username || ' comprou ' || v_bought_cnt || ' itens em lote (-' || v_total_cost || ' GP).'
    );
  end if;

  return jsonb_build_object(
    'profile', to_jsonb(v_profile),
    'result', jsonb_build_object('count', v_bought_cnt, 'totalCost', v_total_cost, 'afterBuy', v_after)
  );
end;
$$;

revoke all on function public.buy_shop_batch(text[], text) from public;
grant execute on function public.buy_shop_batch(text[], text) to authenticated;

create or replace function public.buy_consumable(p_kind text, p_count integer default 1)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_uid uuid := auth.uid();
  v_profile public.profiles%rowtype;
  v_cnt integer := coalesce(p_count, 1);
  v_cost integer;
  v_inv jsonb;
  v_stable jsonb;
  v_metrics jsonb;
  v_eggs integer := 0;
  v_potions integer := 0;
  v_i integer;
  v_rew jsonb;
  v_new_names text[] := ARRAY[]::text[];
  v_last_label text := '';
  v_summary text := '';
begin
  if v_uid is null then raise exception 'UNAUTHENTICATED'; end if;
  perform set_config('habitquest.trusted_rpc', 'on', true);

  if v_cnt < 1 or v_cnt > 50 then raise exception 'INVALID_COUNT'; end if;

  select * into v_profile from public.profiles where id = v_uid for update;
  if not found then raise exception 'PROFILE_NOT_FOUND'; end if;

  v_inv := case when jsonb_typeof(v_profile.inventory) = 'array' then v_profile.inventory else '[]'::jsonb end;
  v_stable := coalesce(v_profile.stable, '{"eggs":0,"potions":0,"pets":{}}'::jsonb);
  v_metrics := coalesce(v_profile.metrics, '{}'::jsonb);

  if p_kind = 'potion' then
    if v_cnt <> 1 then raise exception 'INVALID_COUNT'; end if;
    if v_profile.gold < 15 or v_profile.hp >= v_profile.max_hp then
      raise exception 'CANNOT_BUY_POTION';
    end if;
    update public.profiles
    set gold = gold - 15, hp = least(max_hp, hp + 30)
    where id = v_uid returning * into v_profile;

    if v_profile.party_id is not null then
      insert into public.party_messages (party_id, user_id, username, kind, content)
      values (v_profile.party_id, v_uid, 'Sistema', 'system', '🧪 ' || v_profile.username || ' usou um Tônico de Estamina (+30 STA, -15 GP).');
    end if;
    return jsonb_build_object('profile', to_jsonb(v_profile), 'result', jsonb_build_object('kind', 'potion'));

  elsif p_kind = 'hatch_potion' then
    v_cost := 25 * v_cnt;
    if v_profile.gold < v_cost then raise exception 'INSUFFICIENT_GOLD'; end if;
    v_stable := jsonb_set(v_stable, '{potions}', to_jsonb(coalesce((v_stable->>'potions')::integer, 0) + v_cnt), true);
    update public.profiles set gold = gold - v_cost, stable = v_stable where id = v_uid returning * into v_profile;

    if v_profile.party_id is not null then
      insert into public.party_messages (party_id, user_id, username, kind, content)
      values (v_profile.party_id, v_uid, 'Sistema', 'system', '🧪 ' || v_profile.username || ' comprou ' || v_cnt || 'x Poção de Chocar (-' || v_cost || ' GP).');
    end if;
    return jsonb_build_object('profile', to_jsonb(v_profile), 'result', jsonb_build_object('kind', 'hatch_potion', 'count', v_cnt, 'cost', v_cost));

  elsif p_kind = 'armoire' then
    v_cost := 40 * v_cnt;
    if v_profile.gold < v_cost then raise exception 'INSUFFICIENT_GOLD'; end if;

    for v_i in 1..v_cnt loop
      v_rew := public.internal_roll_armoire(v_inv);
      v_last_label := v_rew->>'label';
      if (v_rew->>'kind') = 'equipment' then
        if not (v_inv ? (v_rew->'item'->>'id')) then
          v_inv := v_inv || jsonb_build_array(v_rew->'item'->>'id');
        end if;
        v_new_names := array_append(v_new_names, v_rew->'item'->>'name');
      else
        v_eggs := v_eggs + coalesce((v_rew->>'eggs')::integer, 0);
        v_potions := v_potions + coalesce((v_rew->>'potions')::integer, 0);
      end if;
    end loop;

    if v_eggs > 0 or v_potions > 0 then
      v_stable := jsonb_set(v_stable, '{eggs}', to_jsonb(coalesce((v_stable->>'eggs')::integer, 0) + v_eggs), true);
      v_stable := jsonb_set(v_stable, '{potions}', to_jsonb(coalesce((v_stable->>'potions')::integer, 0) + v_potions), true);
    end if;
    v_metrics := jsonb_set(v_metrics, '{armoireOpened}', to_jsonb(coalesce((v_metrics->>'armoireOpened')::integer, 0) + v_cnt), true);

    update public.profiles
    set gold = gold - v_cost, inventory = v_inv, stable = v_stable, metrics = v_metrics
    where id = v_uid returning * into v_profile;

    if v_cnt = 1 then
      v_summary := v_last_label;
    else
      v_summary := array_to_string(array_remove(ARRAY[
        case when array_length(v_new_names, 1) > 0 then array_length(v_new_names, 1) || ' equips' else null end,
        case when v_eggs > 0 then v_eggs || ' Ovos' else null end,
        case when v_potions > 0 then v_potions || ' Poções' else null end
      ], null), ', ');
    end if;

    if v_profile.party_id is not null then
      insert into public.party_messages (party_id, user_id, username, kind, content)
      values (
        v_profile.party_id, v_uid, 'Sistema', 'system',
        case when v_cnt = 1 then '🎁 ' || v_profile.username || ' abriu o Armoire Encantado e ganhou: ' || v_summary || '!'
             else '🎁 ' || v_profile.username || ' abriu ' || v_cnt || 'x o Armoire Encantado: ' || v_summary || '!' end
      );
    end if;

    return jsonb_build_object('profile', to_jsonb(v_profile), 'result', jsonb_build_object('kind', 'armoire', 'count', v_cnt, 'summary', v_summary));
  else
    raise exception 'INVALID_CONSUMABLE';
  end if;
end;
$$;

revoke all on function public.buy_consumable(text, integer) from public;
grant execute on function public.buy_consumable(text, integer) to authenticated;

create or replace function public.sell_stable_item(p_kind text)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_uid uuid := auth.uid();
  v_profile public.profiles%rowtype;
  v_stable jsonb;
  v_metrics jsonb;
  v_cur integer;
begin
  if v_uid is null then raise exception 'UNAUTHENTICATED'; end if;
  perform set_config('habitquest.trusted_rpc', 'on', true);

  if p_kind not in ('egg', 'potion') then raise exception 'INVALID_STABLE_ITEM'; end if;

  select * into v_profile from public.profiles where id = v_uid for update;
  if not found then raise exception 'PROFILE_NOT_FOUND'; end if;

  v_stable := coalesce(v_profile.stable, '{"eggs":0,"potions":0,"pets":{}}'::jsonb);
  v_metrics := coalesce(v_profile.metrics, '{}'::jsonb);

  if p_kind = 'egg' then
    v_cur := coalesce((v_stable->>'eggs')::integer, 0);
    if v_cur <= 0 then raise exception 'NO_EGGS'; end if;
    v_stable := jsonb_set(v_stable, '{eggs}', to_jsonb(v_cur - 1), true);
  else
    v_cur := coalesce((v_stable->>'potions')::integer, 0);
    if v_cur <= 0 then raise exception 'NO_POTIONS'; end if;
    v_stable := jsonb_set(v_stable, '{potions}', to_jsonb(v_cur - 1), true);
  end if;

  v_metrics := jsonb_set(v_metrics, '{totalGoldEarned}', to_jsonb(coalesce((v_metrics->>'totalGoldEarned')::integer, 0) + 5), true);

  update public.profiles
  set gold = gold + 5, stable = v_stable, metrics = v_metrics
  where id = v_uid returning * into v_profile;

  return jsonb_build_object('profile', to_jsonb(v_profile));
end;
$$;

revoke all on function public.sell_stable_item(text) from public;
grant execute on function public.sell_stable_item(text) to authenticated;

create or replace function public.hatch_egg()
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_uid uuid := auth.uid();
  v_profile public.profiles%rowtype;
  v_stable jsonb;
  v_pets jsonb;
  v_eggs integer;
  v_potions integer;
  v_pet_id text;
  v_pet_name text;
begin
  if v_uid is null then raise exception 'UNAUTHENTICATED'; end if;
  perform set_config('habitquest.trusted_rpc', 'on', true);

  select * into v_profile from public.profiles where id = v_uid for update;
  if not found then raise exception 'PROFILE_NOT_FOUND'; end if;

  v_stable := coalesce(v_profile.stable, '{"eggs":0,"potions":0,"pets":{}}'::jsonb);
  v_eggs := coalesce((v_stable->>'eggs')::integer, 0);
  v_potions := coalesce((v_stable->>'potions')::integer, 0);
  v_pets := coalesce(v_stable->'pets', '{}'::jsonb);

  if v_eggs <= 0 or v_potions <= 0 then raise exception 'NEED_EGG_AND_POTION'; end if;

  select id, name into v_pet_id, v_pet_name from public.game_pet_catalog where not (v_pets ? id) order by random() limit 1;
  if not found then
    return jsonb_build_object('profile', to_jsonb(v_profile), 'result', jsonb_build_object('allOwned', true));
  end if;

  v_pets := jsonb_set(v_pets, ARRAY[v_pet_id], '1'::jsonb, true);
  v_stable := jsonb_set(
    jsonb_set(
      jsonb_set(
        jsonb_set(v_stable, '{eggs}', to_jsonb(v_eggs - 1), true),
        '{potions}', to_jsonb(v_potions - 1), true
      ),
      '{pets}', v_pets, true
    ),
    '{equippedPet}', to_jsonb(v_pet_id), true
  );

  update public.profiles set stable = v_stable where id = v_uid returning * into v_profile;

  if v_profile.party_id is not null then
    insert into public.party_messages (party_id, user_id, username, kind, content)
    values (v_profile.party_id, v_uid, 'Sistema', 'system', '🐣 ' || v_profile.username || ' chocou um mascote aleatório: ' || v_pet_name || '!');
  end if;

  return jsonb_build_object('profile', to_jsonb(v_profile), 'result', jsonb_build_object('petId', v_pet_id, 'petName', v_pet_name));
end;
$$;

revoke all on function public.hatch_egg() from public;
grant execute on function public.hatch_egg() to authenticated;

create or replace function public.toggle_pet(p_pet_id text)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_uid uuid := auth.uid();
  v_profile public.profiles%rowtype;
  v_stable jsonb;
  v_pets jsonb;
  v_next text;
begin
  if v_uid is null then raise exception 'UNAUTHENTICATED'; end if;
  perform set_config('habitquest.trusted_rpc', 'on', true);

  select * into v_profile from public.profiles where id = v_uid for update;
  if not found then raise exception 'PROFILE_NOT_FOUND'; end if;

  v_stable := coalesce(v_profile.stable, '{"eggs":0,"potions":0,"pets":{}}'::jsonb);
  v_pets := coalesce(v_stable->'pets', '{}'::jsonb);

  if not (v_pets ? p_pet_id) then raise exception 'PET_NOT_OWNED'; end if;

  if coalesce(v_stable->>'equippedPet', '') = p_pet_id then
    v_stable := v_stable - 'equippedPet';
  else
    v_stable := jsonb_set(v_stable, '{equippedPet}', to_jsonb(p_pet_id), true);
  end if;

  update public.profiles set stable = v_stable where id = v_uid returning * into v_profile;
  return jsonb_build_object('profile', to_jsonb(v_profile));
end;
$$;

revoke all on function public.toggle_pet(text) from public;
grant execute on function public.toggle_pet(text) to authenticated;

create or replace function public.manage_equipment(
  p_action text,
  p_item_id text default null,
  p_slot text default null
)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_uid uuid := auth.uid();
  v_profile public.profiles%rowtype;
  v_inv jsonb;
  v_equipped jsonb;
  v_metrics jsonb;
  v_gear record;
  v_weapon_2h boolean := false;
  v_slots text[] := ARRAY['armor','head','headAccessory','eyewear','body','back'];
  v_sl text;
  v_best_id text;
  v_best_2h_id text; v_best_2h_score integer := -1;
  v_best_1h_id text; v_best_1h_score integer := 0;
  v_best_sh_id text; v_best_sh_score integer := 0;
  v_attrs jsonb;
  v_max_mp integer;
begin
  if v_uid is null then raise exception 'UNAUTHENTICATED'; end if;
  perform set_config('habitquest.trusted_rpc', 'on', true);

  select * into v_profile from public.profiles where id = v_uid for update;
  if not found then raise exception 'PROFILE_NOT_FOUND'; end if;

  v_inv := case when jsonb_typeof(v_profile.inventory) = 'array' then v_profile.inventory else '[]'::jsonb end;
  v_equipped := coalesce(v_profile.equipped, '{}'::jsonb);
  v_metrics := coalesce(v_profile.metrics, '{}'::jsonb);

  if p_action = 'toggle' then
    if not (v_inv ? p_item_id) then raise exception 'ITEM_NOT_OWNED'; end if;
    select * into v_gear from public.game_gear_catalog where id = p_item_id;
    if not found then raise exception 'ITEM_NOT_FOUND'; end if;

    if coalesce(v_equipped->>v_gear.slot, '') = p_item_id then
      v_equipped := v_equipped - v_gear.slot;
    else
      if v_gear.slot = 'weapon' and v_gear.two_handed then
        v_equipped := v_equipped - 'shield';
      elsif v_gear.slot = 'shield' and coalesce(v_equipped->>'weapon', '') <> '' then
        select two_handed into v_weapon_2h from public.game_gear_catalog where id = (v_equipped->>'weapon');
        if coalesce(v_weapon_2h, false) then
          v_equipped := v_equipped - 'weapon';
        end if;
      end if;
      v_equipped := jsonb_set(v_equipped, ARRAY[v_gear.slot], to_jsonb(p_item_id), true);
    end if;

  elsif p_action in ('unequip', 'unequip_slot') then
    v_equipped := v_equipped - coalesce(p_slot, '');

  elsif p_action = 'clear' then
    v_equipped := '{}'::jsonb;

  elsif p_action = 'auto_best' then
    v_equipped := '{}'::jsonb;
    -- Score helper usando internal_item_effective_sum (poder base * Forja + piso de atributo + afinidade)
    foreach v_sl in array v_slots loop
      select id into v_best_id
      from public.game_gear_catalog
      where (v_inv ? id) and slot = v_sl and (str + int + con + per) > 0
      order by public.internal_item_effective_sum(
        str, int, con, per, hero_class, v_profile.hero_class,
        coalesce((v_metrics->'itemEnhancements'->>id)::integer, 0)
      ) desc, price desc
      limit 1;
      if v_best_id is not null then
        v_equipped := jsonb_set(v_equipped, ARRAY[v_sl], to_jsonb(v_best_id), true);
      end if;
    end loop;

    select id, public.internal_item_effective_sum(
      str, int, con, per, hero_class, v_profile.hero_class,
      coalesce((v_metrics->'itemEnhancements'->>id)::integer, 0)
    )
    into v_best_2h_id, v_best_2h_score
    from public.game_gear_catalog
    where (v_inv ? id) and slot = 'weapon' and two_handed = true and (str + int + con + per) > 0
    order by 2 desc, price desc limit 1;

    select id, public.internal_item_effective_sum(
      str, int, con, per, hero_class, v_profile.hero_class,
      coalesce((v_metrics->'itemEnhancements'->>id)::integer, 0)
    )
    into v_best_1h_id, v_best_1h_score
    from public.game_gear_catalog
    where (v_inv ? id) and slot = 'weapon' and two_handed = false and (str + int + con + per) > 0
    order by 2 desc, price desc limit 1;

    select id, public.internal_item_effective_sum(
      str, int, con, per, hero_class, v_profile.hero_class,
      coalesce((v_metrics->'itemEnhancements'->>id)::integer, 0)
    )
    into v_best_sh_id, v_best_sh_score
    from public.game_gear_catalog
    where (v_inv ? id) and slot = 'shield' and (str + int + con + per) > 0
    order by 2 desc, price desc limit 1;

    if coalesce(v_best_2h_score, -1) > (coalesce(v_best_1h_score, 0) + coalesce(v_best_sh_score, 0)) and v_best_2h_id is not null then
      v_equipped := jsonb_set(v_equipped, '{weapon}', to_jsonb(v_best_2h_id), true);
    else
      if v_best_1h_id is not null then
        v_equipped := jsonb_set(v_equipped, '{weapon}', to_jsonb(v_best_1h_id), true);
      end if;
      if v_best_sh_id is not null then
        v_equipped := jsonb_set(v_equipped, '{shield}', to_jsonb(v_best_sh_id), true);
      end if;
    end if;
  else
    raise exception 'INVALID_EQUIP_ACTION';
  end if;

  v_attrs := public.internal_total_attributes(v_profile.hero_class, v_equipped, v_profile.allocated_stats, v_profile.buffs, v_metrics);
  v_max_mp := public.internal_expected_max_mp(v_profile.level, (v_attrs->>'int')::integer);

  update public.profiles
  set equipped = v_equipped,
      max_hp = public.internal_expected_max_hp(v_profile.level, (v_attrs->>'con')::integer),
      hp = least(public.internal_expected_max_hp(v_profile.level, (v_attrs->>'con')::integer), hp + greatest(0, public.internal_expected_max_hp(v_profile.level, (v_attrs->>'con')::integer) - max_hp)),
      max_mp = v_max_mp, mp = least(mp, v_max_mp)
  where id = v_uid
  returning * into v_profile;

  return jsonb_build_object('profile', to_jsonb(v_profile), 'result', jsonb_build_object('attrs', v_attrs));
end;
$$;

revoke all on function public.manage_equipment(text, text, text) from public;
grant execute on function public.manage_equipment(text, text, text) to authenticated;

create or replace function public.forge_upgrade_item(p_item_id text)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_uid uuid := auth.uid();
  v_profile public.profiles%rowtype;
  v_gear record;
  v_inv jsonb;
  v_metrics jsonb;
  v_enh jsonb;
  v_cur_lv integer;
  v_frags integer;
  v_base_frags integer[] := ARRAY[15, 30, 55, 90, 140];
  v_base_golds integer[] := ARRAY[40, 80, 140, 220, 350];
  v_mult numeric;
  v_cost_frag integer;
  v_cost_gold integer;
  v_attrs jsonb;
  v_max_mp integer;
begin
  if v_uid is null then raise exception 'UNAUTHENTICATED'; end if;
  perform set_config('habitquest.trusted_rpc', 'on', true);

  select * into v_gear from public.game_gear_catalog where id = p_item_id;
  if not found or (v_gear.str + v_gear.int + v_gear.con + v_gear.per) < 1 then
    raise exception 'ITEM_NOT_UPGRADEABLE';
  end if;

  select * into v_profile from public.profiles where id = v_uid for update;
  if not found then raise exception 'PROFILE_NOT_FOUND'; end if;

  v_inv := case when jsonb_typeof(v_profile.inventory) = 'array' then v_profile.inventory else '[]'::jsonb end;
  if not (v_inv ? p_item_id) then raise exception 'ITEM_NOT_OWNED'; end if;

  v_metrics := coalesce(v_profile.metrics, '{}'::jsonb);
  v_enh := coalesce(v_metrics->'itemEnhancements', '{}'::jsonb);
  v_cur_lv := greatest(0, coalesce((v_enh->>p_item_id)::integer, 0));
  if v_cur_lv >= 5 then raise exception 'MAX_ENHANCEMENT'; end if;

  v_mult := case v_gear.rarity
    when 'common' then 0.6 when 'uncommon' then 0.85 when 'rare' then 1.0 when 'epic' then 1.5 when 'legendary' then 2.2 else 1.0
  end;
  v_cost_frag := greatest(1, round((v_base_frags[v_cur_lv + 1] * v_mult)::numeric)::integer);
  v_cost_gold := greatest(1, round((v_base_golds[v_cur_lv + 1] * v_mult)::numeric)::integer);
  v_frags := coalesce((v_metrics->>'fragments')::integer, 0);

  if v_frags < v_cost_frag or v_profile.gold < v_cost_gold then
    raise exception 'INSUFFICIENT_FORGE_RESOURCES';
  end if;

  v_enh := jsonb_set(v_enh, ARRAY[p_item_id], to_jsonb(v_cur_lv + 1), true);
  v_metrics := jsonb_set(v_metrics, '{fragments}', to_jsonb(v_frags - v_cost_frag), true);
  v_metrics := jsonb_set(v_metrics, '{itemEnhancements}', v_enh, true);

  v_attrs := public.internal_total_attributes(v_profile.hero_class, v_profile.equipped, v_profile.allocated_stats, v_profile.buffs, v_metrics);
  v_max_mp := public.internal_expected_max_mp(v_profile.level, (v_attrs->>'int')::integer);

  update public.profiles
  set gold = gold - v_cost_gold, metrics = v_metrics,
      max_hp = public.internal_expected_max_hp(v_profile.level, (v_attrs->>'con')::integer),
      hp = least(public.internal_expected_max_hp(v_profile.level, (v_attrs->>'con')::integer), hp + greatest(0, public.internal_expected_max_hp(v_profile.level, (v_attrs->>'con')::integer) - max_hp)),
      max_mp = v_max_mp, mp = least(mp, v_max_mp)
  where id = v_uid returning * into v_profile;

  if v_profile.party_id is not null then
    insert into public.party_messages (party_id, user_id, username, kind, content)
    values (v_profile.party_id, v_uid, 'Sistema', 'system', '⚒️ ' || v_profile.username || ' aprimorou ' || v_gear.name || ' para +' || (v_cur_lv + 1) || '!');
  end if;

  return jsonb_build_object('profile', to_jsonb(v_profile), 'result', jsonb_build_object('itemName', v_gear.name, 'nextLevel', v_cur_lv + 1));
end;
$$;

revoke all on function public.forge_upgrade_item(text) from public;
grant execute on function public.forge_upgrade_item(text) to authenticated;

create or replace function public.forge_salvage_items(p_item_ids text[])
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_uid uuid := auth.uid();
  v_profile public.profiles%rowtype;
  v_inv jsonb;
  v_metrics jsonb;
  v_enh jsonb;
  v_deck jsonb;
  v_frag_pct numeric;
  v_frag_mult numeric;
  v_item_id text;
  v_gear record;
  v_power integer;
  v_lv integer;
  v_base integer;
  v_invested integer;
  v_i integer;
  v_mult numeric;
  v_base_frags integer[] := ARRAY[15, 30, 55, 90, 140];
  v_item_frag integer;
  v_total_frags integer := 0;
  v_salvaged text[] := ARRAY[]::text[];
  v_eq_ids text[] := ARRAY[]::text[];
begin
  if v_uid is null then raise exception 'UNAUTHENTICATED'; end if;
  perform set_config('habitquest.trusted_rpc', 'on', true);

  if coalesce(array_length(p_item_ids, 1), 0) = 0 then raise exception 'EMPTY_SALVAGE_LIST'; end if;

  select * into v_profile from public.profiles where id = v_uid for update;
  if not found then raise exception 'PROFILE_NOT_FOUND'; end if;

  v_inv := case when jsonb_typeof(v_profile.inventory) = 'array' then v_profile.inventory else '[]'::jsonb end;
  v_metrics := coalesce(v_profile.metrics, '{}'::jsonb);
  v_enh := coalesce(v_metrics->'itemEnhancements', '{}'::jsonb);
  v_deck := public.internal_deck_bonuses(v_metrics);
  v_frag_pct := greatest(0, coalesce((v_deck->>'fragmentsPct')::numeric, 0));
  v_frag_mult := 1.0 + v_frag_pct / 100.0;

  select coalesce(array_agg(v), ARRAY[]::text[]) into v_eq_ids
  from (
    select value as v from jsonb_each_text(coalesce(v_profile.equipped, '{}'::jsonb))
    union all
    select value as v from jsonb_each_text(coalesce(v_profile.costume, '{}'::jsonb))
  ) s where v is not null and v <> '';

  foreach v_item_id in array p_item_ids
  loop
    if v_item_id = any(v_salvaged) then continue; end if;
    if not (v_inv ? v_item_id) then continue; end if;
    if v_item_id = any(v_eq_ids) then continue; end if;

    select * into v_gear from public.game_gear_catalog where id = v_item_id;
    if not found then continue; end if;
    v_power := v_gear.str + v_gear.int + v_gear.con + v_gear.per;
    if v_power < 1 then continue; end if;

    v_lv := least(5, greatest(0, coalesce((v_enh->>v_item_id)::integer, 0)));
    v_base := case v_gear.rarity
      when 'common' then greatest(1, round((1 + v_power * 0.35)::numeric)::integer)
      when 'uncommon' then round((4 + v_power * 0.55)::numeric)::integer
      when 'rare' then round((10 + v_power * 0.85)::numeric)::integer
      when 'epic' then round((24 + v_power * 1.35)::numeric)::integer
      when 'legendary' then round((50 + v_power * 2.0)::numeric)::integer
      else 1
    end;

    v_invested := 0;
    v_mult := case v_gear.rarity
      when 'common' then 0.6 when 'uncommon' then 0.85 when 'rare' then 1.0 when 'epic' then 1.5 when 'legendary' then 2.2 else 1.0
    end;
    for v_i in 1..v_lv loop
      v_invested := v_invested + greatest(1, round((v_base_frags[v_i] * v_mult)::numeric)::integer);
    end loop;

    v_item_frag := v_base + round((v_invested * 0.5)::numeric)::integer;
    if v_frag_pct > 0 then
      v_item_frag := round((v_item_frag * v_frag_mult)::numeric)::integer;
    end if;

    v_total_frags := v_total_frags + v_item_frag;
    v_salvaged := array_append(v_salvaged, v_item_id);
    v_enh := v_enh - v_item_id;
  end loop;

  if coalesce(array_length(v_salvaged, 1), 0) = 0 or v_total_frags <= 0 then
    raise exception 'NO_ELIGIBLE_SALVAGE_ITEMS';
  end if;

  select coalesce(jsonb_agg(to_jsonb(t.val) order by t.ord), '[]'::jsonb)
  into v_inv
  from jsonb_array_elements_text(v_inv) with ordinality as t(val, ord)
  where not (t.val = any(v_salvaged));

  v_metrics := jsonb_set(v_metrics, '{fragments}', to_jsonb(coalesce((v_metrics->>'fragments')::integer, 0) + v_total_frags), true);
  v_metrics := jsonb_set(v_metrics, '{itemEnhancements}', v_enh, true);

  update public.profiles set inventory = v_inv, metrics = v_metrics where id = v_uid returning * into v_profile;

  if v_profile.party_id is not null then
    insert into public.party_messages (party_id, user_id, username, kind, content)
    values (v_profile.party_id, v_uid, 'Sistema', 'system', '💎 ' || v_profile.username || ' desfragmentou ' || array_length(v_salvaged, 1) || ' item(ns) e obteve +' || v_total_frags || ' Fragmentos!');
  end if;

  return jsonb_build_object('profile', to_jsonb(v_profile), 'result', jsonb_build_object('count', array_length(v_salvaged, 1), 'fragments', v_total_frags));
end;
$$;

revoke all on function public.forge_salvage_items(text[]) from public;
grant execute on function public.forge_salvage_items(text[]) to authenticated;

create or replace function public.allocate_stat(p_stat text)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_uid uuid := auth.uid();
  v_profile public.profiles%rowtype;
  v_alloc jsonb;
  v_spent integer;
  v_free integer;
  v_attrs jsonb;
  v_max_hp integer;
  v_max_mp integer;
begin
  if v_uid is null then raise exception 'UNAUTHENTICATED'; end if;
  perform set_config('habitquest.trusted_rpc', 'on', true);

  if p_stat not in ('str', 'int', 'con', 'per') then raise exception 'INVALID_STAT'; end if;

  select * into v_profile from public.profiles where id = v_uid for update;
  if not found then raise exception 'PROFILE_NOT_FOUND'; end if;

  v_alloc := coalesce(v_profile.allocated_stats, '{"str":0,"int":0,"con":0,"per":0}'::jsonb);
  v_spent := coalesce((v_alloc->>'str')::integer, 0) + coalesce((v_alloc->>'int')::integer, 0)
           + coalesce((v_alloc->>'con')::integer, 0) + coalesce((v_alloc->>'per')::integer, 0);
  v_free := greatest(0, v_profile.level - 1 - v_spent);
  if v_free <= 0 then raise exception 'NO_FREE_POINTS'; end if;

  v_alloc := jsonb_set(v_alloc, ARRAY[p_stat], to_jsonb(coalesce((v_alloc->>p_stat)::integer, 0) + 1), true);
  v_attrs := public.internal_total_attributes(v_profile.hero_class, v_profile.equipped, v_alloc, v_profile.buffs, coalesce(v_profile.metrics, '{}'::jsonb));
  v_max_hp := public.internal_expected_max_hp(v_profile.level, (v_attrs->>'con')::integer);
  v_max_mp := public.internal_expected_max_mp(v_profile.level, (v_attrs->>'int')::integer);

  update public.profiles
  set allocated_stats = v_alloc,
      max_hp = v_max_hp,
      hp = least(v_max_hp, hp + greatest(0, v_max_hp - max_hp)),
      max_mp = v_max_mp,
      mp = least(mp, v_max_mp)
  where id = v_uid returning * into v_profile;

  return jsonb_build_object('profile', to_jsonb(v_profile));
end;
$$;

revoke all on function public.allocate_stat(text) from public;
grant execute on function public.allocate_stat(text) to authenticated;

create or replace function public.choose_hero_class(p_class text)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_uid uuid := auth.uid();
  v_profile public.profiles%rowtype;
  v_class record;
  v_attrs jsonb;
  v_max_mp integer;
  v_label text;
begin
  if v_uid is null then raise exception 'UNAUTHENTICATED'; end if;
  perform set_config('habitquest.trusted_rpc', 'on', true);

  select * into v_class from public.game_classes where id = p_class and is_selectable = true;
  if not found then raise exception 'INVALID_CLASS'; end if;

  select * into v_profile from public.profiles where id = v_uid for update;
  if not found then raise exception 'PROFILE_NOT_FOUND'; end if;

  if v_profile.level < v_class.unlock_level then
    if v_class.unlock_level = 5 then
      raise exception 'CLASS_REQUIRES_LEVEL_5';
    end if;
    raise exception 'CLASS_REQUIRES_LEVEL';
  end if;

  if v_class.parent_class_id is not null and v_profile.hero_class <> v_class.parent_class_id then
    raise exception 'CLASS_ALREADY_LOCKED';
  end if;

  v_attrs := public.internal_total_attributes(p_class, v_profile.equipped, v_profile.allocated_stats, v_profile.buffs, coalesce(v_profile.metrics, '{}'::jsonb));
  v_max_mp := public.internal_expected_max_mp(v_profile.level, (v_attrs->>'int')::integer);

  update public.profiles
  set hero_class = p_class,
      max_hp = public.internal_expected_max_hp(v_profile.level, (v_attrs->>'con')::integer),
      hp = least(public.internal_expected_max_hp(v_profile.level, (v_attrs->>'con')::integer), hp + greatest(0, public.internal_expected_max_hp(v_profile.level, (v_attrs->>'con')::integer) - max_hp)),
      max_mp = v_max_mp,
      mp = least(mp, v_max_mp)
  where id = v_uid returning * into v_profile;

  v_label := v_class.label;
  if v_profile.party_id is not null then
    insert into public.party_messages (party_id, user_id, username, kind, content)
    values (v_profile.party_id, v_uid, 'Sistema', 'system', '🎭 ' || v_profile.username || ' escolheu a classe ' || v_label || '!');
  end if;

  return jsonb_build_object('profile', to_jsonb(v_profile), 'result', jsonb_build_object('classLabel', v_label));
end;
$$;

revoke all on function public.choose_hero_class(text) from public;
grant execute on function public.choose_hero_class(text) to authenticated;

create or replace function public.rebirth_hero()
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_uid uuid := auth.uid();
  v_profile public.profiles%rowtype;
  v_metrics jsonb;
  v_gold_bonus integer;
  v_attrs jsonb;
  v_max_mp integer;
  v_peak integer;
begin
  if v_uid is null then raise exception 'UNAUTHENTICATED'; end if;
  perform set_config('habitquest.trusted_rpc', 'on', true);

  select * into v_profile from public.profiles where id = v_uid for update;
  if not found then raise exception 'PROFILE_NOT_FOUND'; end if;

  if v_profile.level < 50 then raise exception 'REBIRTH_REQUIRES_LEVEL_50'; end if;

  -- +50 GP apenas no 1o Renascimento para fechar loop de farm de GP; peakLevel preserva o maior nivel para Catch-Up!
  v_gold_bonus := case when coalesce(v_profile.rebirths, 0) = 0 then 50 else 0 end;
  v_metrics := coalesce(v_profile.metrics, '{}'::jsonb);
  v_peak := greatest(v_profile.level, coalesce((v_metrics->>'peakLevel')::integer, v_profile.level));
  v_metrics := jsonb_set(v_metrics, '{peakLevel}', to_jsonb(v_peak), true);
  if v_gold_bonus > 0 then
    v_metrics := jsonb_set(v_metrics, '{totalGoldEarned}', to_jsonb(coalesce((v_metrics->>'totalGoldEarned')::integer, 0) + v_gold_bonus), true);
  end if;
  v_metrics := jsonb_set(v_metrics, '{postureState}', '{"guardCharges":0,"critGuarantee":false,"shadowCharges":0}'::jsonb, true);
  v_metrics := jsonb_set(v_metrics, '{statusEffects}', '[]'::jsonb, true);

  v_attrs := public.internal_total_attributes('apprentice', v_profile.equipped, '{"str":0,"int":0,"con":0,"per":0}'::jsonb, '{"str":0,"int":0,"con":0,"per":0}'::jsonb, v_metrics);
  v_max_mp := public.internal_expected_max_mp(1, (v_attrs->>'int')::integer);

  update public.profiles
  set
    level = 1,
    hp = least(50, public.internal_expected_max_hp(1, (v_attrs->>'con')::integer)),
    max_hp = public.internal_expected_max_hp(1, (v_attrs->>'con')::integer),
    mp = least(30, v_max_mp), max_mp = v_max_mp,
    xp = 0, xp_to_next = 350, gold = gold + v_gold_bonus,
    hero_class = 'apprentice',
    buffs = '{"str":0,"int":0,"con":0,"per":0}'::jsonb,
    allocated_stats = '{"str":0,"int":0,"con":0,"per":0}'::jsonb,
    rebirths = coalesce(rebirths, 0) + 1,
    metrics = v_metrics
  where id = v_uid returning * into v_profile;

  if v_profile.party_id is not null then
    insert into public.party_messages (party_id, user_id, username, kind, content)
    values (
      v_profile.party_id, v_uid, 'Sistema', 'system',
      '🌟 ' || v_profile.username || ' renasceu no Nível 1 como Aprendiz' ||
      case when v_gold_bonus > 0 then ' (+50 GP)!' else '!' end
    );
  end if;

  return jsonb_build_object('profile', to_jsonb(v_profile), 'result', jsonb_build_object('goldBonus', v_gold_bonus));
end;
$$;

revoke all on function public.rebirth_hero() from public;
grant execute on function public.rebirth_hero() to authenticated;


-- ============================================================================
-- ROW LEVEL SECURITY (RLS) E PRIVILÉGIOS RESTRITOS
-- ============================================================================

alter table public.profiles enable row level security;
alter table public.parties enable row level security;
alter table public.party_messages enable row level security;
alter table public.party_boss_defeats enable row level security;
alter table public.boss_contributions enable row level security;
alter table public.player_grants enable row level security;

-- Revoga privilégios amplos; apenas colunas visuais de profiles e chat de party_messages são graváveis diretamente
revoke insert, update, delete on public.profiles from anon, authenticated;
grant select on public.profiles to authenticated;
grant update (appearance, costume, use_costume) on public.profiles to authenticated;

revoke insert, update, delete on public.parties from anon, authenticated;
grant select on public.parties to authenticated;

revoke insert, update, delete on public.party_messages from anon;
revoke update, delete on public.party_messages from authenticated;
grant select, insert on public.party_messages to authenticated;

revoke insert, update, delete on public.party_boss_defeats from anon, authenticated;
grant select on public.party_boss_defeats to authenticated;

revoke insert, update, delete on public.boss_contributions from anon, authenticated;
grant select on public.boss_contributions to authenticated;

revoke insert, update, delete on public.player_grants from anon, authenticated;
grant select on public.player_grants to authenticated;

-- Policies: Profiles
drop policy if exists "Perfis visíveis para usuários autenticados" on public.profiles;
drop policy if exists "Perfis visíveis na mesma party" on public.profiles;
create policy "Perfis visíveis na mesma party"
  on public.profiles for select to authenticated
  using (id = auth.uid() or party_id = public.current_user_party_id());

drop policy if exists "Usuário insere o próprio perfil" on public.profiles;
drop policy if exists "Usuário edita apenas o próprio perfil" on public.profiles;
create policy "Usuário edita apenas cosméticos do próprio perfil"
  on public.profiles for update to authenticated
  using (auth.uid() = id)
  with check (auth.uid() = id);

-- Policies: Parties
drop policy if exists "Parties visíveis para usuários autenticados" on public.parties;
drop policy if exists "Membros veem apenas a própria party" on public.parties;
create policy "Membros veem apenas a própria party"
  on public.parties for select to authenticated
  using (id = public.current_user_party_id());

drop policy if exists "Usuários autenticados podem criar party" on public.parties;
drop policy if exists "Membros da party podem atualizar estado do boss" on public.parties;

-- Policies: Party Messages
drop policy if exists "Membros leem mensagens da própria party" on public.party_messages;
create policy "Membros leem mensagens da própria party"
  on public.party_messages for select to authenticated
  using (party_id = public.current_user_party_id());

drop policy if exists "Membros enviam mensagens na própria party" on public.party_messages;
drop policy if exists "Membros enviam apenas chat proprio na party" on public.party_messages;
create policy "Membros enviam apenas chat proprio na party"
  on public.party_messages for insert to authenticated
  with check (
    auth.uid() = user_id
    and kind = 'chat'
    and party_id = public.current_user_party_id()
  );

-- Policies: Boss Defeats, Contributions & Player Grants
drop policy if exists "Membros leem derrotas da party" on public.party_boss_defeats;
create policy "Membros leem derrotas da party"
  on public.party_boss_defeats for select to authenticated
  using (party_id = public.current_user_party_id());

drop policy if exists "Membros leem contribuicoes da party" on public.boss_contributions;
create policy "Membros leem contribuicoes da party"
  on public.boss_contributions for select to authenticated
  using (party_id = public.current_user_party_id());

drop policy if exists "Jogador le apenas proprias concessoes" on public.player_grants;
create policy "Jogador le apenas proprias concessoes"
  on public.player_grants for select to authenticated
  using (auth.uid() = user_id);

-- Habilitar Realtime (idempotente)
alter table public.parties replica identity full;
alter table public.profiles replica identity full;
alter table public.party_messages replica identity full;
alter table public.party_boss_defeats replica identity full;

do $$
begin
  if not exists (select 1 from pg_publication_tables where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = 'party_messages') then
    alter publication supabase_realtime add table public.party_messages;
  end if;
  if not exists (select 1 from pg_publication_tables where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = 'parties') then
    alter publication supabase_realtime add table public.parties;
  end if;
  if not exists (select 1 from pg_publication_tables where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = 'profiles') then
    alter publication supabase_realtime add table public.profiles;
  end if;
  if not exists (select 1 from pg_publication_tables where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = 'party_boss_defeats') then
    alter publication supabase_realtime add table public.party_boss_defeats;
  end if;
end $$;
