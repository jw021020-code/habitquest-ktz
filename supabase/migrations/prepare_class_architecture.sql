-- Migration: v2.0.3.1 — Correção de divergências técnicas + Preparação arquitetural de Classes/Evoluções e Status Effects
-- Idempotente: pode ser executada com segurança em projetos Supabase existentes.

-- 1. Coluna genérica status_effects em public.parties
alter table public.parties
  add column if not exists status_effects jsonb not null default '[]'::jsonb;

-- 2. Catálogo de Classes (suporte a family, parent_class_id, tier, unlock_level)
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

-- 3. Catálogo de Skills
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
  ('ethereal_wave', 'wizard', 'Onda Etérea', 24, 2, true, 'heal'),
  ('curse_weakness', 'wizard', 'Maldição da Fraqueza', 20, null, true, 'buff'),
  ('focused_flame', 'wizard', 'Chama Concentrada', 34, null, false, 'damage')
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

-- 4. Helper de família de classe para afinidade de equipamentos (+50% herdado por evoluções)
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

-- 5. Atualiza versão mínima exigida para 2.0.3.1 (execute após deploy da Vercel)
insert into public.app_config (id, min_client_info)
values ('global', 'habitquest-ktz/2.0.3.1')
on conflict (id) do update
set min_client_info = excluded.min_client_info,
    updated_at = now();
