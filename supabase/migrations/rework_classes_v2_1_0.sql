-- Migration v2.1.0 — Rework Base de Classes, Atributos e Economia de Mana (idempotente)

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

delete from public.game_skills where id = 'focused_flame';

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

do $$
declare
  r record;
  v_attrs jsonb;
  v_new_max_hp integer;
  v_new_max_mp integer;
begin
  perform set_config('habitquest.trusted_rpc', 'on', true);
  for r in select * from public.profiles loop
    v_attrs := public.internal_total_attributes(r.hero_class, r.equipped, r.allocated_stats, r.buffs, coalesce(r.metrics, '{}'::jsonb));
    v_new_max_hp := public.internal_expected_max_hp(r.level, (v_attrs->>'con')::integer);
    v_new_max_mp := public.internal_expected_max_mp(r.level, (v_attrs->>'int')::integer);
    update public.profiles
    set max_hp = v_new_max_hp,
        hp = least(v_new_max_hp, hp + greatest(0, v_new_max_hp - max_hp)),
        max_mp = v_new_max_mp,
        mp = least(mp, v_new_max_mp)
    where id = r.id;
  end loop;
end $$;

insert into public.app_config (id, min_client_info) values ('global', 'habitquest-ktz/2.1.0') on conflict (id) do update set min_client_info = excluded.min_client_info, updated_at = now();