-- Migration v2.0.3.1 (idempotente para projetos existentes)

alter table public.parties add column if not exists status_effects jsonb not null default '[]'::jsonb;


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


-- ============================================================================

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

create or replace function public.internal_expected_max_mp(p_level integer, p_total_int integer)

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
  v_exhaust_mult numeric;
  v_vuln_mult numeric;
  v_shadow_crit boolean;
  v_crit_mult numeric;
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
  v_mp_cost := v_skill.mp_cost;
  v_daily_limit := v_skill.daily_limit;
  v_is_group := v_skill.is_group;

  if v_profile.mp < v_mp_cost then
    raise exception 'NO_MP: Mana insuficiente!';
  end if;

  v_metrics := coalesce(v_profile.metrics, '{}'::jsonb);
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

  v_attrs := public.internal_total_attributes(v_profile.hero_class, v_profile.equipped, v_profile.allocated_stats, v_profile.buffs, v_metrics);
  v_deck := v_attrs->'deck';
  v_str := (v_attrs->>'str')::integer;
  v_int := (v_attrs->>'int')::integer;
  v_con := (v_attrs->>'con')::integer;
  v_per := (v_attrs->>'per')::integer;

  v_buffs := coalesce(v_profile.buffs, '{"str":0,"int":0,"con":0,"per":0}'::jsonb);
  v_posture := coalesce(v_metrics->'postureState', '{"guardCharges":0,"critGuarantee":false,"shadowCharges":0}'::jsonb);
  v_guard := greatest(0, coalesce((v_posture->>'guardCharges')::integer, 0));
  v_crit_guar := coalesce((v_posture->>'critGuarantee')::boolean, false);
  v_shadow := greatest(0, coalesce((v_posture->>'shadowCharges')::integer, 0));

  v_level_scale := public.internal_level_scale(v_profile.level);
  v_exhaust_mult := case when v_profile.hp <= 0 and not v_crit_guar then 0.7 else 1.0 end;
  v_vuln_mult := case when v_boss_vuln then 1.2 else 1.0 end;
  v_shadow_crit := (not v_crit_guar) and v_shadow > 0 and random() < 0.2;
  v_crit_mult := case when v_crit_guar then 1.75 when v_shadow_crit then 1.5 else 1.0 end;

  v_hp := v_profile.hp;
  v_mp := v_profile.mp - v_mp_cost;
  v_gold := v_profile.gold;
  v_stable := coalesce(v_profile.stable, '{"eggs":0,"potions":0,"pets":{}}'::jsonb);

  v_con_mit := greatest(0.35::numeric, 1.0 - v_con * 0.02);
  v_weak_mult := case when v_boss_weak then 0.75 else 1.0 end;
  v_guard_mult := case when v_guard > 0 then 0.5 else 1.0 end;
  v_shadow_mult := case when v_shadow > 0 then 0.6 else 1.0 end;
  v_deck_mit := greatest(0.7::numeric, 1.0 - (v_deck->>'staminaMitigationPct')::numeric / 100.0);

  case p_skill_id
    when 'improvised_strike' then
      v_boss_dmg := greatest(1, round(((8 + v_str * 0.6 + v_int * 0.3) * v_exhaust_mult * v_vuln_mult * v_crit_mult)::numeric)::integer);
      v_stam_loss := greatest(1, round((v_boss_attack * 0.85 * v_con_mit * v_weak_mult * v_guard_mult * v_shadow_mult * 0.9 * v_deck_mit)::numeric)::integer);
      v_hp := greatest(0, v_hp - v_stam_loss);
      v_crit_guar := false;
    when 'quick_breath' then
      v_healed_hp := least(v_profile.max_hp - v_hp, round((8 + v_con * 0.5)::numeric)::integer);
      v_hp := v_hp + v_healed_hp;
    when 'shield_bash' then
      v_boss_dmg := greatest(1, round(((12 + v_con * 1.1 + v_str * 0.5) * v_exhaust_mult * v_vuln_mult * v_crit_mult)::numeric)::integer);
      v_stam_loss := greatest(1, round((v_boss_attack * 0.85 * v_con_mit * v_weak_mult * v_guard_mult * v_shadow_mult * 0.5 * v_deck_mit)::numeric)::integer);
      v_hp := greatest(0, v_hp - v_stam_loss);
      v_crit_guar := false;
    when 'guild_wall' then
      v_group_heal := least(150, greatest(1, round((14 + v_con * 0.9)::numeric)::integer));
      v_healed_hp := least(v_profile.max_hp - v_hp, v_group_heal);
      v_hp := v_hp + v_healed_hp;
      v_assist := round(((55 + v_con * 0.9) * v_level_scale)::numeric)::integer;
      v_gold_gain := 10; v_gold := v_gold + v_gold_gain;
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
      v_assist := round((65 * v_level_scale)::numeric)::integer;
      v_gold_gain := 12; v_gold := v_gold + v_gold_gain;
    when 'heavy_slash' then
      v_boss_dmg := greatest(1, round(((16 + v_str * 1.5) * v_exhaust_mult * v_vuln_mult * v_crit_mult)::numeric)::integer);
      v_stam_loss := greatest(1, round((v_boss_attack * 0.85 * v_con_mit * v_weak_mult * v_guard_mult * v_shadow_mult * 1.0 * v_deck_mit)::numeric)::integer);
      v_hp := greatest(0, v_hp - v_stam_loss);
      v_crit_guar := false;
    when 'sure_strike' then
      v_crit_guar := true;
    when 'guard_break' then
      v_boss_dmg := greatest(1, round(((10 + v_str * 0.9) * v_exhaust_mult * v_vuln_mult * v_crit_mult)::numeric)::integer);
      v_stam_loss := greatest(1, round((v_boss_attack * 0.85 * v_con_mit * v_weak_mult * v_guard_mult * v_shadow_mult * 1.0 * v_deck_mit)::numeric)::integer);
      v_hp := greatest(0, v_hp - v_stam_loss);
      v_crit_guar := false;
      v_already_vuln := v_boss_vuln;
      v_applied_vuln := true;
      if not v_already_vuln then
        v_assist := round((55 * v_level_scale)::numeric)::integer;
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
      v_assist := round((65 * v_level_scale)::numeric)::integer;
      v_gold_gain := 12; v_gold := v_gold + v_gold_gain;
    when 'agile_dash' then
      v_boss_dmg := greatest(1, round(((12 + v_per * 1.3) * v_exhaust_mult * v_vuln_mult * v_crit_mult)::numeric)::integer);
      v_dodged := random() < 0.5;
      if not v_dodged then
        v_stam_loss := greatest(1, round((v_boss_attack * 0.85 * v_con_mit * v_weak_mult * v_guard_mult * v_shadow_mult * 1.0 * v_deck_mit)::numeric)::integer);
        v_hp := greatest(0, v_hp - v_stam_loss);
      end if;
      v_crit_guar := false;
    when 'opportunist_loot' then
      v_gold_gain := least(45, greatest(1, round(((12 + v_per * 0.8) * v_exhaust_mult)::numeric)::integer));
      v_gold := v_gold + v_gold_gain;
      v_drop_roll := least(0.5::numeric, least(0.4::numeric, 0.16 + greatest(0, v_per + 25) * 0.0025) + greatest(0, (v_deck->>'dropChancePct')::numeric) / 100.0);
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
      v_assist := round((65 * v_level_scale)::numeric)::integer;
      v_gold_gain := 15; v_gold := v_gold + v_gold_gain;
    when 'arcane_bolt' then
      v_boss_dmg := greatest(1, round(((14 + v_int * 1.4) * v_exhaust_mult * v_vuln_mult * v_crit_mult)::numeric)::integer);
      v_stam_loss := greatest(1, round((v_boss_attack * 0.85 * v_con_mit * v_weak_mult * v_guard_mult * v_shadow_mult * 0.9 * v_deck_mit)::numeric)::integer);
      v_hp := greatest(0, v_hp - v_stam_loss);
      v_crit_guar := false;
    when 'ethereal_wave' then
      v_group_mana := least(24, greatest(1, round((12 + floor(v_int * 0.25))::numeric)::integer));
      v_assist := round(((65 + v_int * 0.6) * v_level_scale)::numeric)::integer;
      v_gold_gain := 10; v_gold := v_gold + v_gold_gain;
    when 'curse_weakness' then
      v_applied_weak := true;
      v_assist := round((70 * v_level_scale)::numeric)::integer;
      v_gold_gain := 12; v_gold := v_gold + v_gold_gain;
    when 'focused_flame' then
      v_boss_dmg := greatest(1, round(((26 + v_int * 2.0) * v_exhaust_mult * v_vuln_mult * v_crit_mult)::numeric)::integer);
      v_stam_loss := greatest(1, round((v_boss_attack * 0.85 * v_con_mit * v_weak_mult * v_guard_mult * v_shadow_mult * 1.0 * v_deck_mit)::numeric)::integer);
      v_hp := greatest(0, v_hp - v_stam_loss);
      v_crit_guar := false;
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
  set equipped = v_equipped, max_mp = v_max_mp, mp = least(mp, v_max_mp)
  where id = v_uid
  returning * into v_profile;

  return jsonb_build_object('profile', to_jsonb(v_profile), 'result', jsonb_build_object('attrs', v_attrs));
end;
$$;

revoke all on function public.manage_equipment(text, text, text) from public;
grant execute on function public.manage_equipment(text, text, text) to authenticated;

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
  set hero_class = p_class, max_mp = v_max_mp, mp = least(mp, v_max_mp)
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

insert into public.app_config (id, min_client_info) values ('global', 'habitquest-ktz/2.0.3.1') on conflict (id) do update set min_client_info = excluded.min_client_info, updated_at = now();