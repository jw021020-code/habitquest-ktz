-- =============================================================================
-- HabitQuest KTZ v3.3.1 — Fase 1: Hotfixes de Segurança, Exploits & Core
-- =============================================================================
-- Cobre:
--   C2: Bloqueio de compra 0 GP de itens Épicos/Lendários (drop_only = true)
--   C3/M11: Fim da cura infinita de HP via toggle CON; soma mantida apenas em upgrades permanentes
--   C5/A3: choose_hero_class restrita ao Tier 1; rebirth/redestiny limpam trial/fury; complete_class_trial exige unlock_level
--   C6: Consumo de stacks de boss_paralyzed + aplicação de boss_paralyzed_immunity
--   A1: claim_daily_checkin retorna staRestore/staminaRestored e mpRestore/mpRestored
--   A2: claim_quest_reward, open_monthly_chest e claim_compensation passam p_total_con e p_hero_class
--   A6: internal_item_effective_sum suporta p_two_handed (+55% Forja 2M)
--   A11: Recálculo de max_hp em buffs de grupo de CON e select_party_boss
--   M2: Marcos de fase 75%/50%/25% processados mesmo no golpe letal
--   M10: Limite de tamanho em profiles.appearance e rate-limit de 1s em party_messages
--   B3/B4/A7: max_mp default = 51, escalonamento de armas idênticas e min_client_info = 3.3.1
-- =============================================================================

-- 1. C2: Garantir drop_only = true em todos os Épicos/Lendários e itens sem preço
update public.game_gear_catalog
set drop_only = true
where rarity in ('epic', 'legendary') or price <= 0;

-- 2. B4: Escalonar armas de classe com stats/preços idênticos na Loja
update public.game_gear_catalog set price = 35, str = 0, int = 1, con = 1, per = 0 where id = 'weapon_healer_1';
update public.game_gear_catalog set price = 45, str = 0, int = 1, con = 2, per = 0 where id = 'weapon_healer_2';
update public.game_gear_catalog set price = 35, str = 1, int = 0, con = 0, per = 1 where id = 'weapon_rogue_1';
update public.game_gear_catalog set price = 45, str = 1, int = 0, con = 0, per = 2 where id = 'weapon_rogue_2';
update public.game_gear_catalog set price = 56, str = 1, int = 0, con = 1, per = 2 where id = 'weapon_rogue_3';
update public.game_gear_catalog set price = 98, str = 2, int = 0, con = 1, per = 4 where id = 'weapon_rogue_4';
update public.game_gear_catalog set price = 180, str = 1, int = 7, con = 2, per = 4 where id = 'weapon_wizard_2';
update public.game_gear_catalog set price = 230, str = 1, int = 9, con = 2, per = 5 where id = 'weapon_wizard_3';
update public.game_gear_catalog set price = 280, str = 1, int = 10, con = 3, per = 6 where id = 'weapon_wizard_4';
update public.game_gear_catalog set price = 322, str = 1, int = 12, con = 3, per = 7 where id = 'weapon_wizard_5';

-- 3. B3: Default max_mp alinhado com computeExpectedMaxMp(1, 0) = 51
alter table public.profiles alter column max_mp set default 51;

-- 4. C4: Remover piso fixo 0.05 de internal_effort_drop_chance para evitar farm por fatiamento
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
  v_scale numeric := least(1.5::numeric, greatest(0::numeric, coalesce(p_effort_factor, 0)) / 1.5);
begin
  return least(0.50::numeric, v_base * v_scale);
end;
$$;

revoke all on function public.internal_effort_drop_chance(integer, numeric, numeric) from public, anon, authenticated;

-- 5. C6: Helper para consumir stacks de boss_paralyzed e aplicar boss_paralyzed_immunity
create or replace function public.internal_consume_boss_paralyze(p_party_id uuid)
returns boolean
language plpgsql
set search_path = public, pg_temp
as $$
declare
  v_party public.parties%rowtype;
  v_effects jsonb;
  v_new_effects jsonb := '[]'::jsonb;
  v_elem jsonb;
  v_consumed boolean := false;
  v_became_immune boolean := false;
  v_stacks integer;
begin
  if p_party_id is null then
    return false;
  end if;

  select * into v_party from public.parties where id = p_party_id for update;
  if not found then
    return false;
  end if;

  v_effects := case when jsonb_typeof(v_party.status_effects) = 'array' then v_party.status_effects else '[]'::jsonb end;

  for v_elem in select jsonb_array_elements(v_effects)
  loop
    if (v_elem->>'id') = 'boss_paralyzed' and coalesce((v_elem->>'stacks')::integer, 0) > 0 then
      v_consumed := true;
      v_stacks := coalesce((v_elem->>'stacks')::integer, 0) - 1;
      if v_stacks > 0 then
        v_new_effects := v_new_effects || jsonb_build_array(jsonb_set(v_elem, '{stacks}', to_jsonb(v_stacks), true));
      else
        v_became_immune := true;
      end if;
    elsif (v_elem->>'id') = 'boss_paralyzed_immunity' and v_became_immune then
      continue;
    else
      v_new_effects := v_new_effects || jsonb_build_array(v_elem);
    end if;
  end loop;

  if not v_consumed then
    return false;
  end if;

  if v_became_immune then
    select coalesce(jsonb_agg(e), '[]'::jsonb) into v_new_effects
    from jsonb_array_elements(v_new_effects) e
    where e->>'id' <> 'boss_paralyzed_immunity';
    v_new_effects := v_new_effects || jsonb_build_array(jsonb_build_object(
      'id', 'boss_paralyzed_immunity',
      'stacks', 5,
      'expiresOn', 'boss_change'
    ));
  end if;

  update public.parties set status_effects = v_new_effects where id = p_party_id;
  return true;
end;
$$;

revoke all on function public.internal_consume_boss_paralyze(uuid) from public, anon, authenticated;

-- 6. A6: internal_item_effective_sum com suporte a p_two_handed (+55% Forja 2M)
drop function if exists public.internal_item_effective_sum(integer, integer, integer, integer, text, text, integer);
create or replace function public.internal_item_effective_sum(
  p_str integer,
  p_int integer,
  p_con integer,
  p_per integer,
  p_item_class text,
  p_hero_class text,
  p_enh integer,
  p_two_handed boolean default false
)
returns integer
language plpgsql
stable
set search_path = public, pg_temp
as $$
declare
  v_enh integer := least(5, greatest(0, coalesce(p_enh, 0)));
  v_pct_table numeric[] := ARRAY[0, 0.08, 0.16, 0.25, 0.35, 0.45];
  v_pct_2h_table numeric[] := ARRAY[0, 0.10, 0.20, 0.30, 0.42, 0.55];
  v_pct numeric;
  v_power integer := coalesce(p_str, 0) + coalesce(p_int, 0) + coalesce(p_con, 0) + coalesce(p_per, 0);
  v_max_stat integer;
  v_es integer; v_ei integer; v_ec integer; v_ep integer;
  v_aff numeric;
  v_gear_families text[] := public.internal_class_gear_families(p_hero_class);
begin
  if v_enh > 0 and v_power >= 1 then
    v_pct := case when coalesce(p_two_handed, false) then v_pct_2h_table[v_enh + 1] else v_pct_table[v_enh + 1] end;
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
  v_aff := case
    when array_length(v_gear_families, 1) >= 1 and p_item_class = v_gear_families[1] then 1.5::numeric
    when array_length(v_gear_families, 1) >= 2 and p_item_class = v_gear_families[2] then 1.3::numeric
    else 1.0::numeric
  end;
  return (
    round((v_es * v_aff)::numeric)::integer
    + round((v_ei * v_aff)::numeric)::integer
    + round((v_ec * v_aff)::numeric)::integer
    + round((v_ep * v_aff)::numeric)::integer
  );
end;
$$;

revoke all on function public.internal_item_effective_sum(integer, integer, integer, integer, text, text, integer, boolean) from public, anon, authenticated;

-- 7. C2 + C3: buy_shop_item & buy_shop_batch (bloqueio drop_only/epic/legendary/price<=0 e hp=least(v_max_hp, hp))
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
  v_weapon_2h boolean := false;
  v_removed_other boolean := false;
  v_attrs jsonb;
  v_max_hp integer;
  v_max_mp integer;
  v_after text := coalesce(nullif(p_after_buy, ''), 'bag');
begin
  if v_uid is null then raise exception 'UNAUTHENTICATED'; end if;
  perform set_config('habitquest.trusted_rpc', 'on', true);

  if v_after not in ('bag', 'equip', 'costume') then raise exception 'INVALID_AFTER_BUY'; end if;
  select * into v_gear from public.game_gear_catalog where id = p_item_id;
  if not found then raise exception 'ITEM_NOT_FOUND'; end if;
  if v_gear.drop_only or v_gear.rarity in ('epic', 'legendary') or v_gear.price <= 0 then
    raise exception 'DROP_ONLY_ITEM: Itens épicos e lendários só podem ser obtidos por drop!';
  end if;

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
  v_max_hp := public.internal_expected_max_hp(v_profile.level, (v_attrs->>'con')::integer);
  v_max_mp := public.internal_expected_max_mp(v_profile.level, (v_attrs->>'int')::integer);

  update public.profiles
  set
    gold = gold - v_gear.price,
    inventory = v_inv,
    equipped = v_equipped,
    costume = v_costume,
    metrics = v_metrics,
    max_hp = v_max_hp,
    hp = least(hp, v_max_hp),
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
  v_max_hp integer;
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
    if not found or v_gear.drop_only or v_gear.rarity in ('epic', 'legendary') or v_gear.price <= 0 then continue; end if;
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
          if 'weapon' = any(v_equipped_slots) then continue; end if;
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
          if 'weapon' = any(v_equipped_slots) then continue; end if;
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
  v_max_hp := public.internal_expected_max_hp(v_profile.level, (v_attrs->>'con')::integer);
  v_max_mp := public.internal_expected_max_mp(v_profile.level, (v_attrs->>'int')::integer);

  update public.profiles
  set
    gold = v_rem_gold,
    inventory = v_inv,
    equipped = v_equipped,
    costume = v_costume,
    metrics = v_metrics,
    max_hp = v_max_hp,
    hp = least(hp, v_max_hp),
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

-- 8. C3 + A6: manage_equipment & toggle_deck_card (hp = least(hp, v_max_hp) e 2H em auto_best)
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
  v_max_hp integer;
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
    foreach v_sl in array v_slots loop
      select id into v_best_id
      from public.game_gear_catalog
      where (v_inv ? id) and slot = v_sl and (str + int + con + per) > 0
      order by public.internal_item_effective_sum(
        str, int, con, per, hero_class, v_profile.hero_class,
        coalesce((v_metrics->'itemEnhancements'->>id)::integer, 0),
        coalesce(two_handed, false)
      ) desc, price desc
      limit 1;
      if v_best_id is not null then
        v_equipped := jsonb_set(v_equipped, ARRAY[v_sl], to_jsonb(v_best_id), true);
      end if;
    end loop;

    select id, public.internal_item_effective_sum(
      str, int, con, per, hero_class, v_profile.hero_class,
      coalesce((v_metrics->'itemEnhancements'->>id)::integer, 0),
      true
    )
    into v_best_2h_id, v_best_2h_score
    from public.game_gear_catalog
    where (v_inv ? id) and slot = 'weapon' and two_handed = true and (str + int + con + per) > 0
    order by 2 desc, price desc limit 1;

    select id, public.internal_item_effective_sum(
      str, int, con, per, hero_class, v_profile.hero_class,
      coalesce((v_metrics->'itemEnhancements'->>id)::integer, 0),
      false
    )
    into v_best_1h_id, v_best_1h_score
    from public.game_gear_catalog
    where (v_inv ? id) and slot = 'weapon' and two_handed = false and (str + int + con + per) > 0
    order by 2 desc, price desc limit 1;

    select id, public.internal_item_effective_sum(
      str, int, con, per, hero_class, v_profile.hero_class,
      coalesce((v_metrics->'itemEnhancements'->>id)::integer, 0),
      false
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
  v_max_hp := public.internal_expected_max_hp(v_profile.level, (v_attrs->>'con')::integer);
  v_max_mp := public.internal_expected_max_mp(v_profile.level, (v_attrs->>'int')::integer);

  update public.profiles
  set equipped = v_equipped,
      max_hp = v_max_hp,
      hp = least(hp, v_max_hp),
      max_mp = v_max_mp,
      mp = least(mp, v_max_mp)
  where id = v_uid
  returning * into v_profile;

  return jsonb_build_object('profile', to_jsonb(v_profile), 'result', jsonb_build_object('attrs', v_attrs));
end;
$$;

revoke all on function public.manage_equipment(text, text, text) from public;
grant execute on function public.manage_equipment(text, text, text) to authenticated;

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
  v_max_hp integer;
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
  v_max_hp := public.internal_expected_max_hp(v_profile.level, (v_attrs->>'con')::integer);
  v_max_mp := public.internal_expected_max_mp(v_profile.level, (v_attrs->>'int')::integer);

  update public.profiles
  set metrics = v_metrics,
      max_hp = v_max_hp,
      hp = least(hp, v_max_hp),
      max_mp = v_max_mp,
      mp = least(mp, v_max_mp)
  where id = v_uid
  returning * into v_profile;

  return jsonb_build_object('profile', to_jsonb(v_profile), 'result', jsonb_build_object('action', v_action));
end;
$$;

revoke all on function public.toggle_deck_card(text) from public;
grant execute on function public.toggle_deck_card(text) to authenticated;

-- 9. M11: Restaurar soma de ganho permanente de CON em forge_upgrade_item e allocate_stat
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
  v_slot_mult numeric;
  v_mult numeric;
  v_cost_frag integer;
  v_cost_gold integer;
  v_attrs jsonb;
  v_max_hp integer;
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

  v_slot_mult := case
    when coalesce(v_gear.two_handed, false) then 1.25
    when v_gear.slot in ('eyewear', 'body', 'headAccessory', 'back') then 0.60
    else 1.0
  end;
  v_mult := (case v_gear.rarity
    when 'common' then 0.6 when 'uncommon' then 0.85 when 'rare' then 1.0 when 'epic' then 1.5 when 'legendary' then 2.2 else 1.0
  end) * v_slot_mult;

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
  v_max_hp := public.internal_expected_max_hp(v_profile.level, (v_attrs->>'con')::integer);
  v_max_mp := public.internal_expected_max_mp(v_profile.level, (v_attrs->>'int')::integer);

  update public.profiles
  set gold = gold - v_cost_gold,
      metrics = v_metrics,
      max_hp = v_max_hp,
      hp = least(v_max_hp, hp + greatest(0, v_max_hp - max_hp)),
      max_mp = v_max_mp,
      mp = least(mp, v_max_mp)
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

create or replace function public.allocate_stat(p_stat text, p_amount integer default 1)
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
  v_total_allowed integer;
  v_free integer;
  v_amt integer := least(20, greatest(1, coalesce(p_amount, 1)));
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
  v_total_allowed := greatest(0, v_profile.level - 1) + (greatest(1, v_profile.level) / 5) * 5;
  v_free := greatest(0, v_total_allowed - v_spent);
  if v_free <= 0 then raise exception 'NO_FREE_POINTS'; end if;

  v_amt := least(v_amt, v_free);
  v_alloc := jsonb_set(v_alloc, ARRAY[p_stat], to_jsonb(coalesce((v_alloc->>p_stat)::integer, 0) + v_amt), true);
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

revoke all on function public.allocate_stat(text, integer) from public;
grant execute on function public.allocate_stat(text, integer) to authenticated;

-- 10. C5 + A3: choose_hero_class (apenas Tier 1), rebirth_hero, use_redestiny_scroll e complete_class_trial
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
  v_max_hp integer;
  v_max_mp integer;
  v_label text;
begin
  if v_uid is null then raise exception 'UNAUTHENTICATED'; end if;
  perform set_config('habitquest.trusted_rpc', 'on', true);

  select * into v_class from public.game_classes where id = p_class and is_selectable = true and tier = 1;
  if not found then raise exception 'INVALID_CLASS'; end if;

  select * into v_profile from public.profiles where id = v_uid for update;
  if not found then raise exception 'PROFILE_NOT_FOUND'; end if;

  if v_profile.hero_class <> 'apprentice' then
    raise exception 'CLASS_ALREADY_LOCKED';
  end if;

  if v_profile.level < v_class.unlock_level then
    if v_class.unlock_level = 5 then
      raise exception 'CLASS_REQUIRES_LEVEL_5';
    end if;
    raise exception 'CLASS_REQUIRES_LEVEL';
  end if;

  v_attrs := public.internal_total_attributes(p_class, v_profile.equipped, v_profile.allocated_stats, v_profile.buffs, coalesce(v_profile.metrics, '{}'::jsonb));
  v_max_hp := public.internal_expected_max_hp(v_profile.level, (v_attrs->>'con')::integer);
  v_max_mp := public.internal_expected_max_mp(v_profile.level, (v_attrs->>'int')::integer);

  update public.profiles
  set hero_class = p_class,
      max_hp = v_max_hp,
      hp = least(hp, v_max_hp),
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

  v_gold_bonus := case when coalesce(v_profile.rebirths, 0) = 0 then 50 else 0 end;
  v_metrics := coalesce(v_profile.metrics, '{}'::jsonb) - 'activeClassTrial' - 'furyStacks';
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

create or replace function public.use_redestiny_scroll()
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_uid uuid := auth.uid();
  v_profile public.profiles%rowtype;
  v_grant record;
  v_metrics jsonb;
  v_attrs jsonb;
  v_new_max_hp integer;
  v_new_max_mp integer;
begin
  if v_uid is null then raise exception 'UNAUTHENTICATED'; end if;
  perform set_config('habitquest.trusted_rpc', 'on', true);

  select * into v_grant from public.player_grants where user_id = v_uid for update;
  if not found or not coalesce(v_grant.redestiny_scroll_available, false) then
    raise exception 'NO_REDESTINY_SCROLL: Nenhum Pergaminho de Redestino disponível.';
  end if;

  select * into v_profile from public.profiles where id = v_uid for update;
  if not found then raise exception 'PROFILE_NOT_FOUND'; end if;

  v_metrics := coalesce(v_profile.metrics, '{}'::jsonb) - 'activeClassTrial' - 'furyStacks';
  v_metrics := jsonb_set(v_metrics, '{postureState}', '{"guardCharges":0,"critGuarantee":false,"shadowCharges":0}'::jsonb, true);
  v_metrics := jsonb_set(v_metrics, '{statusEffects}', '[]'::jsonb, true);

  v_attrs := public.internal_total_attributes('apprentice', v_profile.equipped, '{"str":0,"int":0,"con":0,"per":0}'::jsonb, v_profile.buffs, v_metrics);
  v_new_max_hp := public.internal_expected_max_hp(v_profile.level, (v_attrs->>'con')::integer);
  v_new_max_mp := public.internal_expected_max_mp(v_profile.level, (v_attrs->>'int')::integer);

  update public.profiles
  set
    hero_class = 'apprentice',
    allocated_stats = '{"str":0,"int":0,"con":0,"per":0}'::jsonb,
    max_hp = v_new_max_hp,
    hp = least(v_new_max_hp, hp),
    max_mp = v_new_max_mp,
    mp = least(v_new_max_mp, mp),
    metrics = v_metrics
  where id = v_uid
  returning * into v_profile;

  update public.player_grants
  set redestiny_scroll_available = false
  where user_id = v_uid;

  return jsonb_build_object('profile', to_jsonb(v_profile), 'party', null, 'result', '{}'::jsonb);
end;
$$;

revoke all on function public.use_redestiny_scroll() from public;
grant execute on function public.use_redestiny_scroll() to authenticated;

create or replace function public.complete_class_trial()
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_uid uuid := auth.uid();
  v_profile public.profiles%rowtype;
  v_party public.parties%rowtype;
  v_metrics jsonb;
  v_trial jsonb;
  v_target text;
  v_prog jsonb;
  v_cls record;
  v_ready boolean := false;
  v_attrs jsonb;
  v_new_max_hp integer;
  v_new_max_mp integer;
begin
  if v_uid is null then raise exception 'UNAUTHENTICATED'; end if;
  perform set_config('habitquest.trusted_rpc', 'on', true);

  select * into v_profile from public.profiles where id = v_uid for update;
  if not found then raise exception 'PROFILE_NOT_FOUND'; end if;

  v_metrics := coalesce(v_profile.metrics, '{}'::jsonb);
  v_trial := v_metrics->'activeClassTrial';
  if v_trial is null or jsonb_typeof(v_trial) <> 'object' then
    raise exception 'TRIAL_NOT_ACTIVE: Nenhuma provação em andamento.';
  end if;

  v_target := v_trial->>'targetClassId';
  v_prog := coalesce(v_trial->'progress', '{}'::jsonb);
  select * into v_cls from public.game_classes where id = v_target;
  if not found or v_cls.tier <> 2 or v_profile.hero_class <> v_cls.parent_class_id then
    raise exception 'TRIAL_INVALID_STATE';
  end if;
  if v_profile.level < v_cls.unlock_level then
    raise exception 'TRIAL_LEVEL_LOW: Alcance o Nível % para concluir esta Provação.', v_cls.unlock_level;
  end if;

  v_ready := case v_target
    when 'berserker' then coalesce((v_prog->>'workouts')::int,0) >= 3 and coalesce((v_prog->>'warrior_dps_skills')::int,0) >= 5
    when 'knight' then coalesce((v_prog->>'checkins')::int,0) >= 4 and coalesce((v_prog->>'warrior_group_skills')::int,0) >= 4
    when 'arcane_blade' then coalesce((v_prog->>'workouts')::int,0) >= 2 and coalesce((v_prog->>'study_minutes')::int,0) >= 180 and coalesce((v_prog->>'warrior_skills')::int,0) >= 4
    when 'guardian' then coalesce((v_prog->>'checkins')::int,0) >= 5 and coalesce((v_prog->>'guarded_actions')::int,0) >= 3
    when 'oracle' then coalesce((v_prog->>'study_minutes')::int,0) >= 240 and coalesce((v_prog->>'healer_skills')::int,0) >= 4
    when 'templar' then coalesce((v_prog->>'workouts')::int,0) >= 2 and coalesce((v_prog->>'shield_bash_casts')::int,0) >= 4
    when 'herald' then coalesce((v_prog->>'checkins')::int,0) >= 4 and coalesce((v_prog->>'workouts')::int,0) >= 2 and coalesce((v_prog->>'guild_bastion_casts')::int,0) >= 3
    when 'assassin' then coalesce((v_prog->>'workouts')::int,0) >= 2 and coalesce((v_prog->>'agile_dash_casts')::int,0) >= 4 and coalesce((v_prog->>'shadow_actions')::int,0) >= 3
    when 'ranger' then coalesce((v_prog->>'workouts')::int,0) >= 2 and coalesce((v_prog->>'study_minutes')::int,0) >= 180 and coalesce((v_prog->>'mark_prey_casts')::int,0) >= 3
    when 'treasure_hunter' then coalesce((v_prog->>'checkins')::int,0) >= 4 and coalesce((v_prog->>'pilfer_casts')::int,0) >= 4 and coalesce((v_prog->>'gold_earned')::int,0) >= 250
    when 'arcane_conjuror' then coalesce((v_prog->>'study_minutes')::int,0) >= 300 and coalesce((v_prog->>'overcharged_studies')::int,0) >= 3
    when 'elementalist' then coalesce((v_prog->>'study_minutes')::int,0) >= 240 and coalesce((v_prog->>'wizard_skills')::int,0) >= 4
    when 'war_mage' then coalesce((v_prog->>'study_minutes')::int,0) >= 240 and coalesce((v_prog->>'workouts')::int,0) >= 2 and coalesce((v_prog->>'wizard_skills')::int,0) >= 4
    else false
  end;

  if not v_ready then
    raise exception 'TRIAL_INCOMPLETE: Complete todos os objetivos da Provação antes de selar a evolução.';
  end if;

  v_metrics := v_metrics - 'activeClassTrial';
  v_attrs := public.internal_total_attributes(v_target, v_profile.equipped, v_profile.allocated_stats, v_profile.buffs, v_metrics);
  v_new_max_hp := public.internal_expected_max_hp(v_profile.level, (v_attrs->>'con')::integer);
  v_new_max_mp := public.internal_expected_max_mp(v_profile.level, (v_attrs->>'int')::integer);

  update public.profiles
  set
    hero_class = v_target,
    max_hp = v_new_max_hp,
    hp = least(v_new_max_hp, greatest(hp, v_new_max_hp)),
    max_mp = v_new_max_mp,
    mp = least(v_new_max_mp, greatest(mp, v_new_max_mp)),
    metrics = v_metrics
  where id = v_uid
  returning * into v_profile;

  if v_profile.party_id is not null then
    select * into v_party from public.parties where id = v_profile.party_id;
    insert into public.party_messages (party_id, user_id, username, kind, content)
    values (v_profile.party_id, v_uid, 'Sistema', 'system', '🌟 ' || v_profile.username || ' concluiu a Provação e evoluiu para ' || v_cls.label || ' (Tier 2)!');
  end if;

  return jsonb_build_object(
    'profile', to_jsonb(v_profile),
    'party', case when v_party.id is not null then to_jsonb(v_party) else null end,
    'result', jsonb_build_object('evolvedTo', v_target)
  );
end;
$$;

revoke all on function public.complete_class_trial() from public;
grant execute on function public.complete_class_trial() to authenticated;

-- 11. A11: Recalcular max_hp em select_party_boss ao zerar buffs
create or replace function public.select_party_boss(p_stage integer, p_cycle integer default 0)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_uid uuid := auth.uid();
  v_profile public.profiles%rowtype;
  v_party public.parties%rowtype;
  v_chosen record;
  v_new_inst uuid := gen_random_uuid();
  v_active_cnt integer := 5;
  v_m record;
  v_m_attrs jsonb;
  v_m_max_hp integer;
  v_m_max_mp integer;
begin
  if v_uid is null then raise exception 'UNAUTHENTICATED'; end if;
  perform set_config('habitquest.trusted_rpc', 'on', true);

  select * into v_profile from public.profiles where id = v_uid for update;
  if not found then raise exception 'PROFILE_NOT_FOUND'; end if;
  if v_profile.party_id is null then raise exception 'NOT_IN_PARTY'; end if;

  select * into v_party from public.parties where id = v_profile.party_id for update;
  if not found then raise exception 'PARTY_NOT_FOUND'; end if;
  if v_party.leader_id <> v_uid then raise exception 'ONLY_LEADER_CAN_SELECT_BOSS'; end if;

  v_active_cnt := public.internal_guild_active_count(v_party.id);
  select * into v_chosen from public.internal_progressive_boss(greatest(1, coalesce(p_stage, 1)), v_active_cnt);

  update public.parties
  set
    boss_instance_id = v_new_inst,
    boss_stage = v_chosen.target_stage,
    boss_id = v_chosen.boss_id,
    boss_name = v_chosen.boss_name,
    boss_hp = v_chosen.max_hp,
    boss_max_hp = v_chosen.max_hp,
    boss_attack = v_chosen.boss_attack,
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

  for v_m in select * from public.profiles where party_id = v_party.id for update
  loop
    v_m.buffs := '{"str":0,"int":0,"con":0,"per":0}'::jsonb;
    v_m.metrics := jsonb_set(
      jsonb_set(
        jsonb_set(
          jsonb_set(
            jsonb_set(
              jsonb_set(
                jsonb_set(
                  jsonb_set(
                    jsonb_set(
                      coalesce(v_m.metrics, '{}'::jsonb),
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
            coalesce(v_m.metrics->'bossStageHistory', '{}'::jsonb) - (v_chosen.target_stage::text),
            true
          ),
          '{postureState}', '{"guardCharges":0,"critGuarantee":false,"shadowCharges":0}'::jsonb, true
        ),
        '{statusEffects}', '[]'::jsonb, true
      ),
      '{furyStacks}', '0'::jsonb, true
    );
    v_m_attrs := public.internal_total_attributes(v_m.hero_class, v_m.equipped, v_m.allocated_stats, v_m.buffs, v_m.metrics);
    v_m_max_hp := public.internal_expected_max_hp(v_m.level, (v_m_attrs->>'con')::integer);
    v_m_max_mp := public.internal_expected_max_mp(v_m.level, (v_m_attrs->>'int')::integer);
    update public.profiles
    set buffs = v_m.buffs,
        metrics = v_m.metrics,
        max_hp = v_m_max_hp,
        hp = least(v_m.hp, v_m_max_hp),
        max_mp = v_m_max_mp,
        mp = least(v_m.mp, v_m_max_mp)
    where id = v_m.id;
  end loop;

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

-- 12. M2: Marcos de fase 75/50/25% avaliados antes do split de golpe letal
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

    v_new_hp := greatest(0, v_party.boss_hp - v_rem_dmg);
    v_phases := coalesce(v_party.boss_phases_triggered, array[]::integer[]);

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

    if v_party.boss_hp - v_rem_dmg > 0 then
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
        boss_instance_id = v_new_inst,
        boss_stage = v_next_boss.target_stage,
        boss_id = v_next_boss.boss_id,
        boss_name = v_next_boss.boss_name,
        boss_hp = v_next_boss.max_hp,
        boss_max_hp = v_next_boss.max_hp,
        boss_attack = v_next_boss.boss_attack,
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

      insert into public.party_messages (party_id, user_id, username, kind, content)
      values (
        p_party_id,
        p_user_id,
        'Sistema',
        'system',
        '🏆 ' || p_username || ' desferiu o golpe final e derrotou ' || v_last_boss_name || '! Próximo Boss: #' || v_next_boss.target_stage || ' ' || v_next_boss.boss_name || ' (' || v_next_boss.max_hp || ' HP)!'
      );
    end if;
  end loop;

  return jsonb_build_object(
    'defeated', coalesce(array_length(v_defeated_ids, 1), 0) > 0,
    'defeatIds', to_jsonb(v_defeated_ids),
    'defeatedBossName', v_last_boss_name,
    'party', to_jsonb(v_party)
  );
end;
$$;

revoke all on function public.internal_apply_boss_damage(uuid, uuid, text, integer, integer, text, boolean) from public, anon, authenticated;

-- 13. M10: Hardening de appearance (<= 4096 bytes) e rate-limit de 1s em party_messages
create or replace function public.protect_profile_progression()
returns trigger
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_key text;
  v_val text;
  v_allowed_slots text[] := ARRAY['weapon', 'shield', 'armor', 'head', 'headAccessory', 'eyewear', 'body', 'back'];
begin
  if coalesce(auth.role(), '') <> 'authenticated' then
    return new;
  end if;
  if coalesce(current_setting('habitquest.trusted_rpc', true), '') = 'on' then
    return new;
  end if;

  if new.level is distinct from old.level
     or new.xp is distinct from old.xp
     or new.xp_to_next is distinct from old.xp_to_next
     or new.hp is distinct from old.hp
     or new.max_hp is distinct from old.max_hp
     or new.mp is distinct from old.mp
     or new.max_mp is distinct from old.max_mp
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

  if new.appearance is not null then
    if jsonb_typeof(new.appearance) <> 'object' then
      raise exception 'INVALID_APPEARANCE: Formato de aparência inválido.';
    end if;
    if octet_length(new.appearance::text) > 4096 then
      raise exception 'APPEARANCE_TOO_LARGE: Payload de aparência excede o limite de 4KB.';
    end if;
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

create or replace function public.protect_party_message_insert()
returns trigger
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_real_username text;
  v_real_party_id uuid;
  v_last_msg timestamptz;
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

  select max(created_at) into v_last_msg
  from public.party_messages
  where user_id = auth.uid() and kind = 'chat' and created_at > now() - interval '1 second';
  if v_last_msg is not null then
    raise exception 'CHAT_RATE_LIMIT: Aguarde 1 segundo entre mensagens.';
  end if;

  new.username := v_real_username;
  new.content := btrim(coalesce(new.content, ''));
  if new.content = '' or char_length(new.content) > 500 then
    raise exception 'INVALID_CHAT_MESSAGE: Mensagem deve ter entre 1 e 500 caracteres.';
  end if;
  return new;
end;
$$;

-- 14. A7: Atualizar versão mínima para 3.3.1
insert into public.app_config (id, min_client_info)
values ('global', 'habitquest-ktz/3.3.1')
on conflict (id) do update
  set min_client_info = excluded.min_client_info,
      updated_at = now();

-- 15. A1: claim_daily_checkin compatível com staRestore/staminaRestored e mpRestore/mpRestored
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
      'staRestore', v_sta_restore,
      'mpRestore', v_mp_restore,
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
