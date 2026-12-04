-- =============================================================================
-- HabitQuest KTZ v3.3.1 — Fase 2: Backend Completo de Mascotes (v3.3.0)
-- =============================================================================
-- Cobre:
--   C1: RPCs hatch_egg_v2, toggle_cosmetic_pet, toggle_favorite_pet, toggle_pet atualizado
--   C1: internal_pet_level, internal_stable_bonuses integrado em internal_total_attributes (attrs + deckBonuses)
--   C1: internal_grant_pet_bond_xp (teto 400/dia atividades, +150 livre em Boss)
--   C1: 26 Passivas Lendárias com trava anti-pet-dancing (attunedLegendaryId)
--   A2: claim_quest_reward, open_monthly_chest, claim_compensation com p_total_con + p_hero_class + passivas de missão
--   A5: Pity Épico no 45º choque (pityEpic >= 44) e Lendário no 120º (pityLegendary >= 119)
-- =============================================================================

-- 1. Nível de Vínculo do Mascote (espelho exato de pets.ts)
create or replace function public.internal_pet_level(p_rarity text, p_bond_xp integer)
returns integer
language plpgsql
immutable
set search_path = public, pg_temp
as $$
declare
  v_xp integer := greatest(0, coalesce(p_bond_xp, 0));
  v_mult numeric := case p_rarity
    when 'uncommon' then 1.25
    when 'rare' then 1.5
    when 'epic' then 2.0
    when 'legendary' then 2.5
    else 1.0
  end;
  v_lv integer := 1;
begin
  if v_xp >= round(3000 * v_mult)::integer then v_lv := 5;
  elsif v_xp >= round(1500 * v_mult)::integer then v_lv := 4;
  elsif v_xp >= round(650 * v_mult)::integer then v_lv := 3;
  elsif v_xp >= round(200 * v_mult)::integer then v_lv := 2;
  end if;
  return v_lv;
end;
$$;

revoke all on function public.internal_pet_level(text, integer) from public, anon, authenticated;

-- 2. Bônus do Mascote Equipado no Estábulo (Atributos + Bônus Percentuais + Passiva)
create or replace function public.internal_stable_bonuses(p_stable jsonb)
returns jsonb
language plpgsql
stable
set search_path = public, pg_temp
as $$
declare
  v_pet_id text := nullif(coalesce(p_stable->>'equippedPet', ''), '');
  v_pets jsonb := coalesce(p_stable->'pets', '{}'::jsonb);
  v_pet record;
  v_bond_xp integer;
  v_lv integer;
  v_idx integer;
  v_pri integer := 0;
  v_sec integer := 0;
  v_str integer := 0;
  v_int integer := 0;
  v_con integer := 0;
  v_per integer := 0;
  v_bonus_pct numeric := 0;
  v_pri_common integer[] := ARRAY[4, 5, 6, 7, 8];
  v_pri_uncommon integer[] := ARRAY[5, 6, 7, 8, 9];
  v_pri_rare integer[] := ARRAY[7, 8, 9, 10, 12];
  v_pri_epic integer[] := ARRAY[9, 10, 12, 13, 17];
  v_pri_legendary integer[] := ARRAY[12, 14, 16, 18, 20];
  v_sec_uncommon integer[] := ARRAY[2, 2, 3, 3, 4];
  v_sec_rare integer[] := ARRAY[3, 4, 4, 5, 6];
  v_sec_epic integer[] := ARRAY[4, 5, 6, 7, 10];
  v_sec_legendary integer[] := ARRAY[6, 7, 8, 9, 10];
  v_std_rare numeric[] := ARRAY[2, 2.5, 3, 3.5, 4];
  v_std_epic numeric[] := ARRAY[3, 3.75, 4.5, 5.25, 6];
  v_std_legendary numeric[] := ARRAY[4, 5, 6, 7, 8];
  v_cap_rare numeric[] := ARRAY[1.5, 1.8, 2.2, 2.6, 3];
  v_cap_epic numeric[] := ARRAY[2.5, 3, 3.5, 4, 4.5];
  v_cap_legendary numeric[] := ARRAY[3.5, 4.1, 4.7, 5.3, 6];
begin
  if v_pet_id is null or not (v_pets ? v_pet_id) then
    return jsonb_build_object(
      'str', 0, 'int', 0, 'con', 0, 'per', 0,
      'bonusType', null, 'bonusPct', 0, 'passiveId', null, 'petLevel', 1, 'rarity', null
    );
  end if;

  select * into v_pet from public.game_pet_catalog where id = v_pet_id;
  if not found then
    return jsonb_build_object(
      'str', 0, 'int', 0, 'con', 0, 'per', 0,
      'bonusType', null, 'bonusPct', 0, 'passiveId', null, 'petLevel', 1, 'rarity', null
    );
  end if;

  v_bond_xp := greatest(0, coalesce((p_stable->'petBondXp'->>v_pet_id)::integer, 0));
  v_lv := public.internal_pet_level(coalesce(v_pet.rarity, 'common'), v_bond_xp);
  v_idx := least(5, greatest(1, v_lv));

  v_pri := case v_pet.rarity
    when 'uncommon' then v_pri_uncommon[v_idx]
    when 'rare' then v_pri_rare[v_idx]
    when 'epic' then v_pri_epic[v_idx]
    when 'legendary' then v_pri_legendary[v_idx]
    else v_pri_common[v_idx]
  end;

  if v_pet.secondary_attr is not null then
    v_sec := case v_pet.rarity
      when 'uncommon' then v_sec_uncommon[v_idx]
      when 'rare' then v_sec_rare[v_idx]
      when 'epic' then v_sec_epic[v_idx]
      when 'legendary' then v_sec_legendary[v_idx]
      else 0
    end;
  end if;

  if v_pet.primary_attr = 'str' then v_str := v_str + v_pri;
  elsif v_pet.primary_attr = 'int' then v_int := v_int + v_pri;
  elsif v_pet.primary_attr = 'con' then v_con := v_con + v_pri;
  elsif v_pet.primary_attr = 'per' then v_per := v_per + v_pri;
  end if;

  if v_pet.secondary_attr = 'str' then v_str := v_str + v_sec;
  elsif v_pet.secondary_attr = 'int' then v_int := v_int + v_sec;
  elsif v_pet.secondary_attr = 'con' then v_con := v_con + v_sec;
  elsif v_pet.secondary_attr = 'per' then v_per := v_per + v_sec;
  end if;

  if v_pet.bonus_type is not null then
    if v_pet.bonus_type in ('critChancePct', 'dropChancePct', 'staminaMitigationPct') then
      v_bonus_pct := case v_pet.rarity
        when 'rare' then v_cap_rare[v_idx]
        when 'epic' then v_cap_epic[v_idx]
        when 'legendary' then v_cap_legendary[v_idx]
        else 0
      end;
    else
      v_bonus_pct := case v_pet.rarity
        when 'rare' then v_std_rare[v_idx]
        when 'epic' then v_std_epic[v_idx]
        when 'legendary' then v_std_legendary[v_idx]
        else 0
      end;
    end if;
  end if;

  return jsonb_build_object(
    'str', v_str, 'int', v_int, 'con', v_con, 'per', v_per,
    'bonusType', v_pet.bonus_type,
    'bonusPct', v_bonus_pct,
    'passiveId', v_pet.passive_id,
    'petLevel', v_lv,
    'rarity', v_pet.rarity,
    'petId', v_pet_id
  );
end;
$$;

revoke all on function public.internal_stable_bonuses(jsonb) from public, anon, authenticated;

-- 3. Integrar Estábulo em internal_total_attributes (atributos + deck bonuses)
drop function if exists public.internal_total_attributes(text, jsonb, jsonb, jsonb, jsonb);
create or replace function public.internal_total_attributes(
  p_hero_class text,
  p_equipped jsonb,
  p_allocated jsonb,
  p_buffs jsonb,
  p_metrics jsonb,
  p_stable jsonb default null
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
  v_pct_2h_table numeric[] := ARRAY[0, 0.10, 0.20, 0.30, 0.42, 0.55];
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
  v_pet jsonb;
  v_btype text;
  v_bpct numeric;
  v_gear_families text[] := public.internal_class_gear_families(p_hero_class);
begin
  foreach v_slot in array v_slots
  loop
    v_item_id := coalesce(p_equipped ->> v_slot, '');
    if v_item_id = '' then continue; end if;
    select * into v_item from public.game_gear_catalog where id = v_item_id;
    if found then
      v_enh := least(5, greatest(0, coalesce((v_enh_map ->> v_item_id)::integer, 0)));
      v_power := v_item.str + v_item.int + v_item.con + v_item.per;
      if v_enh > 0 and v_power >= 1 then
        v_pct := case when coalesce(v_item.two_handed, false) then v_pct_2h_table[v_enh + 1] else v_pct_table[v_enh + 1] end;
        v_max_stat := greatest(v_item.str, v_item.int, v_item.con, v_item.per);
        v_es := case when v_item.str <= 0 then 0 else v_item.str + greatest(case when v_item.str = v_max_stat then v_enh else 0 end, round((v_item.str * v_pct)::numeric)::integer) end;
        v_ei := case when v_item.int <= 0 then 0 else v_item.int + greatest(case when v_item.int = v_max_stat then v_enh else 0 end, round((v_item.int * v_pct)::numeric)::integer) end;
        v_ec := case when v_item.con <= 0 then 0 else v_item.con + greatest(case when v_item.con = v_max_stat then v_enh else 0 end, round((v_item.con * v_pct)::numeric)::integer) end;
        v_ep := case when v_item.per <= 0 then 0 else v_item.per + greatest(case when v_item.per = v_max_stat then v_enh else 0 end, round((v_item.per * v_pct)::numeric)::integer) end;
      else
        v_es := v_item.str; v_ei := v_item.int; v_ec := v_item.con; v_ep := v_item.per;
      end if;
      v_aff := case
        when array_length(v_gear_families, 1) >= 1 and v_item.hero_class = v_gear_families[1] then 1.5::numeric
        when array_length(v_gear_families, 1) >= 2 and v_item.hero_class = v_gear_families[2] then 1.3::numeric
        else 1.0::numeric
      end;
      v_gear_str := v_gear_str + round((v_es * v_aff)::numeric)::integer;
      v_gear_int := v_gear_int + round((v_ei * v_aff)::numeric)::integer;
      v_gear_con := v_gear_con + round((v_ec * v_aff)::numeric)::integer;
      v_gear_per := v_gear_per + round((v_ep * v_aff)::numeric)::integer;
    end if;
  end loop;

  v_deck := public.internal_deck_bonuses(p_metrics);
  v_pet := case when p_stable is not null then public.internal_stable_bonuses(p_stable) else '{"str":0,"int":0,"con":0,"per":0,"bonusPct":0}'::jsonb end;
  v_btype := nullif(coalesce(v_pet->>'bonusType', ''), '');
  v_bpct := coalesce((v_pet->>'bonusPct')::numeric, 0);
  if v_btype is not null and v_bpct > 0 then
    v_deck := jsonb_set(v_deck, ARRAY[v_btype], to_jsonb(coalesce((v_deck->>v_btype)::numeric, 0) + v_bpct), true);
  end if;

  return jsonb_build_object(
    'str', v_gear_str + coalesce((v_alloc->>'str')::integer, 0) + least(25, greatest(0, coalesce((v_buf->>'str')::integer, 0))) + coalesce((v_deck->>'str')::integer, 0) + coalesce((v_pet->>'str')::integer, 0),
    'int', v_gear_int + coalesce((v_alloc->>'int')::integer, 0) + least(25, greatest(0, coalesce((v_buf->>'int')::integer, 0))) + coalesce((v_deck->>'int')::integer, 0) + coalesce((v_pet->>'int')::integer, 0),
    'con', v_gear_con + coalesce((v_alloc->>'con')::integer, 0) + least(25, greatest(0, coalesce((v_buf->>'con')::integer, 0))) + coalesce((v_deck->>'con')::integer, 0) + coalesce((v_pet->>'con')::integer, 0),
    'per', v_gear_per + coalesce((v_alloc->>'per')::integer, 0) + least(25, greatest(0, coalesce((v_buf->>'per')::integer, 0))) + coalesce((v_deck->>'per')::integer, 0) + coalesce((v_pet->>'per')::integer, 0),
    'deck', v_deck,
    'pet', v_pet
  );
end;
$$;

revoke all on function public.internal_total_attributes(text, jsonb, jsonb, jsonb, jsonb, jsonb) from public, anon, authenticated;

-- 4. Helper de Bond XP (teto 400/dia em atividades; +150 livre em Boss)
create or replace function public.internal_grant_pet_bond_xp(
  p_stable jsonb,
  p_raw_amount integer,
  p_today text,
  p_respect_cap boolean default true
)
returns jsonb
language plpgsql
stable
set search_path = public, pg_temp
as $$
declare
  v_stable jsonb := coalesce(p_stable, '{"eggs":0,"potions":0,"pets":{}}'::jsonb);
  v_pet_id text := nullif(coalesce(v_stable->>'equippedPet', ''), '');
  v_pets jsonb := coalesce(v_stable->'pets', '{}'::jsonb);
  v_pet record;
  v_cur_daily integer;
  v_gained integer;
  v_old_xp integer;
  v_new_xp integer;
  v_old_lv integer;
  v_new_lv integer;
  v_bond_map jsonb;
begin
  if v_pet_id is null or not (v_pets ? v_pet_id) or coalesce(p_raw_amount, 0) <= 0 then
    return jsonb_build_object('stable', v_stable, 'gained', 0, 'leveledUp', false, 'newLevel', 1);
  end if;

  select * into v_pet from public.game_pet_catalog where id = v_pet_id;
  if not found then
    return jsonb_build_object('stable', v_stable, 'gained', 0, 'leveledUp', false, 'newLevel', 1);
  end if;

  v_cur_daily := case when coalesce(v_stable->>'dailyBondDate', '') = p_today then greatest(0, coalesce((v_stable->>'dailyBondXp')::integer, 0)) else 0 end;
  v_gained := case when p_respect_cap then greatest(0, least(p_raw_amount, 400 - v_cur_daily)) else p_raw_amount end;

  v_bond_map := coalesce(v_stable->'petBondXp', '{}'::jsonb);
  v_old_xp := greatest(0, coalesce((v_bond_map->>v_pet_id)::integer, 0));
  v_old_lv := public.internal_pet_level(coalesce(v_pet.rarity, 'common'), v_old_xp);

  if v_gained <= 0 then
    return jsonb_build_object('stable', v_stable, 'gained', 0, 'leveledUp', false, 'newLevel', v_old_lv);
  end if;

  v_new_xp := v_old_xp + v_gained;
  v_new_lv := public.internal_pet_level(coalesce(v_pet.rarity, 'common'), v_new_xp);

  v_bond_map := jsonb_set(v_bond_map, ARRAY[v_pet_id], to_jsonb(v_new_xp), true);
  v_stable := jsonb_set(v_stable, '{petBondXp}', v_bond_map, true);
  if p_respect_cap then
    v_stable := jsonb_set(v_stable, '{dailyBondXp}', to_jsonb(v_cur_daily + v_gained), true);
    v_stable := jsonb_set(v_stable, '{dailyBondDate}', to_jsonb(p_today), true);
  end if;

  return jsonb_build_object('stable', v_stable, 'gained', v_gained, 'leveledUp', v_new_lv > v_old_lv, 'newLevel', v_new_lv);
end;
$$;

revoke all on function public.internal_grant_pet_bond_xp(jsonb, integer, text, boolean) from public, anon, authenticated;

-- 5. RPC hatch_egg_v2 (Pirâmide 45/30/16/7.5/1.5 + Pity 45/120 + lote 1..10)
create or replace function public.hatch_egg_v2(p_count integer default 1)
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
  v_pity_epic integer;
  v_pity_leg integer;
  v_equipped text;
  v_safe_cnt integer := least(10, greatest(1, coalesce(p_count, 1)));
  v_i integer;
  v_rolled_rarity text;
  v_leg_extra numeric;
  v_w_leg numeric;
  v_scale numeric;
  v_w_epi numeric;
  v_w_rar numeric;
  v_w_unc numeric;
  v_r numeric;
  v_rarities text[] := ARRAY['common', 'uncommon', 'rare', 'epic', 'legendary'];
  v_idx integer;
  v_up integer;
  v_down integer;
  v_picked record;
  v_hatched jsonb := '[]'::jsonb;
  v_all_owned boolean := false;
  v_unowned_cnt integer;
  v_attrs jsonb;
  v_max_hp integer;
  v_max_mp integer;
  v_names text[] := ARRAY[]::text[];
begin
  if v_uid is null then raise exception 'UNAUTHENTICATED'; end if;
  perform set_config('habitquest.trusted_rpc', 'on', true);

  select * into v_profile from public.profiles where id = v_uid for update;
  if not found then raise exception 'PROFILE_NOT_FOUND'; end if;

  v_stable := coalesce(v_profile.stable, '{"eggs":0,"potions":0,"pets":{}}'::jsonb);
  v_eggs := greatest(0, coalesce((v_stable->>'eggs')::integer, 0));
  v_potions := greatest(0, coalesce((v_stable->>'potions')::integer, 0));
  v_pets := coalesce(v_stable->'pets', '{}'::jsonb);
  v_pity_epic := greatest(0, coalesce((v_stable->>'pityEpic')::integer, 0));
  v_pity_leg := greatest(0, coalesce((v_stable->>'pityLegendary')::integer, 0));
  v_equipped := nullif(coalesce(v_stable->>'equippedPet', ''), '');

  if v_eggs <= 0 or v_potions <= 0 then
    raise exception 'NEED_EGG_AND_POTION';
  end if;

  for v_i in 1..v_safe_cnt loop
    exit when v_eggs <= 0 or v_potions <= 0;

    select count(*) into v_unowned_cnt from public.game_pet_catalog where not (v_pets ? id);
    if v_unowned_cnt = 0 then
      v_all_owned := true;
      exit;
    end if;

    if v_pity_leg >= 119 then
      v_rolled_rarity := 'legendary';
    else
      v_leg_extra := case when v_pity_leg >= 94 then (v_pity_leg - 93) * 3.0 else 0.0 end;
      v_w_leg := least(100.0::numeric, 1.5 + v_leg_extra);
      if v_pity_epic >= 44 then
        v_r := random()::numeric * (7.5 + v_w_leg);
        v_rolled_rarity := case when v_r < v_w_leg then 'legendary' else 'epic' end;
      else
        v_scale := (100.0 - v_w_leg) / (100.0 - 1.5);
        v_w_epi := 7.5 * v_scale;
        v_w_rar := 16.0 * v_scale;
        v_w_unc := 30.0 * v_scale;
        v_r := random()::numeric * 100.0;
        if v_r < v_w_leg then v_rolled_rarity := 'legendary';
        elsif v_r < v_w_leg + v_w_epi then v_rolled_rarity := 'epic';
        elsif v_r < v_w_leg + v_w_epi + v_w_rar then v_rolled_rarity := 'rare';
        elsif v_r < v_w_leg + v_w_epi + v_w_rar + v_w_unc then v_rolled_rarity := 'uncommon';
        else v_rolled_rarity := 'common';
        end if;
      end if;
    end if;

    v_picked := null;
    select * into v_picked from public.game_pet_catalog where rarity = v_rolled_rarity and not (v_pets ? id) order by random() limit 1;
    if not found then
      v_idx := array_position(v_rarities, v_rolled_rarity);
      for v_up in (v_idx + 1)..5 loop
        select * into v_picked from public.game_pet_catalog where rarity = v_rarities[v_up] and not (v_pets ? id) order by random() limit 1;
        exit when found;
      end loop;
      if v_picked.id is null then
        for v_down in reverse (v_idx - 1)..1 loop
          select * into v_picked from public.game_pet_catalog where rarity = v_rarities[v_down] and not (v_pets ? id) order by random() limit 1;
          exit when found;
        end loop;
      end if;
    end if;

    exit when v_picked.id is null;

    v_eggs := v_eggs - 1;
    v_potions := v_potions - 1;
    v_pets := jsonb_set(v_pets, ARRAY[v_picked.id], '1'::jsonb, true);
    if v_equipped is null then v_equipped := v_picked.id; end if;

    if v_picked.rarity = 'legendary' then
      v_pity_leg := 0; v_pity_epic := 0;
    elsif v_picked.rarity = 'epic' then
      v_pity_epic := 0; v_pity_leg := v_pity_leg + 1;
    else
      v_pity_epic := v_pity_epic + 1; v_pity_leg := v_pity_leg + 1;
    end if;

    v_hatched := v_hatched || jsonb_build_array(jsonb_build_object(
      'petId', v_picked.id,
      'petName', v_picked.name,
      'rarity', coalesce(v_picked.rarity, 'common')
    ));
    v_names := array_append(v_names, v_picked.name);
  end loop;

  v_stable := jsonb_set(v_stable, '{eggs}', to_jsonb(v_eggs), true);
  v_stable := jsonb_set(v_stable, '{potions}', to_jsonb(v_potions), true);
  v_stable := jsonb_set(v_stable, '{pets}', v_pets, true);
  v_stable := jsonb_set(v_stable, '{pityEpic}', to_jsonb(v_pity_epic), true);
  v_stable := jsonb_set(v_stable, '{pityLegendary}', to_jsonb(v_pity_leg), true);
  if v_equipped is not null then
    v_stable := jsonb_set(v_stable, '{equippedPet}', to_jsonb(v_equipped), true);
  end if;

  v_attrs := public.internal_total_attributes(v_profile.hero_class, v_profile.equipped, v_profile.allocated_stats, v_profile.buffs, v_profile.metrics, v_stable);
  v_max_hp := public.internal_expected_max_hp(v_profile.level, (v_attrs->>'con')::integer);
  v_max_mp := public.internal_expected_max_mp(v_profile.level, (v_attrs->>'int')::integer);

  update public.profiles
  set stable = v_stable,
      max_hp = v_max_hp,
      hp = least(hp, v_max_hp),
      max_mp = v_max_mp,
      mp = least(mp, v_max_mp)
  where id = v_uid
  returning * into v_profile;

  if v_profile.party_id is not null and jsonb_array_length(v_hatched) > 0 then
    insert into public.party_messages (party_id, user_id, username, kind, content)
    values (
      v_profile.party_id, v_uid, 'Sistema', 'system',
      case when jsonb_array_length(v_hatched) = 1
        then '🐣 ' || v_profile.username || ' chocou um novo mascote: ' || v_names[1] || '!'
        else '🐣 ' || v_profile.username || ' chocou ' || jsonb_array_length(v_hatched) || ' mascotes na Incubadora!'
      end
    );
  end if;

  return jsonb_build_object(
    'profile', to_jsonb(v_profile),
    'result', jsonb_build_object('allOwned', v_all_owned, 'hatched', v_hatched)
  );
end;
$$;

revoke all on function public.hatch_egg_v2(integer) from public;
grant execute on function public.hatch_egg_v2(integer) to authenticated;

-- 6. RPCs toggle_pet, toggle_cosmetic_pet, toggle_favorite_pet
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
  v_pet record;
  v_today text := public.internal_br_day_key(now());
  v_attrs jsonb;
  v_max_hp integer;
  v_max_mp integer;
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
    select * into v_pet from public.game_pet_catalog where id = p_pet_id;
    if found and v_pet.rarity = 'legendary' and coalesce(v_stable->>'attunedDate', '') <> v_today then
      v_stable := jsonb_set(v_stable, '{attunedLegendaryId}', to_jsonb(p_pet_id), true);
      v_stable := jsonb_set(v_stable, '{attunedDate}', to_jsonb(v_today), true);
    end if;
  end if;

  v_attrs := public.internal_total_attributes(v_profile.hero_class, v_profile.equipped, v_profile.allocated_stats, v_profile.buffs, v_profile.metrics, v_stable);
  v_max_hp := public.internal_expected_max_hp(v_profile.level, (v_attrs->>'con')::integer);
  v_max_mp := public.internal_expected_max_mp(v_profile.level, (v_attrs->>'int')::integer);

  update public.profiles
  set stable = v_stable,
      max_hp = v_max_hp,
      hp = least(hp, v_max_hp),
      max_mp = v_max_mp,
      mp = least(mp, v_max_mp)
  where id = v_uid
  returning * into v_profile;

  return jsonb_build_object('profile', to_jsonb(v_profile));
end;
$$;

revoke all on function public.toggle_pet(text) from public;
grant execute on function public.toggle_pet(text) to authenticated;

create or replace function public.toggle_cosmetic_pet(p_pet_id text default null, p_use boolean default null)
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
  v_next_use boolean;
begin
  if v_uid is null then raise exception 'UNAUTHENTICATED'; end if;
  perform set_config('habitquest.trusted_rpc', 'on', true);

  select * into v_profile from public.profiles where id = v_uid for update;
  if not found then raise exception 'PROFILE_NOT_FOUND'; end if;

  v_stable := coalesce(v_profile.stable, '{"eggs":0,"potions":0,"pets":{}}'::jsonb);
  v_pets := coalesce(v_stable->'pets', '{}'::jsonb);

  if p_pet_id is not null and btrim(p_pet_id) <> '' then
    if not (v_pets ? p_pet_id) then raise exception 'PET_NOT_OWNED'; end if;
    v_stable := jsonb_set(v_stable, '{cosmeticPet}', to_jsonb(p_pet_id), true);
    v_stable := jsonb_set(v_stable, '{useCosmeticPet}', to_jsonb(coalesce(p_use, true)), true);
  elsif p_use is not null then
    v_stable := jsonb_set(v_stable, '{useCosmeticPet}', to_jsonb(p_use), true);
  else
    v_next_use := not coalesce((v_stable->>'useCosmeticPet')::boolean, false);
    v_stable := jsonb_set(v_stable, '{useCosmeticPet}', to_jsonb(v_next_use), true);
  end if;

  update public.profiles set stable = v_stable where id = v_uid returning * into v_profile;
  return jsonb_build_object('profile', to_jsonb(v_profile));
end;
$$;

revoke all on function public.toggle_cosmetic_pet(text, boolean) from public;
grant execute on function public.toggle_cosmetic_pet(text, boolean) to authenticated;

create or replace function public.toggle_favorite_pet(p_pet_id text)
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
  v_favs jsonb;
begin
  if v_uid is null then raise exception 'UNAUTHENTICATED'; end if;
  perform set_config('habitquest.trusted_rpc', 'on', true);

  select * into v_profile from public.profiles where id = v_uid for update;
  if not found then raise exception 'PROFILE_NOT_FOUND'; end if;

  v_stable := coalesce(v_profile.stable, '{"eggs":0,"potions":0,"pets":{}}'::jsonb);
  v_pets := coalesce(v_stable->'pets', '{}'::jsonb);
  if not (v_pets ? p_pet_id) then raise exception 'PET_NOT_OWNED'; end if;

  v_favs := coalesce(v_stable->'favorites', '{}'::jsonb);
  if coalesce((v_favs->>p_pet_id)::boolean, false) then
    v_favs := v_favs - p_pet_id;
  else
    v_favs := jsonb_set(v_favs, ARRAY[p_pet_id], 'true'::jsonb, true);
  end if;
  v_stable := jsonb_set(v_stable, '{favorites}', v_favs, true);

  update public.profiles set stable = v_stable where id = v_uid returning * into v_profile;
  return jsonb_build_object('profile', to_jsonb(v_profile));
end;
$$;

revoke all on function public.toggle_favorite_pet(text) from public;
grant execute on function public.toggle_favorite_pet(text) to authenticated;

-- 7. Helper de Estado da Passiva Lendária (anti-pet-dancing + contagem diária)
create or replace function public.internal_can_trigger_pet_passive(
  p_metrics jsonb,
  p_stable jsonb,
  p_passive_id text,
  p_max_daily integer,
  p_today text
)
returns boolean
language plpgsql
stable
set search_path = public, pg_temp
as $$
declare
  v_eq text := nullif(coalesce(p_stable->>'equippedPet', ''), '');
  v_attuned text := nullif(coalesce(p_stable->>'attunedLegendaryId', ''), '');
  v_attuned_date text := coalesce(p_stable->>'attunedDate', '');
  v_day text := coalesce(p_metrics->'petPassiveUses'->>'dayKey', '');
  v_counts jsonb := case when v_day = p_today then coalesce(p_metrics->'petPassiveUses'->'counts', '{}'::jsonb) else '{}'::jsonb end;
  v_used integer;
begin
  if v_eq is null or v_eq <> p_passive_id then return false; end if;
  if v_attuned_date = p_today and v_attuned is not null and v_attuned <> v_eq then return false; end if;
  v_used := coalesce((v_counts->>p_passive_id)::integer, 0);
  return v_used < p_max_daily;
end;
$$;

revoke all on function public.internal_can_trigger_pet_passive(jsonb, jsonb, text, integer, text) from public, anon, authenticated;

create or replace function public.internal_record_pet_passive_use(
  p_metrics jsonb,
  p_stable jsonb,
  p_passive_id text,
  p_today text
)
returns jsonb
language plpgsql
immutable
set search_path = public, pg_temp
as $$
declare
  v_day text := coalesce(p_metrics->'petPassiveUses'->>'dayKey', '');
  v_counts jsonb := case when v_day = p_today then coalesce(p_metrics->'petPassiveUses'->'counts', '{}'::jsonb) else '{}'::jsonb end;
  v_used integer := coalesce((v_counts->>p_passive_id)::integer, 0);
  v_m jsonb := p_metrics;
  v_s jsonb := p_stable;
begin
  v_counts := jsonb_set(v_counts, ARRAY[p_passive_id], to_jsonb(v_used + 1), true);
  v_m := jsonb_set(v_m, '{petPassiveUses}', jsonb_build_object('dayKey', p_today, 'counts', v_counts), true);
  v_s := jsonb_set(v_s, '{attunedLegendaryId}', to_jsonb(p_passive_id), true);
  v_s := jsonb_set(v_s, '{attunedDate}', to_jsonb(p_today), true);
  return jsonb_build_object('metrics', v_m, 'stable', v_s);
end;
$$;

revoke all on function public.internal_record_pet_passive_use(jsonb, jsonb, text, text) from public, anon, authenticated;

-- 8. A2 + Passivas de Missão + Bond XP em Vitória de Boss:
--    claim_quest_reward, open_monthly_chest, claim_compensation, internal_claim_boss_defeats_for_user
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
  v_today text := public.internal_br_day_key(v_now);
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
  v_claimed_field text;
  v_claimed_arr jsonb;
  v_cur_val numeric := 0;
  v_target numeric := 0;
  v_base_xp integer := 0;
  v_gold integer := 0;
  v_title text := '';
  v_eggs integer := 0;
  v_potions integer := 0;
  v_weekly_gear jsonb := null;
  v_scaled_xp integer;
  v_attrs jsonb;
  v_res jsonb;
  v_inv jsonb;
  v_stable jsonb;
  v_pet_info jsonb;
  v_pet_lv integer := 1;
  v_extra_mp integer := 0;
  v_extra_sta integer := 0;
  v_rec jsonb;
begin
  if v_uid is null then raise exception 'UNAUTHENTICATED'; end if;
  perform set_config('habitquest.trusted_rpc', 'on', true);

  if p_cycle not in ('daily', 'weekly', 'monthly') then raise exception 'INVALID_CYCLE'; end if;

  select * into v_profile from public.profiles where id = v_uid for update;
  if not found then raise exception 'PROFILE_NOT_FOUND'; end if;

  select coalesce(nov2026_workout_grant, false) into v_nov_grant from public.player_grants where user_id = v_uid;
  v_metrics := coalesce(v_profile.metrics, '{}'::jsonb);
  v_stable := coalesce(v_profile.stable, '{"eggs":0,"potions":0,"pets":{}}'::jsonb);
  v_quests := public.internal_sync_quests_json(v_metrics->'quests', v_profile.study_entries, v_profile.workout_entries, coalesce(v_nov_grant, false), v_now);

  if p_cycle = 'daily' then
    if not (coalesce(v_quests->'dailyQuestIds', '[]'::jsonb) ? p_quest_id) then raise exception 'QUEST_NOT_ACTIVE'; end if;
    v_claimed_field := 'dailyClaimedIds';
  elsif p_cycle = 'weekly' then
    if not (coalesce(v_quests->'weeklyQuestIds', '[]'::jsonb) ? p_quest_id) then raise exception 'QUEST_NOT_ACTIVE'; end if;
    v_claimed_field := 'weeklyClaimedIds';
  else
    v_claimed_field := 'monthlyClaimedIds';
  end if;

  v_claimed_arr := case when jsonb_typeof(v_quests->v_claimed_field) = 'array' then v_quests->v_claimed_field else '[]'::jsonb end;
  if v_claimed_arr ? p_quest_id then
    raise exception 'QUEST_ALREADY_CLAIMED';
  end if;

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

  v_attrs := public.internal_total_attributes(v_profile.hero_class, v_profile.equipped, v_profile.allocated_stats, v_profile.buffs, v_metrics, v_stable);
  v_pet_info := v_attrs->'pet';
  v_pet_lv := coalesce((v_pet_info->>'petLevel')::integer, 1);

  -- Passiva Turkey-Gilded (+10% GP ao resgatar Missões)
  if public.internal_can_trigger_pet_passive(v_metrics, v_stable, 'Turkey-Gilded', 99, v_today) then
    v_gold := round((v_gold * 1.10)::numeric)::integer;
  end if;

  -- Passiva Hippogriff-Hopeful (+12..+20 MP e STA ao resgatar Missão, 1x/dia)
  if public.internal_can_trigger_pet_passive(v_metrics, v_stable, 'Hippogriff-Hopeful', 1, v_today) then
    v_extra_mp := 10 + v_pet_lv * 2;
    v_extra_sta := 10 + v_pet_lv * 2;
    v_rec := public.internal_record_pet_passive_use(v_metrics, v_stable, 'Hippogriff-Hopeful', v_today);
    v_metrics := v_rec->'metrics';
    v_stable := v_rec->'stable';
  end if;

  v_scaled_xp := greatest(1, round((v_base_xp * public.internal_quest_scale(v_profile.level))::numeric)::integer);
  v_res := public.internal_grant_xp_and_resources(
    v_profile.level, v_profile.xp,
    least(v_profile.max_hp, v_profile.hp + v_extra_sta),
    public.internal_expected_max_hp(v_profile.level, (v_attrs->>'con')::integer),
    least(v_profile.max_mp, v_profile.mp + v_extra_mp),
    public.internal_expected_max_mp(v_profile.level, (v_attrs->>'int')::integer),
    v_profile.gold, v_profile.buffs, (v_attrs->>'int')::integer,
    v_scaled_xp, v_gold, false, false, false,
    (v_attrs->>'con')::integer, v_profile.hero_class
  );

  v_inv := case when jsonb_typeof(v_profile.inventory) = 'array' then v_profile.inventory else '[]'::jsonb end;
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
    if coalesce((v_quests->>'monthlyBonusClaimed')::boolean, false) then raise exception 'MONTHLY_BONUS_ALREADY_CLAIMED'; end if;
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
    for v_c in select jsonb_array_elements(v_chests) loop
      if v_found_chest is null and (p_month_key is null or (v_c->>'monthKey') = p_month_key) then
        v_found_chest := v_c;
      else
        v_new_chests := v_new_chests || jsonb_build_array(v_c);
      end if;
    end loop;
    if v_found_chest is null then raise exception 'NO_PENDING_CHEST'; end if;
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

  v_stable := coalesce(v_profile.stable, '{"eggs":0,"potions":0,"pets":{}}'::jsonb);
  v_scaled_xp := greatest(1, round((v_spec_xp * public.internal_quest_scale(v_profile.level))::numeric)::integer);
  v_attrs := public.internal_total_attributes(v_profile.hero_class, v_profile.equipped, v_profile.allocated_stats, v_profile.buffs, v_metrics, v_stable);
  v_res := public.internal_grant_xp_and_resources(
    v_profile.level, v_profile.xp, v_profile.hp,
    public.internal_expected_max_hp(v_profile.level, (v_attrs->>'con')::integer),
    v_profile.mp,
    public.internal_expected_max_mp(v_profile.level, (v_attrs->>'int')::integer),
    v_profile.gold, v_profile.buffs, (v_attrs->>'int')::integer,
    v_scaled_xp, v_spec_gold, false, false, false,
    (v_attrs->>'con')::integer, v_profile.hero_class
  );

  v_inv := case when jsonb_typeof(v_profile.inventory) = 'array' then v_profile.inventory else '[]'::jsonb end;
  v_gear := public.internal_roll_gear(v_inv, v_weights);
  if v_gear is not null and not (v_inv ? (v_gear->>'id')) then
    v_inv := v_inv || jsonb_build_array(v_gear->>'id');
  end if;

  v_stable := jsonb_set(v_stable, '{eggs}', to_jsonb(coalesce((v_stable->>'eggs')::integer, 0) + v_spec_eggs), true);
  v_stable := jsonb_set(v_stable, '{potions}', to_jsonb(coalesce((v_stable->>'potions')::integer, 0) + v_spec_potions), true);

  v_metrics := jsonb_set(v_metrics, '{quests}', v_quests, true);
  v_metrics := jsonb_set(v_metrics, '{totalGoldEarned}', to_jsonb(coalesce((v_metrics->>'totalGoldEarned')::integer, 0) + v_spec_gold), true);
  v_metrics := jsonb_set(v_metrics, '{peakLevel}', to_jsonb(greatest(coalesce((v_metrics->>'peakLevel')::integer, 1), (v_res->>'level')::integer)), true);

  update public.profiles
  set
    level = (v_res->>'level')::integer, xp = (v_res->>'xp')::integer, xp_to_next = (v_res->>'xp_to_next')::integer,
    hp = (v_res->>'hp')::integer, max_hp = (v_res->>'max_hp')::integer, mp = (v_res->>'mp')::integer, max_mp = (v_res->>'max_mp')::integer,
    gold = (v_res->>'gold')::integer, inventory = v_inv, stable = v_stable, metrics = v_metrics
  where id = v_uid
  returning * into v_profile;

  if v_profile.party_id is not null then
    insert into public.party_messages (party_id, user_id, username, kind, content)
    values (
      v_profile.party_id, v_uid, 'Sistema', 'system',
      '👑 ' || v_profile.username || ' abriu o ' || v_spec_name || ' (' || v_tier || '/4 Metas Mensais): +' || v_scaled_xp || ' XP, +' || v_spec_gold || ' GP, +' || v_spec_eggs || ' Ovo(s), +' || v_spec_potions || ' Poção(ões)' ||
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
  if not found or v_grant.pending_compensation is null then raise exception 'NO_COMPENSATION'; end if;

  v_pkg := v_grant.pending_compensation;
  v_metrics := coalesce(v_profile.metrics, '{}'::jsonb);
  v_claimed := coalesce(v_metrics->'claimedCompensations', '[]'::jsonb);
  if v_claimed ? v_comp_id then raise exception 'COMPENSATION_ALREADY_CLAIMED'; end if;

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

  v_stable := coalesce(v_profile.stable, '{"eggs":0,"potions":0,"pets":{}}'::jsonb);
  v_attrs := public.internal_total_attributes(v_profile.hero_class, v_profile.equipped, v_profile.allocated_stats, v_profile.buffs, v_metrics, v_stable);
  v_res := public.internal_grant_xp_and_resources(
    v_profile.level, v_profile.xp, v_profile.hp,
    public.internal_expected_max_hp(v_profile.level, (v_attrs->>'con')::integer),
    v_profile.mp,
    public.internal_expected_max_mp(v_profile.level, (v_attrs->>'int')::integer),
    v_profile.gold, v_profile.buffs, (v_attrs->>'int')::integer,
    v_xp, v_gold, true, false, false,
    (v_attrs->>'con')::integer, v_profile.hero_class
  );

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
      '🎁 ' || v_profile.username || ' resgatou a compensação de Bosses anteriores: +' || v_xp || ' XP, +' || v_gold || ' GP!'
    );
  end if;

  return jsonb_build_object(
    'profile', to_jsonb(v_profile),
    'result', jsonb_build_object('xp', v_xp, 'gold', v_gold, 'eggs', v_eggs, 'potions', v_potions, 'gearLabel', coalesce(v_gear->>'label', null))
  );
end;
$$;

revoke all on function public.claim_compensation() from public;
grant execute on function public.claim_compensation() to authenticated;

-- 9. internal_claim_boss_defeats_for_user (integra p_stable em attrs + +150 Bond XP por Boss elegível)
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
  v_contrib record;
  v_dmg integer;
  v_assist integer;
  v_real_habits integer;
  v_hist jsonb;
  v_reward jsonb;
  v_attrs jsonb;
  v_metrics jsonb;
  v_claimed jsonb;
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
  v_today text := public.internal_br_day_key(now());
  v_bond_res jsonb;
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

    v_is_eligible := (v_real_habits > 0) or (v_defeat.boss_stage <= 26 and (v_dmg > 0 or v_assist > 0));
    if not v_is_eligible then
      v_dmg := 0;
      v_assist := 0;
    end if;

    v_reward := public.internal_boss_contrib_reward(v_dmg, v_defeat.boss_max_hp, v_defeat.reward_xp, v_defeat.reward_gold, v_assist);
    v_attrs := public.internal_total_attributes(v_profile.hero_class, v_profile.equipped, v_profile.allocated_stats, v_cur_buffs, v_metrics, v_stable);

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

      v_bond_res := public.internal_grant_pet_bond_xp(v_stable, 150, v_today, false);
      v_stable := v_bond_res->'stable';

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
        v_profile.party_id, p_user_id, 'Sistema', 'system',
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
      v_attrs := public.internal_total_attributes(v_profile.hero_class, v_profile.equipped, v_profile.allocated_stats, v_cur_buffs, v_metrics, v_stable);
      v_cur_max_hp := public.internal_expected_max_hp(v_cur_level, coalesce((v_attrs->>'con')::integer, 0));
      v_cur_hp := least(v_cur_hp, v_cur_max_hp);
      v_cur_max_mp := public.internal_expected_max_mp(v_cur_level, coalesce((v_attrs->>'int')::integer, 0));
      v_cur_mp := least(v_cur_mp, v_cur_max_mp);

      update public.profiles
      set buffs = v_cur_buffs, max_hp = v_cur_max_hp, hp = v_cur_hp, max_mp = v_cur_max_mp, mp = v_cur_mp, metrics = v_metrics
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

-- 10. forge_salvage_items usando internal_total_attributes com p_stable (para somar fragmentsPct do Mascote)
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
  v_attrs jsonb;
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
  v_slot_mult numeric;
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
  v_attrs := public.internal_total_attributes(v_profile.hero_class, v_profile.equipped, v_profile.allocated_stats, v_profile.buffs, v_metrics, v_profile.stable);
  v_deck := v_attrs->'deck';
  v_frag_pct := greatest(0, coalesce((v_deck->>'fragmentsPct')::numeric, 0))
              + case when v_profile.hero_class = 'treasure_hunter' then 10 else 0 end;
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
    v_slot_mult := case
      when coalesce(v_gear.two_handed, false) then 1.25
      when v_gear.slot in ('eyewear', 'body', 'headAccessory', 'back') then 0.60
      else 1.0
    end;
    v_mult := (case v_gear.rarity
      when 'common' then 0.6 when 'uncommon' then 0.85 when 'rare' then 1.0 when 'epic' then 1.5 when 'legendary' then 2.2 else 1.0
    end) * v_slot_mult;
    for v_i in 1..v_lv loop
      v_invested := v_invested + greatest(1, round((v_base_frags[v_i] * v_mult)::numeric)::integer);
    end loop;

    v_item_frag := v_base + round((v_invested * 0.75)::numeric)::integer;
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

-- Overload de 6 argumentos para compatibilidade com chamadas que passam p_stable
create or replace function public.internal_total_attributes(
  p_hero_class text,
  p_equipped jsonb,
  p_allocated jsonb,
  p_buffs jsonb,
  p_metrics jsonb,
  p_stable jsonb
)
returns jsonb
language sql
stable
set search_path = public, pg_temp
as $$
  select public.internal_total_attributes_v2(
    p_hero_class, p_equipped, p_allocated, p_buffs, p_metrics, p_stable
  );
$$;

revoke all on function public.internal_total_attributes(text, jsonb, jsonb, jsonb, jsonb, jsonb) from public, anon, authenticated;
