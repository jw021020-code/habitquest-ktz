-- ============================================================================
-- HabitQuest KTZ — Migration v3.1.0
-- Rebalanceamento Econômico, Resistência Dinâmica de Bosses (#27+),
-- Marcos de Fase (75%/50%/25%), Anti-Freeloading Gentil, MP Linear (sem teto)
-- e Hotfixes P0 (Roleta 0..100 + Aceleração de Expedição de Universos).
-- Script 100% idempotente para execução direta no Supabase SQL Editor.
-- ============================================================================

-- 1. Novas colunas estruturais (idempotente)
alter table public.boss_contributions
  add column if not exists real_habits integer not null default 0;

alter table public.parties
  add column if not exists boss_phases_triggered integer[] not null default array[]::integer[];

-- Garante elegibilidade retroativa para quem já bateu no Boss atual (#26) antes da v3.1.0
update public.boss_contributions bc
set real_habits = 1
from public.parties pt
where bc.boss_instance_id = pt.boss_instance_id
  and bc.real_habits = 0
  and (bc.damage > 0 or bc.assist > 0);

-- 2. Funções Auxiliares v3.1.0
create or replace function public.internal_skill_level_scale(p_level integer)
returns numeric
language sql
immutable
set search_path = public, pg_temp
as $$
  select 1.0 + (public.internal_level_scale(p_level) - 1.0) * 0.35;
$$;

revoke all on function public.internal_skill_level_scale(integer) from public, anon, authenticated;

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
    return round((v_mins * 0.095)::numeric, 2);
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
      else v_mult := 0.50;
      end if;
      return round((v_km * round(v_mult::numeric, 3))::numeric, 2);
    end if;
    return round((v_km / 3.0)::numeric, 2);
  end if;

  if v_km > 0 and v_mins > 0 then
    v_pace := v_mins / v_km;
    if v_pace <= 4.0 then v_mult := 1.35;
    elsif v_pace <= 5.0 then v_mult := 1.35 + ((v_pace - 4.0) / 1.0) * (1.20 - 1.35);
    elsif v_pace <= 6.0 then v_mult := 1.20 + ((v_pace - 5.0) / 1.0) * (1.05 - 1.20);
    elsif v_pace <= 7.5 then v_mult := 1.05 + ((v_pace - 6.0) / 1.5) * (0.90 - 1.05);
    elsif v_pace <= 9.0 then v_mult := 0.90 + ((v_pace - 7.5) / 1.5) * (0.75 - 0.90);
    elsif v_pace <= 12.0 then v_mult := 0.75 + ((v_pace - 9.0) / 3.0) * (0.50 - 0.75);
    elsif v_pace <= 15.0 then v_mult := 0.50 + ((v_pace - 12.0) / 3.0) * (0.45 - 0.50);
    else v_mult := 0.45;
    end if;
    return round((v_km * round(v_mult::numeric, 3))::numeric, 2);
  end if;

  return round((v_km * case when v_type = 'walking' then 0.5 else 1.0 end)::numeric, 2);
end;
$$;

revoke all on function public.internal_cardio_km_eq(jsonb) from public, anon, authenticated;

create or replace function public.internal_effective_cardio_km(
  p_entry_km numeric,
  p_today_before numeric default 0
)
returns numeric
language plpgsql
immutable
set search_path = public, pg_temp
as $$
declare
  v_start numeric := greatest(0, coalesce(p_today_before, 0));
  v_delta numeric := greatest(0, coalesce(p_entry_km, 0));
  v_end numeric;
  v_seg1 numeric;
  v_seg2 numeric;
  v_seg3 numeric;
begin
  if v_delta <= 0 then
    return 0;
  end if;
  v_end := v_start + v_delta;
  v_seg1 := greatest(0, least(v_end, 4.0) - least(v_start, 4.0));
  v_seg2 := greatest(0, least(v_end, 8.0) - least(greatest(v_start, 4.0), 8.0));
  v_seg3 := greatest(0, v_end - greatest(v_start, 8.0));
  return round((v_seg1 * 1.0 + v_seg2 * 0.6 + v_seg3 * 0.3)::numeric, 3);
end;
$$;

revoke all on function public.internal_effective_cardio_km(numeric, numeric) from public, anon, authenticated;

create or replace function public.internal_effort_drop_chance(
  p_total_per integer,
  p_effort_factor numeric,
  p_deck_drop_pct numeric default 0
)
returns numeric
language plpgsql
immutable
set search_path = public, pg_temp
as $$
declare
  v_base numeric := public.internal_drop_chance(p_total_per, p_deck_drop_pct);
  v_scale numeric := least(1.5::numeric, greatest(0.05::numeric, greatest(0::numeric, coalesce(p_effort_factor, 0)) / 1.5));
begin
  return least(0.50::numeric, v_base * v_scale);
end;
$$;

revoke all on function public.internal_effort_drop_chance(integer, numeric, numeric) from public, anon, authenticated;

create or replace function public.internal_guild_active_count(p_party_id uuid)
returns integer
language plpgsql
stable
set search_path = public, pg_temp
as $$
declare
  v_cnt integer := 5;
  v_cutoff timestamptz := now() - interval '7 days';
begin
  if p_party_id is null then
    return 5;
  end if;

  select count(distinct p.id) into v_cnt
  from public.profiles p
  where p.party_id = p_party_id
    and (
      exists (
        select 1
        from jsonb_array_elements(case when jsonb_typeof(p.study_entries) = 'array' then p.study_entries else '[]'::jsonb end) s
        where public.internal_safe_timestamptz(s->>'loggedAt') >= v_cutoff
      )
      or exists (
        select 1
        from jsonb_array_elements(case when jsonb_typeof(p.workout_entries) = 'array' then p.workout_entries else '[]'::jsonb end) w
        where public.internal_safe_timestamptz(w->>'loggedAt') >= v_cutoff
      )
    );

  return greatest(5, coalesce(v_cnt, 5));
end;
$$;

revoke all on function public.internal_guild_active_count(uuid) from public, anon, authenticated;

-- 3. Defesas & HP Dinâmico de Bosses (v3.1.0 — entra em vigor no #27+)
create or replace function public.internal_boss_defenses(p_archetype text, p_stage integer)
returns table (
  physical_armor integer,
  magic_resist integer
)
language plpgsql
immutable
set search_path = public, pg_temp
as $$
declare
  v_safe_stage integer := greatest(1, coalesce(p_stage, 1));
  v_stage_in_cycle integer := ((v_safe_stage - 1) % 101) + 1;
  v_cycle integer := floor((v_safe_stage - 1)::numeric / 101.0)::integer;
  v_cycle_mult numeric := 1.0 + v_cycle * 0.10;
  v_base_arm numeric := 35;
  v_base_rm numeric := 35;
begin
  if p_archetype = 'armored' then
    v_base_arm := round((40.0 + v_stage_in_cycle * 1.5)::numeric);
    v_base_rm := round((15.0 + v_stage_in_cycle * 0.5)::numeric);
  elsif p_archetype = 'arcane' then
    v_base_arm := round((15.0 + v_stage_in_cycle * 0.5)::numeric);
    v_base_rm := round((40.0 + v_stage_in_cycle * 1.5)::numeric);
  elsif p_archetype = 'colossus' then
    v_base_arm := round((40.0 + v_stage_in_cycle * 1.4)::numeric);
    v_base_rm := round((40.0 + v_stage_in_cycle * 1.4)::numeric);
  else
    v_base_arm := round((35.0 + v_stage_in_cycle * 1.3)::numeric);
    v_base_rm := round((35.0 + v_stage_in_cycle * 1.3)::numeric);
  end if;

  physical_armor := least(180, greatest(0, round((v_base_arm * v_cycle_mult)::numeric)::integer));
  magic_resist := least(180, greatest(0, round((v_base_rm * v_cycle_mult)::numeric)::integer));
  return next;
end;
$$;

revoke all on function public.internal_boss_defenses(text, integer) from public, anon, authenticated;

drop function if exists public.internal_progressive_boss(integer) cascade;
drop function if exists public.internal_progressive_boss(integer, integer) cascade;
create or replace function public.internal_progressive_boss(
  p_stage integer,
  p_active_members integer default 5
)
returns table (
  boss_id text,
  boss_name text,
  boss_sprite text,
  max_hp integer,
  attack integer,
  reward_gold integer,
  reward_xp integer,
  drop_count integer,
  physical_armor integer,
  magic_resist integer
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
  v_def record;
  v_active_mult numeric := greatest(1.0::numeric, greatest(1, coalesce(p_active_members, 5))::numeric / 5.0);
begin
  select count(*) into v_total from public.game_boss_catalog;
  if v_total <= 0 then
    raise exception 'CATALOG_MISSING: game_boss_catalog vazio.';
  end if;
  v_idx := (v_safe_stage - 1) % v_total;
  v_cycle := floor((v_safe_stage - 1)::numeric / v_total)::integer;

  select * into v_base from public.game_boss_catalog where idx = v_idx;
  select * into v_def from public.internal_boss_defenses(coalesce(v_base.defense_archetype, 'balanced'), v_safe_stage);

  boss_id := v_base.id;
  boss_name := case when v_cycle > 0 then v_base.name || ' (Ciclo ' || (v_cycle + 1) || ')' else v_base.name end;
  boss_sprite := v_base.sprite;
  max_hp := round((((5000.0 + v_safe_stage * 320.0) * (1.0 + 0.55 * v_cycle) * v_active_mult) / 100.0)::numeric)::integer * 100;
  attack := round(((v_base.attack + floor(v_idx * 0.18)) * (1.0 + v_cycle * 0.25))::numeric)::integer;
  reward_gold := round((v_base.reward_gold * 2.5 * (1.0 + v_cycle * 0.4))::numeric)::integer;
  reward_xp := round((v_base.reward_xp * 1.5 * (1.0 + v_cycle * 0.35))::numeric)::integer;
  drop_count := greatest(2, v_base.drop_count + 1);
  physical_armor := v_def.physical_armor;
  magic_resist := v_def.magic_resist;
  return next;
end;
$$;

revoke all on function public.internal_progressive_boss(integer, integer) from public, anon, authenticated;

drop function if exists public.internal_boss_at_index_cycle(integer, integer) cascade;
drop function if exists public.internal_boss_at_index_cycle(integer, integer, integer) cascade;
create or replace function public.internal_boss_at_index_cycle(
  p_index integer,
  p_cycle integer,
  p_active_members integer default 5
)
returns table (
  target_stage integer,
  boss_id text,
  boss_name text,
  boss_sprite text,
  max_hp integer,
  attack integer,
  reward_gold integer,
  reward_xp integer,
  drop_count integer,
  physical_armor integer,
  magic_resist integer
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
    b.boss_id, b.boss_name, b.boss_sprite, b.max_hp, b.attack, b.reward_gold, b.reward_xp, b.drop_count, b.physical_armor, b.magic_resist
  from public.internal_progressive_boss(target_stage, p_active_members) b;
end;
$$;

revoke all on function public.internal_boss_at_index_cycle(integer, integer, integer) from public, anon, authenticated;

-- 4. Recalibração de MP em Vitória de Boss (+8/+12) e Level Up (+14/+18)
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
  v_is_wizard boolean := public.internal_class_family(p_hero_class) = 'wizard';
  v_boss_mp_restore integer := case when v_is_wizard then 12 else 8 end;
  v_level_mp_restore integer := case when v_is_wizard then 18 else 14 end;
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

-- 5. Anti-Freeloading Gentil (0 XP para Ausente) & Marcos de Fase (75%/50%/25%)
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
      'xp', 0, 'gold', 0, 'drops', 0, 'equipMode', 'none'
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

drop function if exists public.internal_apply_boss_damage(uuid, uuid, text, integer, integer, text) cascade;
drop function if exists public.internal_apply_boss_damage(uuid, uuid, text, integer, integer, text, boolean) cascade;
create or replace function public.internal_apply_boss_damage(
  p_party_id uuid,
  p_user_id uuid,
  p_username text,
  p_damage integer,
  p_assist integer,
  p_source_label text,
  p_is_real_habit boolean default false
)
returns jsonb
language plpgsql
set search_path = public, pg_temp
as $$
declare
  v_party public.parties%rowtype;
  v_rem_dmg integer := greatest(0, coalesce(p_damage, 0));
  v_assist integer := greatest(0, coalesce(p_assist, 0));
  v_habit_inc integer := case when coalesce(p_is_real_habit, false) then 1 else 0 end;
  v_defeat_id uuid;
  v_defeated_ids uuid[] := ARRAY[]::uuid[];
  v_last_boss_name text := '';
  v_next_stage integer;
  v_next_boss record;
  v_new_inst uuid;
  v_iter integer := 0;
  v_active_cnt integer := 5;
  v_new_hp integer;
  v_phases integer[];
  v_phase integer;
  v_phase_rewarded integer;
begin
  select * into v_party from public.parties where id = p_party_id for update;
  if not found then
    return jsonb_build_object('defeated', false, 'defeatIds', '[]'::jsonb, 'party', null);
  end if;

  if v_rem_dmg <= 0 and v_assist <= 0 and v_habit_inc <= 0 then
    return jsonb_build_object('defeated', false, 'defeatIds', '[]'::jsonb, 'party', to_jsonb(v_party));
  end if;

  if v_rem_dmg <= 0 and (v_assist > 0 or v_habit_inc > 0) then
    insert into public.boss_contributions (boss_instance_id, party_id, user_id, damage, assist, real_habits, updated_at)
    values (v_party.boss_instance_id, p_party_id, p_user_id, 0, v_assist, v_habit_inc, now())
    on conflict (boss_instance_id, user_id) do update
      set assist = public.boss_contributions.assist + excluded.assist,
          real_habits = public.boss_contributions.real_habits + excluded.real_habits,
          updated_at = now();
    return jsonb_build_object('defeated', false, 'defeatIds', '[]'::jsonb, 'party', to_jsonb(v_party));
  end if;

  loop
    v_iter := v_iter + 1;
    exit when v_iter > 5 or v_rem_dmg <= 0;

    insert into public.boss_contributions (boss_instance_id, party_id, user_id, damage, assist, real_habits, updated_at)
    values (
      v_party.boss_instance_id,
      p_party_id,
      p_user_id,
      least(v_rem_dmg, greatest(1, v_party.boss_hp)),
      case when v_iter = 1 then v_assist else 0 end,
      case when v_iter = 1 then v_habit_inc else 0 end,
      now()
    )
    on conflict (boss_instance_id, user_id) do update
      set damage = public.boss_contributions.damage + excluded.damage,
          assist = public.boss_contributions.assist + excluded.assist,
          real_habits = public.boss_contributions.real_habits + excluded.real_habits,
          updated_at = now();

    if v_party.boss_hp - v_rem_dmg > 0 then
      v_new_hp := v_party.boss_hp - v_rem_dmg;
      v_phases := coalesce(v_party.boss_phases_triggered, array[]::integer[]);

      -- Marcos de Fase (75% / 50% / 25% HP): +15 GP e +10% STA aos participantes elegíveis
      foreach v_phase in array array[75, 50, 25] loop
        if (v_new_hp::numeric / greatest(1, v_party.boss_max_hp)::numeric) * 100.0 <= v_phase
           and not (v_phase = any(v_phases)) then
          v_phases := array_append(v_phases, v_phase);

          update public.profiles pr
          set
            gold = pr.gold + 15,
            hp = least(pr.max_hp, pr.hp + greatest(5, round((pr.max_hp * 0.10)::numeric)::integer)),
            metrics = jsonb_set(
              coalesce(pr.metrics, '{}'::jsonb),
              '{totalGoldEarned}',
              to_jsonb(coalesce((pr.metrics->>'totalGoldEarned')::integer, 0) + 15),
              true
            )
          where pr.party_id = p_party_id
            and exists (
              select 1 from public.boss_contributions bc
              where bc.boss_instance_id = v_party.boss_instance_id
                and bc.user_id = pr.id
                and bc.real_habits > 0
            );
          get diagnostics v_phase_rewarded = row_count;

          insert into public.party_messages (party_id, user_id, username, kind, content)
          values (
            p_party_id,
            p_user_id,
            'Sistema',
            'system',
            '🔥 Marco de Fase (' || v_phase || '% HP) atingido em ' || v_party.boss_name || '! ' || v_phase_rewarded || ' membro(s) elegível(is) receberam +15 GP e +10% STA!'
          );
        end if;
      end loop;

      update public.parties
      set
        boss_hp = v_new_hp,
        boss_phases_triggered = v_phases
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
      v_active_cnt := public.internal_guild_active_count(p_party_id);
      select * into v_next_boss from public.internal_progressive_boss(v_next_stage, v_active_cnt);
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
        physical_armor = v_next_boss.physical_armor,
        magic_resist = v_next_boss.magic_resist,
        boss_vulnerable = false,
        boss_weakened = false,
        status_effects = '[]'::jsonb,
        boss_phases_triggered = array[]::integer[]
      where id = p_party_id
      returning * into v_party;

      update public.profiles
      set metrics = jsonb_set(coalesce(metrics, '{}'::jsonb), '{furyStacks}', '0'::jsonb, true)
      where party_id = p_party_id;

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

revoke all on function public.internal_apply_boss_damage(uuid, uuid, text, integer, integer, text, boolean) from public, anon, authenticated;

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
  v_active_cnt integer := 5;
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

  v_active_cnt := public.internal_guild_active_count(v_party.id);
  select * into v_chosen from public.internal_boss_at_index_cycle(p_boss_index, p_cycle, v_active_cnt);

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
    physical_armor = v_chosen.physical_armor,
    magic_resist = v_chosen.magic_resist,
    boss_vulnerable = false,
    boss_weakened = false,
    status_effects = '[]'::jsonb,
    boss_phases_triggered = array[]::integer[]
  where id = v_party.id
  returning * into v_party;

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
              '{currentBossRealHabits}', '0'::jsonb, true
            ),
            '{bossStageHistory}',
            coalesce(metrics->'bossStageHistory', '{}'::jsonb) - (v_chosen.target_stage::text),
            true
          ),
          '{postureState}', '{"guardCharges":0,"critGuarantee":false,"shadowCharges":0}'::jsonb, true
        ),
        '{statusEffects}', '[]'::jsonb, true
      ),
      '{furyStacks}', '0'::jsonb, true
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
  v_real_habits integer;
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
  v_is_eligible boolean;
  v_mp_restore_label text;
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
  v_mp_restore_label := case when public.internal_class_family(v_profile.hero_class) = 'wizard' then '+12 MP' else '+8 MP' end;

  for v_defeat in
    select * from public.party_boss_defeats
    where party_id = v_profile.party_id
      and defeated_at >= v_profile.created_at
      and not (v_claimed ? id::text)
      and (p_only_defeat_ids is null or id = any(p_only_defeat_ids))
    order by defeated_at asc
    limit 20
  loop
    select damage, assist, real_habits into v_contrib
    from public.boss_contributions
    where boss_instance_id = v_defeat.boss_instance_id and user_id = p_user_id;

    v_dmg := coalesce(v_contrib.damage, 0);
    v_assist := coalesce(v_contrib.assist, 0);
    v_real_habits := coalesce(v_contrib.real_habits, 0);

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

    -- Anti-freeloading gentil v3.1.0: requer ≥1 hábito real no ciclo do Boss (ou dano pré-v3.1.0 no estágio <= 26)
    v_is_eligible := (v_real_habits > 0) or (v_defeat.boss_stage <= 26 and (v_dmg > 0 or v_assist > 0));
    if not v_is_eligible then
      v_dmg := 0;
      v_assist := 0;
    end if;

    v_reward := public.internal_boss_contrib_reward(v_dmg, v_defeat.boss_max_hp, v_defeat.reward_xp, v_defeat.reward_gold, v_assist);
    v_attrs := public.internal_total_attributes(v_profile.hero_class, v_profile.equipped, v_profile.allocated_stats, v_cur_buffs, v_metrics);

    v_res := public.internal_grant_xp_and_resources(
      v_cur_level, v_cur_xp, v_cur_hp, v_cur_max_hp, v_cur_mp, v_cur_max_mp, v_cur_gold,
      v_cur_buffs, coalesce((v_attrs->>'int')::integer, 0),
      (v_reward->>'xp')::integer, (v_reward->>'gold')::integer,
      false, v_is_eligible, true,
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
        ' (' || (v_reward->>'badge') || ' · ' || round((v_reward->>'damagePct')::numeric, 1) || '%)! +' ||
        (v_reward->>'gold') || ' GP, +' || (v_reward->>'xp') || ' XP, +' || (v_reward->>'drops') || ' Ovo/Poção' ||
        case when v_gear is not null then ' · 🎁 ' || (v_gear->>'label') else '' end ||
        ', +25% STA / ' || v_mp_restore_label || '! Próximo: #' || v_party.boss_stage || ' ' || v_party.boss_name || ' (' || v_party.boss_max_hp || ' HP).'
      );
      if coalesce((v_res->>'leveledUp')::boolean, false) then
        insert into public.party_messages (party_id, user_id, username, kind, content)
        values (v_profile.party_id, p_user_id, 'Sistema', 'system', '🎉 ' || v_profile.username || ' alcançou o Nível ' || v_cur_level || '!');
      end if;
    end if;
  end loop;

  if v_claimed_cnt = 0 and p_only_defeat_ids is null then
    if coalesce(v_metrics->>'currentBossInstanceId', '') <> v_party.boss_instance_id::text then
      v_cur_buffs := '{"str":0,"int":0,"con":0,"per":0}'::jsonb;
      v_metrics := jsonb_set(v_metrics, '{postureState}', '{"guardCharges":0,"critGuarantee":false,"shadowCharges":0}'::jsonb, true);
      v_metrics := jsonb_set(v_metrics, '{currentBossStage}', to_jsonb(v_party.boss_stage), true);
      v_metrics := jsonb_set(v_metrics, '{currentBossInstanceId}', to_jsonb(v_party.boss_instance_id::text), true);
      v_metrics := jsonb_set(v_metrics, '{currentBossDamage}', '0'::jsonb, true);
      v_metrics := jsonb_set(v_metrics, '{currentBossAssist}', '0'::jsonb, true);
      v_metrics := jsonb_set(v_metrics, '{currentBossRealHabits}', '0'::jsonb, true);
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
  v_metrics := jsonb_set(v_metrics, '{currentBossRealHabits}', '0'::jsonb, true);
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

-- 6. log_workout_entry (v3.1.0: Musc 92 XP, Cárdio 21 XP com curva suave, MP linear sem teto, Hotfix Roleta + Universos)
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
  v_eff_km numeric := 0;
  v_metrics jsonb;
  v_attrs jsonb;
  v_deck jsonb;
  v_boss_attack integer := 12;
  v_boss_stage integer := 1;
  v_boss_vuln boolean := false;
  v_boss_weak boolean := false;
  v_party_effects jsonb := '[]'::jsonb;
  v_catchup numeric := 1.0;
  v_base_xp numeric;
  v_base_gold numeric;
  v_base_dmg numeric;
  v_effort_scale numeric;
  v_drop_effort numeric;
  v_posture jsonb;
  v_guard integer;
  v_crit_guar boolean;
  v_shadow integer;
  v_level_scale numeric;
  v_exhaust_mult numeric;
  v_vuln_mult numeric;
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
  v_active_uni text;
  v_boost_ms bigint;
  v_prev_ms bigint;
  v_next_ms bigint;
  v_prev_ready integer := 0;
  v_next_ready integer := 0;
  v_newly_ready integer := 0;
  v_label text;
  v_boss_res jsonb;
  v_claim_res jsonb;
  v_prev_inst_id text;
  v_defeated_ids uuid[];
  v_guard_assist integer := 0;
  v_workout_fury_mult numeric := 1.0;
  v_family text;
  v_is_valid_physical boolean := false;
  v_effort_charges integer := 0;
  v_fury_stacks integer := 0;
  v_fury_mult numeric := 1.0;
  v_passive_day text;
  v_passive_counts jsonb;
begin
  if v_uid is null then raise exception 'UNAUTHENTICATED'; end if;
  perform set_config('habitquest.trusted_rpc', 'on', true);

  if not v_cardio and not v_musc then
    raise exception 'INVALID_WORKOUT: Selecione musculação ou cárdio.';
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

  v_entry := jsonb_strip_nulls(jsonb_build_object(
    'id', gen_random_uuid()::text,
    'cardio', v_cardio,
    'musculacao', v_musc,
    'cardioType', case when v_cardio then v_ctype else null end,
    'km', case when v_cardio and v_ctype <> 'hiit' then v_km else null end,
    'durationMinutes', case when v_cardio then v_dur else null end,
    'muscleGroup', case when v_musc then nullif(left(trim(coalesce(p_muscle_group, '')), 80), '') else null end,
    'notes', nullif(left(trim(coalesce(p_notes, '')), 160), ''),
    'createdAt', to_char(v_now at time zone 'America/Sao_Paulo', 'DD/MM/YYYY, HH24:MI:SS'),
    'loggedAt', v_now::text,
    'rewardApplied', true
  ));

  v_km_eq := case when v_cardio then least(22.5::numeric, greatest(0::numeric, public.internal_cardio_km_eq(v_entry))) else 0::numeric end;
  if v_cardio and not v_musc and v_km_eq <= 0 then
    raise exception 'INVALID_CARDIO_KM_EQ';
  end if;
  if v_cardio and (v_today_km_eq + v_km_eq) > 30 then
    raise exception 'DAILY_CARDIO_CAP: Limite diário de 30 km eq. de cárdio atingido.';
  end if;

  v_metrics := coalesce(v_profile.metrics, '{}'::jsonb);
  v_attrs := public.internal_total_attributes(v_profile.hero_class, v_profile.equipped, v_profile.allocated_stats, v_profile.buffs, v_metrics);
  v_deck := v_attrs->'deck';
  v_family := public.internal_class_family(v_profile.hero_class);

  if v_profile.party_id is not null then
    select * into v_party from public.parties where id = v_profile.party_id;
    if found then
      v_boss_attack := v_party.boss_attack;
      v_boss_stage := coalesce(v_party.boss_stage, 1);
      v_boss_vuln := v_party.boss_vulnerable;
      v_boss_weak := v_party.boss_weakened;
      v_party_effects := case when jsonb_typeof(v_party.status_effects) = 'array' then v_party.status_effects else '[]'::jsonb end;
      v_catchup := public.internal_catch_up_mult(v_profile.party_id, v_profile.level, coalesce((v_metrics->>'peakLevel')::integer, v_profile.level));
    end if;
  end if;

  v_eff_km := case when v_cardio then public.internal_effective_cardio_km(v_km_eq, v_today_km_eq) else 0::numeric end;
  v_base_xp := (case when v_musc then 92 else 0 end) + (case when v_cardio then 21 * v_eff_km else 0 end);
  v_base_gold := (case when v_musc then 14 else 0 end) + (case when v_cardio then 4 * v_eff_km else 0 end);
  v_base_dmg := (case when v_musc then 22 else 0 end) + (case when v_cardio then 8 * v_eff_km else 0 end);
  v_mp_gain := (case when v_musc then 5 else 0 end) + (case when v_cardio then greatest(1, round((v_km_eq * 1.4)::numeric)::integer) else 0 end);
  v_effort_scale := least(1.5::numeric, greatest(0.2::numeric, (case when v_musc then 1.0 else 0.0 end) + v_km_eq / 3.0));
  v_drop_effort := (case when v_musc then 1.5 else 0.0 end) + (v_km_eq * 0.35);

  v_posture := coalesce(v_metrics->'postureState', '{"guardCharges":0,"critGuarantee":false,"shadowCharges":0}'::jsonb);
  v_guard := greatest(0, coalesce((v_posture->>'guardCharges')::integer, 0));
  v_crit_guar := coalesce((v_posture->>'critGuarantee')::boolean, false);
  v_shadow := greatest(0, coalesce((v_posture->>'shadowCharges')::integer, 0));

  v_level_scale := public.internal_level_scale(v_profile.level);
  v_exhaust_mult := case when v_profile.hp <= 0 and not v_crit_guar then 0.7 else 1.0 end;
  v_vuln_mult := case when v_boss_vuln then 1.2 else 1.0 end;
  v_crit_chance := public.internal_crit_chance(v_profile.hero_class, (v_attrs->>'str')::integer, (v_attrs->>'per')::integer, v_shadow, (v_deck->>'critChancePct')::numeric);
  v_is_crit := v_crit_guar or (random()::numeric < v_crit_chance);
  v_crit_mult := case
    when v_crit_guar then (case when v_family = 'warrior' then 1.9 else 1.75 end)
    when v_is_crit then (case when v_family = 'warrior' then 1.65 else 1.5 end)
    else 1.0
  end;
  v_workout_fury_mult := case
    when v_crit_guar and v_profile.hero_class = 'berserker' then 1.35
    when v_crit_guar and v_family = 'warrior' then 1.25
    else 1.0
  end;

  v_fury_stacks := least(3, greatest(0, coalesce((v_metrics->>'furyStacks')::integer, 0)));
  if v_profile.hero_class = 'berserker' and v_fury_stacks > 0 then
    v_fury_mult := 1.0 + v_fury_stacks * 0.05;
  end if;

  v_xp_gain := greatest(1, round((v_base_xp * v_level_scale * greatest(1.0, v_catchup))::numeric)::integer);
  v_gold_gain := greatest(1, round((v_base_gold * (1.0 + (v_attrs->>'per')::numeric * 0.02) * (case when v_profile.hero_class = 'treasure_hunter' then 1.2 when v_family = 'rogue' or v_profile.hero_class = 'herald' then 1.1 else 1.0 end) * (case when v_shadow > 0 then (case when v_profile.hero_class = 'treasure_hunter' then 1.3 else 1.15 end) else 1.0 end) * v_crit_mult * v_exhaust_mult * (1.0 + (v_deck->>'goldPct')::numeric / 100.0))::numeric)::integer);
  v_boss_dmg := greatest(1, round((v_base_dmg * (1.0 + (v_attrs->>'str')::numeric * 0.02 + (v_attrs->>'int')::numeric * 0.014 + (v_attrs->>'con')::numeric * 0.012 + (v_attrs->>'per')::numeric * 0.01) * (case when v_family = 'warrior' then 1.05 else 1.0 end) * v_workout_fury_mult * v_fury_mult * v_level_scale * v_crit_mult * v_exhaust_mult * v_vuln_mult * (1.0 + (v_deck->>'bossDamagePct')::numeric / 100.0))::numeric)::integer);

  v_stam_loss := public.internal_compute_stamina_loss(
    v_boss_attack, v_boss_stage, (v_attrs->>'con')::integer, v_profile.hero_class,
    v_boss_weak, v_guard, v_shadow, v_effort_scale,
    greatest(0.7::numeric, 1.0 - (v_deck->>'staminaMitigationPct')::numeric / 100.0),
    v_party_effects
  );

  if v_guard > 0 and v_stam_loss > 0 then
    v_guard_assist := round(((case when v_profile.hero_class = 'guardian' then 24.0 else 18.0 end + (v_attrs->>'con')::numeric * 0.35) * public.internal_skill_level_scale(v_profile.level))::numeric)::integer;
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
    v_xp_gain,
    v_gold_gain,
    false,
    false,
    false,
    (v_attrs->>'con')::integer,
    v_profile.hero_class
  );

  v_stable := coalesce(v_profile.stable, '{"eggs":0,"potions":0,"pets":{}}'::jsonb);
  v_drop_roll := public.internal_effort_drop_chance((v_attrs->>'per')::integer, v_drop_effort, (v_deck->>'dropChancePct')::numeric);
  if random()::numeric <= v_drop_roll then
    if random() < 0.5 then
      v_drop_label := 'Ovo';
      v_stable := jsonb_set(v_stable, '{eggs}', to_jsonb(coalesce((v_stable->>'eggs')::integer, 0) + 1), true);
    else
      v_drop_label := 'Poção de Chocar';
      v_stable := jsonb_set(v_stable, '{potions}', to_jsonb(coalesce((v_stable->>'potions')::integer, 0) + 1), true);
    end if;
  end if;

  -- Hotfix P0 Roleta: escala 0..100 acumulativa idêntica a roulette.ts
  v_roulette := coalesce(v_metrics->'roulette', '{"energy":0,"tokens":0,"pityCounter":0,"totalSpins":0}'::jsonb) - 'energyDayKey';
  if v_now >= '2026-11-27T00:00:00-03:00'::timestamptz then
    v_energy := round(((case when v_musc then 35.0 else 0.0 end) + (case when v_cardio then v_km_eq * 15.0 else 0.0 end))::numeric, 1);
    v_total_energy := coalesce((v_roulette->>'energy')::numeric, 0) + v_energy;
    if v_total_energy >= 100.0 then
      v_tokens_earned := floor(v_total_energy / 100.0)::integer;
      v_total_energy := round((v_total_energy - (v_tokens_earned * 100.0))::numeric, 1);
    else
      v_total_energy := round(v_total_energy::numeric, 1);
    end if;
    v_roulette := jsonb_set(v_roulette, '{tokens}', to_jsonb(coalesce((v_roulette->>'tokens')::integer, 0) + v_tokens_earned), true);
    v_roulette := jsonb_set(v_roulette, '{energy}', to_jsonb(v_total_energy), true);
  end if;

  -- Hotfix P0 Universos: sincroniza e acelera progressByUniverse[activeUniverseId]
  v_uni := public.internal_sync_universe_progress(v_metrics->'universes', v_now_ms);
  v_active_uni := nullif(v_uni->>'activeUniverseId', '');
  if v_active_uni is not null then
    v_boost_ms := round((((case when v_musc then 60.0 else 0.0 end) + (case when v_cardio then v_km_eq * 25.0 else 0.0 end)) * 60000.0)::numeric)::bigint;
    v_prev_ms := greatest(0::bigint, coalesce((v_uni->'progressByUniverse'->>v_active_uni)::bigint, 0));
    v_prev_ready := floor(v_prev_ms / 28800000.0)::integer;
    v_next_ms := least(86400000::bigint, v_prev_ms + v_boost_ms);
    v_next_ready := floor(v_next_ms / 28800000.0)::integer;
    v_newly_ready := greatest(0, v_next_ready - v_prev_ready);
    v_uni := jsonb_set(v_uni, ARRAY['progressByUniverse', v_active_uni], to_jsonb(v_next_ms), true);
    v_uni := jsonb_set(v_uni, '{lastTickAt}', to_jsonb(v_now_ms), true);
  end if;

  if v_stam_loss > 0 then v_guard := greatest(0, v_guard - 1); end if;
  if v_shadow > 0 then v_shadow := greatest(0, v_shadow - 1); end if;
  v_crit_guar := false;

  v_is_valid_physical := v_musc or v_km_eq >= 2.0 or (v_ctype = 'hiit' and v_dur >= 20);
  if coalesce(v_metrics->>'effortChargesDayKey', '') = v_today_key then
    v_effort_charges := coalesce((v_metrics->>'effortCharges')::integer, 0);
  else
    v_effort_charges := 0;
  end if;
  if v_is_valid_physical then
    v_effort_charges := least(2, v_effort_charges + 1);
    v_metrics := public.internal_advance_class_trial(v_metrics, 'workouts', 1);
    if v_profile.hero_class = 'berserker' then
      v_fury_stacks := least(3, v_fury_stacks + 1);
      v_metrics := jsonb_set(v_metrics, '{furyStacks}', to_jsonb(v_fury_stacks), true);
    end if;
    v_passive_day := coalesce(v_metrics->'dailyPassiveTriggers'->>'dayKey', '');
    v_passive_counts := case when v_passive_day = v_today_key then coalesce(v_metrics->'dailyPassiveTriggers'->'counts', '{}'::jsonb) else '{}'::jsonb end;
    if v_profile.hero_class in ('arcane_blade', 'templar', 'war_mage') and coalesce((v_passive_counts->>v_profile.hero_class)::integer, 0) < 2 then
      v_passive_counts := jsonb_set(v_passive_counts, array[v_profile.hero_class], to_jsonb(coalesce((v_passive_counts->>v_profile.hero_class)::integer, 0) + 1), true);
      v_metrics := jsonb_set(v_metrics, '{dailyPassiveTriggers}', jsonb_build_object('dayKey', v_today_key, 'counts', v_passive_counts), true);
    end if;
  end if;
  v_metrics := jsonb_set(v_metrics, '{effortCharges}', to_jsonb(v_effort_charges), true);
  v_metrics := jsonb_set(v_metrics, '{effortChargesDayKey}', to_jsonb(v_today_key), true);

  if v_guard > 0 then v_metrics := public.internal_advance_class_trial(v_metrics, 'guarded_actions', 1); end if;
  if v_shadow > 0 then v_metrics := public.internal_advance_class_trial(v_metrics, 'shadow_actions', 1); end if;
  v_metrics := public.internal_advance_class_trial(v_metrics, 'gold_earned', v_gold_gain);

  v_metrics := jsonb_set(v_metrics, '{tasksCompleted}', to_jsonb(coalesce((v_metrics->>'tasksCompleted')::integer, 0) + 1), true);
  v_metrics := jsonb_set(v_metrics, '{totalGoldEarned}', to_jsonb(coalesce((v_metrics->>'totalGoldEarned')::integer, 0) + v_gold_gain), true);
  v_metrics := jsonb_set(v_metrics, '{peakLevel}', to_jsonb(greatest(coalesce((v_metrics->>'peakLevel')::integer, 1), (v_prog->>'level')::integer)), true);
  if v_is_crit then
    v_metrics := jsonb_set(v_metrics, '{criticalHits}', to_jsonb(coalesce((v_metrics->>'criticalHits')::integer, 0) + 1), true);
  end if;
  v_metrics := jsonb_set(v_metrics, '{postureState}', jsonb_build_object('guardCharges', v_guard, 'critGuarantee', v_crit_guar, 'shadowCharges', v_shadow), true);
  v_metrics := jsonb_set(v_metrics, '{roulette}', v_roulette, true);
  v_metrics := jsonb_set(v_metrics, '{universes}', v_uni, true);
  if v_party.id is not null then
    v_prev_inst_id := coalesce(v_metrics->>'currentBossInstanceId', '');
    v_metrics := jsonb_set(v_metrics, '{totalBossDamage}', to_jsonb(coalesce((v_metrics->>'totalBossDamage')::integer, 0) + v_boss_dmg), true);
    v_metrics := jsonb_set(v_metrics, '{currentBossStage}', to_jsonb(v_party.boss_stage), true);
    v_metrics := jsonb_set(v_metrics, '{currentBossInstanceId}', to_jsonb(v_party.boss_instance_id::text), true);
    v_metrics := jsonb_set(v_metrics, '{currentBossDamage}', to_jsonb(
      (case when v_prev_inst_id = v_party.boss_instance_id::text then coalesce((v_metrics->>'currentBossDamage')::integer, 0) else 0 end) + v_boss_dmg
    ), true);
    v_metrics := jsonb_set(v_metrics, '{currentBossAssist}', to_jsonb(
      (case when v_prev_inst_id = v_party.boss_instance_id::text then coalesce((v_metrics->>'currentBossAssist')::integer, 0) else 0 end) + v_guard_assist
    ), true);
    v_metrics := jsonb_set(v_metrics, '{currentBossRealHabits}', to_jsonb(
      (case when v_prev_inst_id = v_party.boss_instance_id::text then coalesce((v_metrics->>'currentBossRealHabits')::integer, 0) else 0 end) + 1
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
    case when v_musc then (case when v_dur > 0 then 'Musculação (' || v_dur || ' min)' else 'Musculação' end) else null end
  ], null), ' + ');

  if v_party.id is not null then
    insert into public.party_messages (party_id, user_id, username, kind, content)
    values (v_party.id, v_uid, 'Sistema', 'system', '💪 ' || v_profile.username || ' registrou Treino: ' || v_label || '.');

    v_boss_res := public.internal_apply_boss_damage(v_party.id, v_uid, v_profile.username, v_boss_dmg, v_guard_assist, 'Treino: ' || v_label, true);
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

-- 7. log_study_entry (v3.1.0: Estudo 34 XP/30m, Questões 0.06, MP linear sem teto, Drop proporcional, Hotfix Roleta + Universos)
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
  v_boss_stage integer := 1;
  v_boss_vuln boolean := false;
  v_boss_weak boolean := false;
  v_party_effects jsonb := '[]'::jsonb;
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
  v_active_uni text;
  v_boost_ms bigint;
  v_prev_ms bigint;
  v_next_ms bigint;
  v_prev_ready integer := 0;
  v_next_ready integer := 0;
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
  v_family text;
  v_study_eq_mins integer := 0;
  v_effort_charges integer := 0;
  v_effort_gain integer := 0;
  v_passive_day text;
  v_passive_counts jsonb;
  v_oracle_heal integer := 0;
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

  v_metrics := coalesce(v_profile.metrics, '{}'::jsonb);
  v_family := public.internal_class_family(v_profile.hero_class);

  if v_profile.party_id is not null then
    select * into v_party from public.parties where id = v_profile.party_id;
    if found then
      v_boss_attack := v_party.boss_attack;
      v_boss_stage := coalesce(v_party.boss_stage, 1);
      v_boss_vuln := v_party.boss_vulnerable;
      v_boss_weak := v_party.boss_weakened;
      v_party_effects := case when jsonb_typeof(v_party.status_effects) = 'array' then v_party.status_effects else '[]'::jsonb end;
    end if;
  end if;

  v_posture := coalesce(v_metrics->'postureState', '{"guardCharges":0,"critGuarantee":false,"shadowCharges":0}'::jsonb);
  v_guard := greatest(0, coalesce((v_posture->>'guardCharges')::integer, 0));
  v_crit_guar := coalesce((v_posture->>'critGuarantee')::boolean, false);
  v_shadow := greatest(0, coalesce((v_posture->>'shadowCharges')::integer, 0));

  v_attrs := public.internal_total_attributes(v_profile.hero_class, v_profile.equipped, v_profile.allocated_stats, v_profile.buffs, v_metrics);
  v_deck := v_attrs->'deck';
  v_catchup := public.internal_catch_up_mult(v_profile.party_id, v_profile.level, coalesce((v_metrics->>'peakLevel')::integer, v_profile.level));

  v_total_factor := least(20.0::numeric, (v_mins::numeric / 30.0) + (v_qs::numeric * 0.06));
  v_effort_scale := least(1.5::numeric, greatest(0.15::numeric, v_total_factor / 2.0));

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
    when v_crit_guar then (case when v_family = 'warrior' then 1.9 else 1.75 end)
    when v_is_crit then (case when v_family = 'warrior' then 1.65 else 1.5 end)
    else 1.0
  end;

  v_xp_gain := greatest(1, round(((34.0 * v_total_factor) * v_level_scale * greatest(1.0, v_catchup))::numeric)::integer);
  v_gold_gain := greatest(1, round(((6.0 * v_total_factor) * (1.0 + (v_attrs->>'per')::numeric * 0.02) * (case when v_profile.hero_class = 'treasure_hunter' then 1.2 when v_family = 'rogue' or v_profile.hero_class = 'herald' then 1.1 else 1.0 end) * (case when v_shadow > 0 then (case when v_profile.hero_class = 'treasure_hunter' then 1.3 else 1.15 end) else 1.0 end) * v_crit_mult * v_exhaust_mult * (1.0 + (v_deck->>'goldPct')::numeric / 100.0))::numeric)::integer);
  v_boss_dmg := greatest(1, round(((11.0 * v_total_factor) * (1.0 + (v_attrs->>'str')::numeric * 0.02 + (v_attrs->>'int')::numeric * 0.014 + (v_attrs->>'con')::numeric * 0.012 + (v_attrs->>'per')::numeric * 0.01) * (case when v_family = 'warrior' then 1.05 else 1.0 end) * v_overcharge_mult * v_level_scale * v_crit_mult * v_exhaust_mult * v_vuln_mult * (1.0 + (v_deck->>'bossDamagePct')::numeric / 100.0))::numeric)::integer);
  v_mp_gain := case when v_total_factor > 0 then greatest(1, round((2.2 * v_total_factor)::numeric)::integer) else 0 end;

  v_stam_loss := public.internal_compute_stamina_loss(
    v_boss_attack, v_boss_stage, (v_attrs->>'con')::integer, v_profile.hero_class,
    v_boss_weak, v_guard, v_shadow, v_effort_scale,
    greatest(0.7::numeric, 1.0 - (v_deck->>'staminaMitigationPct')::numeric / 100.0),
    v_party_effects
  );

  if v_guard > 0 and v_stam_loss > 0 then
    v_guard_assist := round(((case when v_profile.hero_class = 'guardian' then 24.0 else 18.0 end + (v_attrs->>'con')::numeric * 0.35) * public.internal_skill_level_scale(v_profile.level))::numeric)::integer;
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
    v_xp_gain,
    v_gold_gain,
    false,
    false,
    false,
    (v_attrs->>'con')::integer,
    v_profile.hero_class
  );

  v_stable := coalesce(v_profile.stable, '{"eggs":0,"potions":0,"pets":{}}'::jsonb);
  v_drop_roll := public.internal_effort_drop_chance((v_attrs->>'per')::integer, v_total_factor, (v_deck->>'dropChancePct')::numeric);
  if random()::numeric <= v_drop_roll then
    if random() < 0.5 then
      v_drop_kind := 'eggs'; v_drop_label := 'Ovo';
    else
      v_drop_kind := 'potions'; v_drop_label := 'Poção de Chocar';
    end if;
    v_stable := jsonb_set(v_stable, ARRAY[v_drop_kind], to_jsonb(coalesce((v_stable->>v_drop_kind)::integer, 0) + 1), true);
  end if;

  -- Hotfix P0 Roleta: escala 0..100 acumulativa idêntica a roulette.ts
  v_roulette := coalesce(v_metrics->'roulette', '{"energy":0,"tokens":0,"pityCounter":0,"totalSpins":0}'::jsonb) - 'energyDayKey';
  if v_now >= '2026-11-27T00:00:00-03:00'::timestamptz then
    v_energy := round(((v_mins::numeric * 0.5) + (case when v_did_q then v_qs::numeric * 1.2 else 0.0 end))::numeric, 1);
    v_total_energy := coalesce((v_roulette->>'energy')::numeric, 0) + v_energy;
    if v_total_energy >= 100.0 then
      v_tokens_earned := floor(v_total_energy / 100.0)::integer;
      v_total_energy := round((v_total_energy - (v_tokens_earned * 100.0))::numeric, 1);
    else
      v_total_energy := round(v_total_energy::numeric, 1);
    end if;
    v_roulette := jsonb_set(v_roulette, '{tokens}', to_jsonb(coalesce((v_roulette->>'tokens')::integer, 0) + v_tokens_earned), true);
    v_roulette := jsonb_set(v_roulette, '{energy}', to_jsonb(v_total_energy), true);
  end if;

  -- Hotfix P0 Universos: sincroniza e acelera progressByUniverse[activeUniverseId]
  v_uni := public.internal_sync_universe_progress(v_metrics->'universes', v_now_ms);
  v_active_uni := nullif(v_uni->>'activeUniverseId', '');
  if v_active_uni is not null then
    v_boost_ms := round(((v_mins::numeric + (case when v_did_q then v_qs::numeric * 2.0 else 0.0 end)) * 60000.0)::numeric)::bigint;
    v_prev_ms := greatest(0::bigint, coalesce((v_uni->'progressByUniverse'->>v_active_uni)::bigint, 0));
    v_prev_ready := floor(v_prev_ms / 28800000.0)::integer;
    v_next_ms := least(86400000::bigint, v_prev_ms + v_boost_ms);
    v_next_ready := floor(v_next_ms / 28800000.0)::integer;
    v_newly_ready := greatest(0, v_next_ready - v_prev_ready);
    v_uni := jsonb_set(v_uni, ARRAY['progressByUniverse', v_active_uni], to_jsonb(v_next_ms), true);
    v_uni := jsonb_set(v_uni, '{lastTickAt}', to_jsonb(v_now_ms), true);
  end if;

  if v_stam_loss > 0 then v_guard := greatest(0, v_guard - 1); end if;
  if v_shadow > 0 then v_shadow := greatest(0, v_shadow - 1); end if;
  v_crit_guar := false;
  if v_has_overcharge then
    select coalesce(jsonb_agg(elem), '[]'::jsonb) into v_status_effects
    from jsonb_array_elements(v_status_effects) elem
    where elem->>'id' <> 'arcane_overcharge';
    v_metrics := jsonb_set(v_metrics, '{statusEffects}', v_status_effects, true);
    v_metrics := public.internal_advance_class_trial(v_metrics, 'overcharged_studies', 1);
  end if;

  v_study_eq_mins := v_mins + round((v_qs * 1.8)::numeric)::integer;
  v_metrics := public.internal_advance_class_trial(v_metrics, 'study_minutes', greatest(1, v_study_eq_mins));
  v_metrics := public.internal_advance_class_trial(v_metrics, 'gold_earned', v_gold_gain);

  if coalesce(v_metrics->>'effortChargesDayKey', '') = v_today_key then
    v_effort_charges := coalesce((v_metrics->>'effortCharges')::integer, 0);
  else
    v_effort_charges := 0;
  end if;
  if v_mins >= 60 or v_qs >= 50 then
    v_effort_gain := 2;
  elsif v_mins >= 30 or v_qs >= 25 then
    v_effort_gain := 1;
  end if;
  if v_effort_gain > 0 then
    v_effort_charges := least(2, v_effort_charges + v_effort_gain);
    v_passive_day := coalesce(v_metrics->'dailyPassiveTriggers'->>'dayKey', '');
    v_passive_counts := case when v_passive_day = v_today_key then coalesce(v_metrics->'dailyPassiveTriggers'->'counts', '{}'::jsonb) else '{}'::jsonb end;
    if v_profile.hero_class = 'oracle' and coalesce((v_passive_counts->>'oracle')::integer, 0) < 2 then
      v_oracle_heal := greatest(5, round(((v_prog->>'max_hp')::integer * 0.10)::numeric)::integer);
      v_prog := jsonb_set(v_prog, '{hp}', to_jsonb(least((v_prog->>'max_hp')::integer, (v_prog->>'hp')::integer + v_oracle_heal)), true);
      v_passive_counts := jsonb_set(v_passive_counts, '{oracle}', to_jsonb(coalesce((v_passive_counts->>'oracle')::integer, 0) + 1), true);
      v_metrics := jsonb_set(v_metrics, '{dailyPassiveTriggers}', jsonb_build_object('dayKey', v_today_key, 'counts', v_passive_counts), true);
    elsif v_profile.hero_class in ('arcane_blade', 'war_mage') and coalesce((v_passive_counts->>v_profile.hero_class)::integer, 0) < 2 then
      v_passive_counts := jsonb_set(v_passive_counts, array[v_profile.hero_class], to_jsonb(coalesce((v_passive_counts->>v_profile.hero_class)::integer, 0) + 1), true);
      v_metrics := jsonb_set(v_metrics, '{dailyPassiveTriggers}', jsonb_build_object('dayKey', v_today_key, 'counts', v_passive_counts), true);
    end if;
  end if;
  v_metrics := jsonb_set(v_metrics, '{effortCharges}', to_jsonb(v_effort_charges), true);
  v_metrics := jsonb_set(v_metrics, '{effortChargesDayKey}', to_jsonb(v_today_key), true);

  v_metrics := jsonb_set(v_metrics, '{tasksCompleted}', to_jsonb(coalesce((v_metrics->>'tasksCompleted')::integer, 0) + 1), true);
  v_metrics := jsonb_set(v_metrics, '{totalGoldEarned}', to_jsonb(coalesce((v_metrics->>'totalGoldEarned')::integer, 0) + v_gold_gain), true);
  v_metrics := jsonb_set(v_metrics, '{peakLevel}', to_jsonb(greatest(coalesce((v_metrics->>'peakLevel')::integer, 1), (v_prog->>'level')::integer)), true);
  if v_is_crit then
    v_metrics := jsonb_set(v_metrics, '{criticalHits}', to_jsonb(coalesce((v_metrics->>'criticalHits')::integer, 0) + 1), true);
  end if;
  v_metrics := jsonb_set(v_metrics, '{postureState}', jsonb_build_object('guardCharges', v_guard, 'critGuarantee', v_crit_guar, 'shadowCharges', v_shadow), true);
  v_metrics := jsonb_set(v_metrics, '{roulette}', v_roulette, true);
  v_metrics := jsonb_set(v_metrics, '{universes}', v_uni, true);
  if v_party.id is not null then
    v_prev_inst_id := coalesce(v_metrics->>'currentBossInstanceId', '');
    v_metrics := jsonb_set(v_metrics, '{totalBossDamage}', to_jsonb(coalesce((v_metrics->>'totalBossDamage')::integer, 0) + v_boss_dmg), true);
    v_metrics := jsonb_set(v_metrics, '{currentBossStage}', to_jsonb(v_party.boss_stage), true);
    v_metrics := jsonb_set(v_metrics, '{currentBossInstanceId}', to_jsonb(v_party.boss_instance_id::text), true);
    v_metrics := jsonb_set(v_metrics, '{currentBossDamage}', to_jsonb(
      (case when v_prev_inst_id = v_party.boss_instance_id::text then coalesce((v_metrics->>'currentBossDamage')::integer, 0) else 0 end) + v_boss_dmg
    ), true);
    v_metrics := jsonb_set(v_metrics, '{currentBossAssist}', to_jsonb(
      (case when v_prev_inst_id = v_party.boss_instance_id::text then coalesce((v_metrics->>'currentBossAssist')::integer, 0) else 0 end) + v_guard_assist
    ), true);
    v_metrics := jsonb_set(v_metrics, '{currentBossRealHabits}', to_jsonb(
      (case when v_prev_inst_id = v_party.boss_instance_id::text then coalesce((v_metrics->>'currentBossRealHabits')::integer, 0) else 0 end) + 1
    ), true);
  end if;

  v_entry := jsonb_build_object(
    'id', gen_random_uuid()::text,
    'subject', case when v_subject = '' then 'Estudo Geral' else v_subject end,
    'minutes', v_mins,
    'didQuestions', v_did_q,
    'questionsDone', case when v_did_q then v_qs else 0 end,
    'createdAt', to_char(v_now at time zone 'America/Sao_Paulo', 'DD/MM/YYYY, HH24:MI:SS'),
    'loggedAt', v_now::text,
    'rewardApplied', true
  );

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

  if v_did_q and v_mins > 0 then
    v_label := 'Estudo + Questões';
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

    v_boss_res := public.internal_apply_boss_damage(v_party.id, v_uid, v_profile.username, v_boss_dmg, v_guard_assist, v_label, true);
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

-- 8. Check-in Diário suavizado (v3.1.0: Gold (12 + lv*2) * streak 1.0..1.4, +10 MP)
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

  v_mult := 1.0 + least(4, v_next_streak - 1) * 0.1;
  v_gold := round(((12 + greatest(1, v_profile.level) * 2) * v_mult)::numeric)::integer;
  v_sta_restore := greatest(6, round((v_profile.max_hp * 0.2)::numeric)::integer);
  v_mp_restore := 10;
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

  v_metrics := public.internal_advance_class_trial(v_metrics, 'checkins', 1);
  v_metrics := public.internal_advance_class_trial(v_metrics, 'gold_earned', v_gold);
  v_metrics := jsonb_set(v_metrics, '{totalGoldEarned}', to_jsonb(coalesce((v_metrics->>'totalGoldEarned')::integer, 0) + v_gold), true);
  v_metrics := jsonb_set(v_metrics, '{checkin}', jsonb_build_object(
    'lastClaimDayKey', v_today_key,
    'streak', v_next_streak,
    'bestStreak', greatest(coalesce((v_checkin->>'bestStreak')::integer, v_streak), v_next_streak),
    'totalCheckIns', coalesce((v_checkin->>'totalCheckIns')::integer, 0) + 1
  ), true);

  update public.profiles
  set
    hp = least(max_hp, hp + v_sta_restore),
    mp = least(max_mp, mp + v_mp_restore),
    gold = gold + v_gold,
    inventory = v_inv,
    stable = v_stable,
    metrics = v_metrics
  where id = v_uid
  returning * into v_profile;

  v_party_id := v_profile.party_id;
  if v_party_id is not null then
    insert into public.party_messages (party_id, user_id, username, kind, content)
    values (
      v_party_id,
      v_uid,
      'Sistema',
      'system',
      '☀️ ' || v_profile.username || ' fez Check-in Diário (Dia ' || v_cycle_day || '/7 · Sequência ' || v_next_streak || 'd): +' || v_gold || ' GP, +' || v_sta_restore || ' STA, +' || v_mp_restore || ' MP!'
    );
  end if;

  return jsonb_build_object(
    'profile', to_jsonb(v_profile),
    'party', null,
    'result', jsonb_build_object(
      'gold', v_gold,
      'staminaRestored', v_sta_restore,
      'mpRestored', v_mp_restore,
      'streak', v_next_streak,
      'cycleDay', v_cycle_day,
      'extraEggs', v_extra_eggs,
      'extraPotions', v_extra_potions,
      'armoireLabel', v_armoire_label
    )
  );
end;
$$;

revoke all on function public.claim_daily_checkin() from public;
grant execute on function public.claim_daily_checkin() to authenticated;

-- 9. Compensação Única e Idempotente (+2 Fichas da Roleta para contas ativas)
-- Limpa energia corrompida (0..1.0) e concede +2 fichas a quem completou >=1 atividade
update public.profiles
set metrics = jsonb_set(
  jsonb_set(
    coalesce(metrics, '{}'::jsonb),
    '{roulette}',
    jsonb_set(
      (coalesce(metrics->'roulette', '{"energy":0,"tokens":0,"pityCounter":0,"totalSpins":0}'::jsonb) - 'energyDayKey'),
      '{tokens}',
      to_jsonb(coalesce((metrics->'roulette'->>'tokens')::integer, 0) + 2),
      true
    ),
    true
  ),
  '{claimedCompensations}',
  (case when jsonb_typeof(metrics->'claimedCompensations') = 'array' then metrics->'claimedCompensations' else '[]'::jsonb end) || '["v3_1_0_roulette_comp"]'::jsonb,
  true
)
where coalesce((metrics->>'tasksCompleted')::integer, 0) > 0
  and not (coalesce(metrics->'claimedCompensations', '[]'::jsonb) ? 'v3_1_0_roulette_comp');

-- 10. Atualiza versão mínima exigida do cliente para v3.1.0
update public.app_config
set min_client_info = 'habitquest-ktz/3.1.0'
where id = 'global';
