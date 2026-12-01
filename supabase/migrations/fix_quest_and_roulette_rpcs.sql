-- Corrige 2 bugs de RPC no Supabase:
-- 1) Remove a sobrecarga antiga (14 parâmetros) de public.internal_grant_xp_and_resources,
--    que conflitava com a assinatura da v2.1.0 (16 parâmetros com defaults) ao resgatar missões.
-- 2) Corrige public.spin_roulette() para não acessar v_gear.id / v_gear.name quando o prêmio
--    não for um equipamento (evitando o erro 'record "v_gear" is not assigned yet').

drop function if exists public.internal_grant_xp_and_resources(
  integer,
  integer,
  integer,
  integer,
  integer,
  integer,
  integer,
  jsonb,
  integer,
  integer,
  integer,
  boolean,
  boolean,
  boolean
);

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
