-- =============================================================================
-- HabitQuest KTZ v3.3.1 — Fase 3: Combate Tier 2, Passivas & Integração Pets
-- =============================================================================
-- Cobre:
--   C1: Bond XP e 26 Passivas Lendárias em log_workout_entry, log_study_entry e cast_class_skill
--   C4: Mínimos por lançamento (>=5 min/qs estudo, >=0.5 km corrida/caminhada) + mpRemainder fracionário
--   C6: Consumo de stacks de boss_paralyzed em todas as ações com contra-ataque
--   C7: Todas as passivas Tier 2 e efeitos de skills faltantes (boss_blinded, power_trance,
--       arcane_blade, templar, war_mage, assassin, ranger, elementalist, herald, oracle, etc.)
--   C8: hybridTax = 0.96x e curas híbridas sem hybridTax
--   A4: Rejeição de combos proibidos (cardio+musc, minutes+questions)
--   A11/A12/M1/M2/M3/M4: max_hp em buffs, log buffs duplos, off-by-one trial, marcos de fase,
--       curas Tier 2, war_siphon pós-dano e feedback de fragmentos
-- =============================================================================

-- 1. internal_compute_stamina_loss (VOLATILE por causa do roll de boss_blinded; inclui herald -10%)
create or replace function public.internal_compute_stamina_loss(
  p_boss_attack integer,
  p_boss_stage integer,
  p_total_con integer,
  p_hero_class text,
  p_boss_weak boolean,
  p_guard integer,
  p_shadow integer,
  p_extra_mult numeric,
  p_deck_mit numeric,
  p_party_effects jsonb
)
returns integer
language plpgsql
volatile
set search_path = public, pg_temp
as $$
declare
  v_paralyzed boolean := false;
  v_has_aura boolean := false;
  v_has_control boolean := false;
  v_blind_pct numeric := 0;
  v_family text := public.internal_class_family(p_hero_class);
  v_onboarding numeric := case when coalesce(p_boss_stage, 1) <= 5 then 0.80 else 1.0 end;
  v_raw_threat numeric := (greatest(1, coalesce(p_boss_attack, 12)) * 1.20 + least(100, greatest(1, coalesce(p_boss_stage, 1))) * 0.22) * v_onboarding;
  v_con_mit numeric := public.internal_con_mitigation(p_total_con);
  v_healer_mit numeric := case when v_family = 'healer' then 0.85 else 1.0 end;
  v_spec_mit numeric := 1.0;
  v_aura_mit numeric := 1.0;
  v_weak_mult numeric := case when p_boss_weak then 0.75 else 1.0 end;
  v_guard_mult numeric := case when coalesce(p_guard, 0) > 0 then (case when p_hero_class = 'guardian' then 0.40 else 0.50 end) else 1.0 end;
  v_shadow_mult numeric := case when coalesce(p_shadow, 0) > 0 then (case when p_hero_class = 'assassin' then 0.50 else 0.60 end) else 1.0 end;
begin
  if jsonb_typeof(p_party_effects) = 'array' then
    select exists(select 1 from jsonb_array_elements(p_party_effects) e where e->>'id' = 'boss_paralyzed' and coalesce((e->>'stacks')::integer, 0) > 0) into v_paralyzed;
    if v_paralyzed then
      return 0;
    end if;
    select coalesce(max((e->>'value')::numeric), 0) into v_blind_pct
    from jsonb_array_elements(p_party_effects) e
    where e->>'id' = 'boss_blinded';
    if v_blind_pct > 0 and random()::numeric < (v_blind_pct / 100.0) then
      return 0;
    end if;
    select exists(select 1 from jsonb_array_elements(p_party_effects) e where e->>'id' = 'party_sta_aura') into v_has_aura;
    select exists(select 1 from jsonb_array_elements(p_party_effects) e where e->>'id' in ('boss_blinded', 'mr_shred', 'boss_paralyzed')) into v_has_control;
  end if;

  if v_has_aura then v_aura_mit := 0.85; end if;
  if p_hero_class in ('guardian', 'knight') then
    v_spec_mit := 0.90;
  elsif p_hero_class = 'herald' then
    v_spec_mit := 0.90;
  elsif p_hero_class = 'war_mage' then
    v_spec_mit := 0.88;
  elsif p_hero_class = 'elementalist' and (p_boss_weak or v_has_control) then
    v_spec_mit := 0.85;
  end if;

  return greatest(2, round((v_raw_threat * v_con_mit * v_healer_mit * v_spec_mit * v_aura_mit * v_weak_mult * v_guard_mult * v_shadow_mult * coalesce(p_extra_mult, 1.0) * coalesce(p_deck_mit, 1.0))::numeric)::integer);
end;
$$;

revoke all on function public.internal_compute_stamina_loss(integer, integer, integer, text, boolean, integer, integer, numeric, numeric, jsonb) from public, anon, authenticated;

-- 2. log_workout_entry (C1 + C4 + C6 + C7 + A4 + M1 + M2)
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
  v_pet jsonb;
  v_pet_lv integer := 1;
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
  v_had_guard boolean := false;
  v_crit_guar boolean;
  v_shadow integer;
  v_had_shadow boolean := false;
  v_level_scale numeric;
  v_exhaust_mult numeric;
  v_vuln_mult numeric;
  v_crit_chance numeric;
  v_is_crit boolean;
  v_crit_mult numeric;
  v_gold_crit_mult numeric;
  v_boss_crit_mult numeric;
  v_crit_overcap numeric;
  v_xp_gain integer;
  v_gold_gain integer;
  v_boss_dmg integer;
  v_raw_mp numeric;
  v_mp_rem numeric;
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
  v_uni_accel numeric := 1.0;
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
  v_status_effects jsonb := '[]'::jsonb;
  v_extra_dmg_mult numeric := 1.0;
  v_extra_gold_mult numeric := 1.0;
  v_extra_crit numeric := 0;
  v_extra_sta_mult numeric := 1.0;
  v_dodge_chance numeric := 0;
  v_dodged boolean := false;
  v_paralyzed_before boolean := false;
  v_bond_raw integer := 0;
  v_bond_res jsonb;
  v_passive_label text := null;
  v_rec jsonb;
  v_vet_stacks integer := 0;
  v_extra_frags integer := 0;
  v_extra_sta integer := 0;
  v_thorns_dmg integer := 0;
  v_absorb integer := 0;
  v_other_attacked boolean := false;
begin
  if v_uid is null then raise exception 'UNAUTHENTICATED'; end if;
  perform set_config('habitquest.trusted_rpc', 'on', true);

  if not v_cardio and not v_musc then
    raise exception 'INVALID_WORKOUT: Selecione musculação ou cárdio.';
  end if;
  if v_cardio and v_musc then
    raise exception 'INVALID_WORKOUT_COMBO: Registre musculação e cárdio separadamente.';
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
      if v_km < 0.5 or v_km > 15 or v_dur < 2 or v_dur > 300 then
        raise exception 'CARDIO_TOO_SHORT: Corrida/caminhada requer entre 0.5 e 15km e 2-300min.';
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
  v_stable := coalesce(v_profile.stable, '{"eggs":0,"potions":0,"pets":{}}'::jsonb);
  v_attrs := public.internal_total_attributes(v_profile.hero_class, v_profile.equipped, v_profile.allocated_stats, v_profile.buffs, v_metrics, v_stable);
  v_deck := v_attrs->'deck';
  v_pet := v_attrs->'pet';
  v_pet_lv := coalesce((v_pet->>'petLevel')::integer, 1);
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
      select exists(select 1 from jsonb_array_elements(v_party_effects) e where e->>'id' = 'boss_paralyzed' and coalesce((e->>'stacks')::integer, 0) > 0) into v_paralyzed_before;
    end if;
  end if;

  v_eff_km := case when v_cardio then public.internal_effective_cardio_km(v_km_eq, v_today_km_eq) else 0::numeric end;
  v_base_xp := (case when v_musc then 92 else 0 end) + (case when v_cardio then 21 * v_eff_km else 0 end);
  v_base_gold := (case when v_musc then 14 else 0 end) + (case when v_cardio then 4 * v_eff_km else 0 end);
  v_base_dmg := (case when v_musc then 22 else 0 end) + (case when v_cardio then 8 * v_eff_km else 0 end);

  -- C4: MP fracionário sem piso artificial de 1 MP
  v_raw_mp := (case when v_musc then 5.0 else 0.0 end) + (case when v_cardio then v_km_eq * 1.4 else 0.0 end);
  v_mp_rem := coalesce((v_metrics->>'mpRemainder')::numeric, 0.0) + v_raw_mp;
  v_mp_gain := floor(v_mp_rem)::integer;
  v_metrics := jsonb_set(v_metrics, '{mpRemainder}', to_jsonb(round((v_mp_rem - v_mp_gain)::numeric, 3)), true);

  v_effort_scale := least(1.5::numeric, greatest(0.2::numeric, (case when v_musc then 1.0 else 0.0 end) + v_km_eq / 3.0));
  v_drop_effort := (case when v_musc then 1.5 else 0.0 end) + (v_km_eq * 0.35);

  v_posture := coalesce(v_metrics->'postureState', '{"guardCharges":0,"critGuarantee":false,"shadowCharges":0}'::jsonb);
  v_guard := greatest(0, coalesce((v_posture->>'guardCharges')::integer, 0));
  v_had_guard := v_guard > 0;
  v_crit_guar := coalesce((v_posture->>'critGuarantee')::boolean, false);
  v_shadow := greatest(0, coalesce((v_posture->>'shadowCharges')::integer, 0));
  v_had_shadow := v_shadow > 0;

  -- C7: Ler statusEffects pessoais (battle_enchantment, post_dodge_bonus, etc.)
  v_status_effects := case when jsonb_typeof(v_metrics->'statusEffects') = 'array' then v_metrics->'statusEffects' else '[]'::jsonb end;
  if exists(select 1 from jsonb_array_elements(v_status_effects) e where e->>'id' = 'battle_enchantment') then
    v_extra_dmg_mult := v_extra_dmg_mult + 0.25;
  end if;
  if exists(select 1 from jsonb_array_elements(v_status_effects) e where e->>'id' = 'post_dodge_bonus') then
    v_extra_dmg_mult := v_extra_dmg_mult + 0.15;
  end if;
  if exists(select 1 from jsonb_array_elements(v_status_effects) e where e->>'id' = 'personal_boss_vuln') then
    v_extra_dmg_mult := v_extra_dmg_mult + (select coalesce(max((e->>'value')::numeric), 0.12) from jsonb_array_elements(v_status_effects) e where e->>'id' = 'personal_boss_vuln');
  end if;
  if exists(select 1 from jsonb_array_elements(v_status_effects) e where e->>'id' = 'pet_next_sta_half') then
    v_extra_sta_mult := v_extra_sta_mult * 0.5;
  end if;

  -- C7: Ressonância Rúnica (arcane_blade: +12% alternando Estudo -> Treino)
  if v_profile.hero_class = 'arcane_blade' and coalesce(v_metrics->>'lastActionKind', '') = 'study' then
    v_extra_dmg_mult := v_extra_dmg_mult + 0.12;
  end if;

  -- Passivas de Pet Lendário em Treino
  if public.internal_can_trigger_pet_passive(v_metrics, v_stable, 'Tiger-Veteran', 2, v_today_key) then
    v_extra_crit := v_extra_crit + (0.125 + v_pet_lv * 0.025);
    v_rec := public.internal_record_pet_passive_use(v_metrics, v_stable, 'Tiger-Veteran', v_today_key);
    v_metrics := v_rec->'metrics'; v_stable := v_rec->'stable';
    v_passive_label := 'Bote Predatório';
  end if;
  if v_party.id is not null and public.internal_can_trigger_pet_passive(v_metrics, v_stable, 'Wolf-Veteran', 2, v_today_key) then
    select exists(select 1 from public.boss_contributions where boss_instance_id = v_party.boss_instance_id and user_id <> v_uid and updated_at >= date_trunc('day', v_now at time zone 'America/Sao_Paulo')) into v_other_attacked;
    if v_other_attacked then
      v_extra_dmg_mult := v_extra_dmg_mult + (0.10 + v_pet_lv * 0.02);
      v_rec := public.internal_record_pet_passive_use(v_metrics, v_stable, 'Wolf-Veteran', v_today_key);
      v_metrics := v_rec->'metrics'; v_stable := v_rec->'stable';
      v_passive_label := coalesce(v_passive_label, 'Alcateia da KTZ');
    end if;
  end if;
  if coalesce(v_metrics->>'petVetDay', '') = v_today_key then
    v_vet_stacks := least(3, greatest(0, coalesce((v_metrics->>'petVetStacks')::integer, 0)));
  end if;
  if v_vet_stacks > 0 and coalesce(v_stable->>'equippedPet', '') = 'Dragon-Veteran' then
    v_extra_dmg_mult := v_extra_dmg_mult + v_vet_stacks * (0.03 + v_pet_lv * 0.004);
  end if;

  v_level_scale := public.internal_level_scale(v_profile.level);
  v_exhaust_mult := case when v_profile.hp <= 0 and not v_crit_guar then 0.7 else 1.0 end;
  if v_exhaust_mult < 1.0 and coalesce(v_metrics->>'petPolarExhaustDay', '') = v_today_key then
    v_exhaust_mult := 0.85;
  end if;
  v_vuln_mult := case when v_boss_vuln then 1.2 else 1.0 end;

  v_crit_chance := public.internal_crit_chance(v_profile.hero_class, (v_attrs->>'str')::integer, (v_attrs->>'per')::integer, v_shadow, (v_deck->>'critChancePct')::numeric)
                   + v_extra_crit
                   + (case when coalesce((v_metrics->'partyBuffExtras'->>'carnageCrit')::numeric, 0) > 0 then 0.05 else 0 end);
  v_crit_overcap := coalesce(public.internal_crit_overcap_bonus(v_profile.hero_class, (v_attrs->>'str')::integer, (v_attrs->>'per')::integer, v_shadow, (v_deck->>'critChancePct')::numeric), 0);
  v_is_crit := v_crit_guar or (random()::numeric < v_crit_chance);
  v_crit_mult := case
    when v_crit_guar then (case when v_family = 'warrior' then 1.9 else 1.75 end)
    when v_is_crit then (case when v_family = 'warrior' then 1.65 else 1.5 end)
    else 1.0
  end;
  if v_is_crit and public.internal_can_trigger_pet_passive(v_metrics, v_stable, 'MantisShrimp-Base', 2, v_today_key) then
    v_crit_mult := v_crit_mult + (0.175 + v_pet_lv * 0.025);
    v_rec := public.internal_record_pet_passive_use(v_metrics, v_stable, 'MantisShrimp-Base', v_today_key);
    v_metrics := v_rec->'metrics'; v_stable := v_rec->'stable';
    v_passive_label := coalesce(v_passive_label, 'Golpe Relâmpago');
  end if;

  v_workout_fury_mult := case
    when v_crit_guar and v_profile.hero_class = 'berserker' then 1.35
    when v_crit_guar and v_family = 'warrior' then 1.25
    else 1.0
  end;

  v_fury_stacks := least(3, greatest(0, coalesce((v_metrics->>'furyStacks')::integer, 0)));
  if v_profile.hero_class = 'berserker' and v_fury_stacks > 0 then
    v_fury_mult := 1.0 + v_fury_stacks * 0.05;
  end if;

  if public.internal_can_trigger_pet_passive(v_metrics, v_stable, 'Dragon-Hydra', 2, v_today_key) then
    v_extra_dmg_mult := v_extra_dmg_mult + (0.0875 + v_pet_lv * 0.0125);
    v_rec := public.internal_record_pet_passive_use(v_metrics, v_stable, 'Dragon-Hydra', v_today_key);
    v_metrics := v_rec->'metrics'; v_stable := v_rec->'stable';
    v_passive_label := coalesce(v_passive_label, 'Fúria da Hidra');
  end if;

  if public.internal_can_trigger_pet_passive(v_metrics, v_stable, 'Turkey-Gilded', 1, v_today_key) then
    v_extra_gold_mult := v_extra_gold_mult + (0.875 + v_pet_lv * 0.125);
    v_rec := public.internal_record_pet_passive_use(v_metrics, v_stable, 'Turkey-Gilded', v_today_key);
    v_metrics := v_rec->'metrics'; v_stable := v_rec->'stable';
    v_passive_label := coalesce(v_passive_label, 'Plumagem Real');
  end if;

  v_xp_gain := greatest(1, round((v_base_xp * v_level_scale * greatest(1.0, v_catchup))::numeric)::integer);
  v_gold_crit_mult := case when v_crit_guar then 1.75 when v_is_crit then 1.5 else 1.0 end;
  v_boss_crit_mult := case when v_is_crit then v_crit_mult + v_crit_overcap else 1.0 end;
  v_gold_gain := greatest(1, round((v_base_gold * (1.0 + (v_attrs->>'per')::numeric * 0.02) * (case when v_profile.hero_class = 'treasure_hunter' then 1.2 when v_family = 'rogue' or v_profile.hero_class = 'herald' then 1.1 else 1.0 end) * (case when v_shadow > 0 then (case when v_profile.hero_class = 'treasure_hunter' then 1.3 else 1.15 end) else 1.0 end) * v_gold_crit_mult * v_exhaust_mult * v_extra_gold_mult * (1.0 + (v_deck->>'goldPct')::numeric / 100.0) * (1.0 + coalesce((v_metrics->'partyBuffExtras'->>'sharedTreasureGold')::numeric, 0))) ::numeric)::integer);
  v_boss_dmg := greatest(1, round((v_base_dmg * (1.0 + (v_attrs->>'str')::numeric * 0.02 + (v_attrs->>'int')::numeric * 0.014 + (v_attrs->>'con')::numeric * 0.012 + (v_attrs->>'per')::numeric * 0.01) * (case when v_family = 'warrior' then 1.05 else 1.0 end) * v_workout_fury_mult * v_fury_mult * v_extra_dmg_mult * v_level_scale * v_boss_crit_mult * v_exhaust_mult * v_vuln_mult * (1.0 + (v_deck->>'bossDamagePct')::numeric / 100.0))::numeric)::integer);

  -- Esquiva natural (Assassino +15% + Sombra +10%)
  v_dodge_chance := (case when v_profile.hero_class = 'assassin' then 0.15 else 0.0 end)
                  + (case when coalesce((v_metrics->'partyBuffExtras'->>'shadowDodge')::numeric, 0) > 0 then 0.10 else 0.0 end);
  if v_dodge_chance > 0 and random()::numeric < v_dodge_chance then
    v_dodged := true;
    v_stam_loss := 0;
    if v_profile.hero_class = 'assassin' then
      v_status_effects := v_status_effects || jsonb_build_array(jsonb_build_object('id', 'post_dodge_bonus', 'stacks', 1, 'expiresOn', 'consumed'));
    end if;
  else
    v_stam_loss := public.internal_compute_stamina_loss(
      v_boss_attack, v_boss_stage, (v_attrs->>'con')::integer, v_profile.hero_class,
      v_boss_weak, v_guard, v_shadow, v_effort_scale * v_extra_sta_mult,
      greatest(0.7::numeric, 1.0 - (v_deck->>'staminaMitigationPct')::numeric / 100.0),
      v_party_effects
    );
    if v_paralyzed_before and v_party.id is not null then
      perform public.internal_consume_boss_paralyze(v_party.id);
    end if;
  end if;

  if v_stam_loss > 0 and public.internal_can_trigger_pet_passive(v_metrics, v_stable, 'Bear-Veteran', 2, v_today_key) then
    v_absorb := 8 + v_pet_lv * 2;
    v_stam_loss := greatest(0, v_stam_loss - v_absorb);
    v_rec := public.internal_record_pet_passive_use(v_metrics, v_stable, 'Bear-Veteran', v_today_key);
    v_metrics := v_rec->'metrics'; v_stable := v_rec->'stable';
    v_passive_label := coalesce(v_passive_label, 'Pele de Ferro');
  end if;

  if v_stam_loss > 0 and public.internal_can_trigger_pet_passive(v_metrics, v_stable, 'Cactus-Veteran', 2, v_today_key) then
    v_thorns_dmg := round((v_stam_loss * (1.25 + v_pet_lv * 0.25))::numeric)::integer;
    v_boss_dmg := v_boss_dmg + v_thorns_dmg;
    v_rec := public.internal_record_pet_passive_use(v_metrics, v_stable, 'Cactus-Veteran', v_today_key);
    v_metrics := v_rec->'metrics'; v_stable := v_rec->'stable';
    v_passive_label := coalesce(v_passive_label, 'Espinhos de Contra-Ataque');
  end if;

  -- Pet Passivas de GP / Frags / STA
  if v_profile.hp < (v_profile.max_hp * 0.5) and public.internal_can_trigger_pet_passive(v_metrics, v_stable, 'JackOLantern-Base', 1, v_today_key) then
    v_gold_gain := v_gold_gain + (16 + v_pet_lv * 4);
    v_extra_sta := v_extra_sta + (8 + v_pet_lv * 2);
    v_rec := public.internal_record_pet_passive_use(v_metrics, v_stable, 'JackOLantern-Base', v_today_key);
    v_metrics := v_rec->'metrics'; v_stable := v_rec->'stable';
    v_passive_label := coalesce(v_passive_label, 'Colheita Sombria');
  end if;
  if public.internal_can_trigger_pet_passive(v_metrics, v_stable, 'Gryphatrice-Jubilant', 2, v_today_key) then
    v_gold_gain := v_gold_gain + (12 + v_pet_lv * 3);
    v_extra_frags := v_extra_frags + (1 + floor((v_pet_lv + 1) / 2.0)::integer);
    v_rec := public.internal_record_pet_passive_use(v_metrics, v_stable, 'Gryphatrice-Jubilant', v_today_key);
    v_metrics := v_rec->'metrics'; v_stable := v_rec->'stable';
    v_passive_label := coalesce(v_passive_label, 'Colheita Dourada');
  end if;
  if public.internal_can_trigger_pet_passive(v_metrics, v_stable, 'Turkey-Base', 2, v_today_key) then
    v_gold_gain := v_gold_gain + (10 + v_pet_lv * 2);
    v_uni_accel := 1.125 + v_pet_lv * 0.025;
    v_rec := public.internal_record_pet_passive_use(v_metrics, v_stable, 'Turkey-Base', v_today_key);
    v_metrics := v_rec->'metrics'; v_stable := v_rec->'stable';
    v_passive_label := coalesce(v_passive_label, 'Banquete da Guilda');
  end if;
  if (v_musc or v_km_eq >= 2.0) and public.internal_can_trigger_pet_passive(v_metrics, v_stable, 'Jackalope-RoyalPurple', 1, v_today_key) then
    v_gold_gain := v_gold_gain + (16 + v_pet_lv * 4);
    v_extra_frags := v_extra_frags + (1 + floor((v_pet_lv + 1) / 2.0)::integer);
    v_rec := public.internal_record_pet_passive_use(v_metrics, v_stable, 'Jackalope-RoyalPurple', v_today_key);
    v_metrics := v_rec->'metrics'; v_stable := v_rec->'stable';
    v_passive_label := coalesce(v_passive_label, 'Salto da Fortuna');
  end if;
  if v_cardio and v_km_eq >= 3.0 and public.internal_can_trigger_pet_passive(v_metrics, v_stable, 'BearCub-Polar', 1, v_today_key) then
    v_extra_sta := v_extra_sta + (12 + v_pet_lv * 3);
    v_metrics := jsonb_set(v_metrics, '{petPolarExhaustDay}', to_jsonb(v_today_key), true);
    v_rec := public.internal_record_pet_passive_use(v_metrics, v_stable, 'BearCub-Polar', v_today_key);
    v_metrics := v_rec->'metrics'; v_stable := v_rec->'stable';
    v_passive_label := coalesce(v_passive_label, 'Fôlego Ártico');
  end if;
  if v_musc and public.internal_can_trigger_pet_passive(v_metrics, v_stable, 'Lion-Veteran', 1, v_today_key) then
    v_status_effects := v_status_effects || jsonb_build_array(jsonb_build_object('id', 'pet_next_sta_half', 'stacks', 1, 'expiresOn', 'consumed'));
    v_rec := public.internal_record_pet_passive_use(v_metrics, v_stable, 'Lion-Veteran', v_today_key);
    v_metrics := v_rec->'metrics'; v_stable := v_rec->'stable';
    v_passive_label := coalesce(v_passive_label, 'Rugido do Líder');
  end if;
  if v_musc and public.internal_can_trigger_pet_passive(v_metrics, v_stable, 'Mammoth-Base', 1, v_today_key) then
    v_rec := public.internal_record_pet_passive_use(v_metrics, v_stable, 'Mammoth-Base', v_today_key);
    v_metrics := v_rec->'metrics'; v_stable := v_rec->'stable';
    v_passive_label := coalesce(v_passive_label, 'Fortitude Ancestral');
  end if;

  if v_guard > 0 and v_stam_loss > 0 then
    v_guard_assist := round(((case when v_profile.hero_class = 'guardian' then 24.0 else 18.0 end + (v_attrs->>'con')::numeric * 0.35) * public.internal_skill_level_scale(v_profile.level))::numeric)::integer;
  end if;

  v_old_hp := v_profile.hp;
  v_prog := public.internal_grant_xp_and_resources(
    v_profile.level,
    v_profile.xp,
    least(public.internal_expected_max_hp(v_profile.level, (v_attrs->>'con')::integer), greatest(0, v_profile.hp - v_stam_loss) + v_extra_sta),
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

  -- Phoenix-Base (evita Exaustão se STA cair abaixo de 30% ou a 0)
  if v_stam_loss > 0 and (v_prog->>'hp')::integer < ((v_prog->>'max_hp')::integer * 0.30) and public.internal_can_trigger_pet_passive(v_metrics, v_stable, 'Phoenix-Base', 1, v_today_key) then
    v_prog := jsonb_set(v_prog, '{hp}', to_jsonb(least((v_prog->>'max_hp')::integer, (v_prog->>'hp')::integer + greatest(15, round(((v_prog->>'max_hp')::integer * (0.2125 + v_pet_lv * 0.0375))::numeric)::integer))), true);
    v_rec := public.internal_record_pet_passive_use(v_metrics, v_stable, 'Phoenix-Base', v_today_key);
    v_metrics := v_rec->'metrics'; v_stable := v_rec->'stable';
    v_passive_label := coalesce(v_passive_label, 'Renascimento');
  end if;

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

  -- Orca-Base (rolagem bônus independente)
  if public.internal_can_trigger_pet_passive(v_metrics, v_stable, 'Orca-Base', 1, v_today_key) then
    if v_pet_lv >= 5 or random()::numeric <= v_drop_roll then
      if random() < 0.5 then
        v_stable := jsonb_set(v_stable, '{eggs}', to_jsonb(coalesce((v_stable->>'eggs')::integer, 0) + 1), true);
        v_drop_label := coalesce(v_drop_label || ' + Ovo', 'Ovo');
      else
        v_stable := jsonb_set(v_stable, '{potions}', to_jsonb(coalesce((v_stable->>'potions')::integer, 0) + 1), true);
        v_drop_label := coalesce(v_drop_label || ' + Poção de Chocar', 'Poção de Chocar');
      end if;
    end if;
    v_rec := public.internal_record_pet_passive_use(v_metrics, v_stable, 'Orca-Base', v_today_key);
    v_metrics := v_rec->'metrics'; v_stable := v_rec->'stable';
    v_passive_label := coalesce(v_passive_label, 'Caça Abissal');
  end if;

  -- Bond XP em Treino
  v_bond_raw := (case when v_musc then 40 else 0 end) + (case when v_cardio then greatest(5, round((v_km_eq * 15.0)::numeric)::integer) else 0 end);
  v_bond_res := public.internal_grant_pet_bond_xp(v_stable, v_bond_raw, v_today_key, true);
  v_stable := v_bond_res->'stable';

  -- Roleta
  v_roulette := coalesce(v_metrics->'roulette', '{"energy":0,"tokens":0,"pityCounter":0,"totalSpins":0}'::jsonb) - 'energyDayKey';
  v_energy := round(((case when v_musc then 35.0 else 0.0 end) + (case when v_cardio then v_km_eq * 15.0 else 0.0 end))::numeric, 1);
  if public.internal_can_trigger_pet_passive(v_metrics, v_stable, 'Fox-Veteran', 1, v_today_key) then
    v_energy := v_energy + (8 + v_pet_lv * 2);
    v_rec := public.internal_record_pet_passive_use(v_metrics, v_stable, 'Fox-Veteran', v_today_key);
    v_metrics := v_rec->'metrics'; v_stable := v_rec->'stable';
    v_passive_label := coalesce(v_passive_label, 'Astúcia da Roleta');
  end if;
  v_total_energy := coalesce((v_roulette->>'energy')::numeric, 0) + v_energy;
  if v_total_energy >= 100.0 then
    v_tokens_earned := floor(v_total_energy / 100.0)::integer;
    v_total_energy := round((v_total_energy - (v_tokens_earned * 100.0))::numeric, 1);
  else
    v_total_energy := round(v_total_energy::numeric, 1);
  end if;
  v_roulette := jsonb_set(v_roulette, '{tokens}', to_jsonb(coalesce((v_roulette->>'tokens')::integer, 0) + v_tokens_earned), true);
  v_roulette := jsonb_set(v_roulette, '{energy}', to_jsonb(v_total_energy), true);

  -- Universos
  v_uni := public.internal_sync_universe_progress(v_metrics->'universes', v_now_ms);
  v_active_uni := nullif(v_uni->>'activeUniverseId', '');
  if v_active_uni is not null then
    v_boost_ms := round((((case when v_musc then 60.0 else 0.0 end) + (case when v_cardio then v_km_eq * 25.0 else 0.0 end)) * 60000.0 * v_uni_accel)::numeric)::bigint;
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

  select coalesce(jsonb_agg(e), '[]'::jsonb) into v_status_effects
  from jsonb_array_elements(v_status_effects) e
  where e->>'id' not in ('battle_enchantment', 'post_dodge_bonus', 'personal_boss_vuln', 'pet_next_sta_half');
  v_metrics := jsonb_set(v_metrics, '{statusEffects}', v_status_effects, true);

  v_is_valid_physical := v_musc or v_km_eq >= 2.0 or (v_ctype = 'hiit' and v_dur >= 20);
  if coalesce(v_metrics->>'effortChargesDayKey', '') = v_today_key then
    v_effort_charges := coalesce((v_metrics->>'effortCharges')::integer, 0);
  else
    v_effort_charges := 0;
  end if;
  if v_is_valid_physical then
    v_effort_charges := least(2, v_effort_charges + 1);
    v_metrics := public.internal_advance_class_trial(v_metrics, 'workouts', 1);
    if v_profile.hero_class = 'berserker' and v_stam_loss > 0 then
      v_fury_stacks := least(3, v_fury_stacks + 1);
      v_metrics := jsonb_set(v_metrics, '{furyStacks}', to_jsonb(v_fury_stacks), true);
    elsif v_profile.hero_class = 'berserker' then
      v_fury_stacks := least(3, v_fury_stacks + 1);
      v_metrics := jsonb_set(v_metrics, '{furyStacks}', to_jsonb(v_fury_stacks), true);
    end if;
    v_passive_day := coalesce(v_metrics->'dailyPassiveTriggers'->>'dayKey', '');
    v_passive_counts := case when v_passive_day = v_today_key then coalesce(v_metrics->'dailyPassiveTriggers'->'counts', '{}'::jsonb) else '{}'::jsonb end;
    if v_profile.hero_class in ('arcane_blade', 'templar', 'war_mage') and coalesce((v_passive_counts->>v_profile.hero_class)::integer, 0) < 2 then
      v_passive_counts := jsonb_set(v_passive_counts, array[v_profile.hero_class], to_jsonb(coalesce((v_passive_counts->>v_profile.hero_class)::integer, 0) + 1), true);
      v_metrics := jsonb_set(v_metrics, '{dailyPassiveTriggers}', jsonb_build_object('dayKey', v_today_key, 'counts', v_passive_counts), true);
      v_metrics := jsonb_set(v_metrics, '{pendingSkillBuff}', to_jsonb(v_profile.hero_class), true);
    end if;
  end if;

  if coalesce(v_stable->>'equippedPet', '') = 'Dragon-Veteran' and public.internal_can_trigger_pet_passive(v_metrics, v_stable, 'Dragon-Veteran', 3, v_today_key) then
    v_metrics := jsonb_set(v_metrics, '{petVetDay}', to_jsonb(v_today_key), true);
    v_metrics := jsonb_set(v_metrics, '{petVetStacks}', to_jsonb(least(3, v_vet_stacks + 1)), true);
    v_rec := public.internal_record_pet_passive_use(v_metrics, v_stable, 'Dragon-Veteran', v_today_key);
    v_metrics := v_rec->'metrics'; v_stable := v_rec->'stable';
  end if;

  if v_extra_frags > 0 then
    v_metrics := jsonb_set(v_metrics, '{fragments}', to_jsonb(coalesce((v_metrics->>'fragments')::integer, 0) + v_extra_frags), true);
  end if;
  v_metrics := jsonb_set(v_metrics, '{lastActionKind}', '"workout"'::jsonb, true);
  v_metrics := jsonb_set(v_metrics, '{effortCharges}', to_jsonb(v_effort_charges), true);
  v_metrics := jsonb_set(v_metrics, '{effortChargesDayKey}', to_jsonb(v_today_key), true);

  -- M1: usa v_had_guard e v_had_shadow salvos ANTES do decremento
  if v_had_guard then v_metrics := public.internal_advance_class_trial(v_metrics, 'guarded_actions', 1); end if;
  if v_had_shadow then v_metrics := public.internal_advance_class_trial(v_metrics, 'shadow_actions', 1); end if;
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

  v_label := case when v_cardio then 'Cárdio ' || v_km_eq || ' km eq.' else 'Musculação' end;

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
      select * into v_profile from public.profiles where id = v_uid;
      select * into v_party from public.parties where id = v_profile.party_id;
    end if;
  end if;

  return jsonb_build_object(
    'profile', to_jsonb(v_profile),
    'party', to_jsonb(v_party),
    'result', jsonb_build_object(
      'deltaXp', v_xp_gain,
      'deltaGold', v_gold_gain,
      'mpGained', v_mp_gain,
      'staminaLost', v_stam_loss,
      'dodged', v_dodged,
      'bossDamage', v_boss_dmg,
      'isCritical', v_is_crit,
      'leveledUp', coalesce((v_prog->>'leveledUp')::boolean, false) or coalesce((v_claim_res->>'leveledUp')::boolean, false),
      'nextLevel', v_profile.level,
      'becameExhausted', (v_old_hp > 0 and v_profile.hp = 0),
      'dropLabel', v_drop_label,
      'bondXpGained', coalesce((v_bond_res->>'gained')::integer, 0),
      'petLeveledUp', coalesce((v_bond_res->>'leveledUp')::boolean, false),
      'petNewLevel', coalesce((v_bond_res->>'newLevel')::integer, 1),
      'petPassiveLabel', v_passive_label,
      'bossDefeated', coalesce((v_boss_res->>'defeated')::boolean, false),
      'bossName', coalesce(v_boss_res->>'defeatedBossName', v_party.boss_name, ''),
      'nextBossName', v_party.boss_name
    )
  );
end;
$$;

revoke all on function public.log_workout_entry(boolean, boolean, text, numeric, integer, text, text) from public;
grant execute on function public.log_workout_entry(boolean, boolean, text, numeric, integer, text, text) to authenticated;

-- 3. log_study_entry (C1 + C4 + C6 + C7 + A4 + M1 + M2)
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
  v_pet jsonb;
  v_pet_lv integer := 1;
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
  v_had_guard boolean := false;
  v_crit_guar boolean;
  v_shadow integer;
  v_had_shadow boolean := false;
  v_exhaust_mult numeric;
  v_vuln_mult numeric;
  v_level_scale numeric;
  v_crit_chance numeric;
  v_is_crit boolean;
  v_crit_mult numeric;
  v_gold_crit_mult numeric;
  v_boss_crit_mult numeric;
  v_crit_overcap numeric;
  v_xp_gain integer;
  v_gold_gain integer;
  v_boss_dmg integer;
  v_raw_mp numeric;
  v_mp_rem numeric;
  v_mp_gain integer;
  v_stam_loss integer;
  v_prog jsonb;
  v_old_hp integer;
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
  v_uni_accel numeric := 1.0;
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
  v_overcharge_val numeric := 0;
  v_overcharge_blind integer := 0;
  v_overcharge_mult numeric := 1.0;
  v_guard_assist integer := 0;
  v_family text;
  v_study_eq_mins integer := 0;
  v_effort_charges integer := 0;
  v_effort_gain integer := 0;
  v_passive_day text;
  v_passive_counts jsonb;
  v_oracle_heal integer := 0;
  v_extra_dmg_mult numeric := 1.0;
  v_extra_gold_mult numeric := 1.0;
  v_extra_crit numeric := 0;
  v_extra_sta_mult numeric := 1.0;
  v_dodge_chance numeric := 0;
  v_dodged boolean := false;
  v_paralyzed_before boolean := false;
  v_bond_raw integer := 0;
  v_bond_res jsonb;
  v_passive_label text := null;
  v_rec jsonb;
  v_vet_stacks integer := 0;
  v_extra_frags integer := 0;
  v_extra_sta integer := 0;
  v_thorns_dmg integer := 0;
  v_absorb integer := 0;
  v_fury_stacks integer := 0;
  v_other_attacked boolean := false;
begin
  if v_uid is null then raise exception 'UNAUTHENTICATED'; end if;
  perform set_config('habitquest.trusted_rpc', 'on', true);

  if v_mins <= 0 and not v_did_q then
    raise exception 'INVALID_STUDY_INPUT: Informe tempo de teoria ou questões.';
  end if;
  if v_mins > 0 and v_did_q then
    raise exception 'INVALID_STUDY_COMBO: Registre teoria e questões separadamente.';
  end if;
  if v_mins > 0 and v_mins < 5 then
    raise exception 'STUDY_TOO_SHORT: Mínimo de 5 minutos por lançamento de teoria.';
  end if;
  if v_did_q and v_qs < 5 then
    raise exception 'STUDY_TOO_SHORT: Mínimo de 5 questões por lançamento.';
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
  v_stable := coalesce(v_profile.stable, '{"eggs":0,"potions":0,"pets":{}}'::jsonb);
  v_family := public.internal_class_family(v_profile.hero_class);

  if v_profile.party_id is not null then
    select * into v_party from public.parties where id = v_profile.party_id;
    if found then
      v_boss_attack := v_party.boss_attack;
      v_boss_stage := coalesce(v_party.boss_stage, 1);
      v_boss_vuln := v_party.boss_vulnerable;
      v_boss_weak := v_party.boss_weakened;
      v_party_effects := case when jsonb_typeof(v_party.status_effects) = 'array' then v_party.status_effects else '[]'::jsonb end;
      select exists(select 1 from jsonb_array_elements(v_party_effects) e where e->>'id' = 'boss_paralyzed' and coalesce((e->>'stacks')::integer, 0) > 0) into v_paralyzed_before;
    end if;
  end if;

  v_posture := coalesce(v_metrics->'postureState', '{"guardCharges":0,"critGuarantee":false,"shadowCharges":0}'::jsonb);
  v_guard := greatest(0, coalesce((v_posture->>'guardCharges')::integer, 0));
  v_had_guard := v_guard > 0;
  v_crit_guar := coalesce((v_posture->>'critGuarantee')::boolean, false);
  v_shadow := greatest(0, coalesce((v_posture->>'shadowCharges')::integer, 0));
  v_had_shadow := v_shadow > 0;

  v_attrs := public.internal_total_attributes(v_profile.hero_class, v_profile.equipped, v_profile.allocated_stats, v_profile.buffs, v_metrics, v_stable);
  v_deck := v_attrs->'deck';
  v_pet := v_attrs->'pet';
  v_pet_lv := coalesce((v_pet->>'petLevel')::integer, 1);
  v_catchup := public.internal_catch_up_mult(v_profile.party_id, v_profile.level, coalesce((v_metrics->>'peakLevel')::integer, v_profile.level));

  v_total_factor := least(20.0::numeric, (v_mins::numeric / 30.0) + (v_qs::numeric * 0.06));
  v_effort_scale := least(1.5::numeric, greatest(0.15::numeric, v_total_factor / 2.0));

  v_status_effects := case when jsonb_typeof(v_metrics->'statusEffects') = 'array' then v_metrics->'statusEffects' else '[]'::jsonb end;
  select
    exists(select 1 from jsonb_array_elements(v_status_effects) elem where elem->>'id' = 'arcane_overcharge'),
    coalesce((select max((elem->>'value')::numeric) from jsonb_array_elements(v_status_effects) elem where elem->>'id' = 'arcane_overcharge'), 0),
    coalesce((select max((elem->>'blind')::integer) from jsonb_array_elements(v_status_effects) elem where elem->>'id' = 'arcane_overcharge'), 0)
  into v_has_overcharge, v_overcharge_val, v_overcharge_blind;

  if v_has_overcharge then
    if v_overcharge_val > 0 then
      v_overcharge_mult := 1.0 + (v_overcharge_val / 100.0);
    else
      v_overcharge_mult := 1.0 + (public.internal_arcane_overcharge_pct((v_attrs->>'int')::integer)::numeric / 100.0);
    end if;
  end if;

  if exists(select 1 from jsonb_array_elements(v_status_effects) e where e->>'id' = 'blade_of_discipline') then
    v_extra_dmg_mult := v_extra_dmg_mult + 0.30;
  end if;
  if exists(select 1 from jsonb_array_elements(v_status_effects) e where e->>'id' = 'light_meditation') then
    v_extra_dmg_mult := v_extra_dmg_mult + 0.20;
  end if;
  if exists(select 1 from jsonb_array_elements(v_status_effects) e where e->>'id' = 'battle_enchantment') then
    v_extra_dmg_mult := v_extra_dmg_mult + 0.25;
  end if;
  if exists(select 1 from jsonb_array_elements(v_status_effects) e where e->>'id' = 'power_trance') then
    v_extra_dmg_mult := v_extra_dmg_mult + 0.15;
    v_extra_crit := v_extra_crit + 0.10;
  end if;
  if exists(select 1 from jsonb_array_elements(v_status_effects) e where e->>'id' = 'post_dodge_bonus') then
    v_extra_dmg_mult := v_extra_dmg_mult + 0.15;
  end if;
  if exists(select 1 from jsonb_array_elements(v_status_effects) e where e->>'id' = 'personal_boss_vuln') then
    v_extra_dmg_mult := v_extra_dmg_mult + (select coalesce(max((e->>'value')::numeric), 0.12) from jsonb_array_elements(v_status_effects) e where e->>'id' = 'personal_boss_vuln');
  end if;
  if exists(select 1 from jsonb_array_elements(v_status_effects) e where e->>'id' = 'pet_next_sta_half') then
    v_extra_sta_mult := v_extra_sta_mult * 0.5;
  end if;
  if v_profile.hero_class = 'arcane_blade' and coalesce(v_metrics->>'lastActionKind', '') = 'workout' then
    v_extra_dmg_mult := v_extra_dmg_mult + 0.12;
  end if;

  -- Passivas de Pet Lendário em Estudo
  if v_party.id is not null and public.internal_can_trigger_pet_passive(v_metrics, v_stable, 'Wolf-Veteran', 2, v_today_key) then
    select exists(select 1 from public.boss_contributions where boss_instance_id = v_party.boss_instance_id and user_id <> v_uid and updated_at >= date_trunc('day', v_now at time zone 'America/Sao_Paulo')) into v_other_attacked;
    if v_other_attacked then
      v_extra_dmg_mult := v_extra_dmg_mult + (0.10 + v_pet_lv * 0.02);
      v_rec := public.internal_record_pet_passive_use(v_metrics, v_stable, 'Wolf-Veteran', v_today_key);
      v_metrics := v_rec->'metrics'; v_stable := v_rec->'stable';
      v_passive_label := coalesce(v_passive_label, 'Alcateia da KTZ');
    end if;
  end if;
  if coalesce(v_metrics->>'petVetDay', '') = v_today_key then
    v_vet_stacks := least(3, greatest(0, coalesce((v_metrics->>'petVetStacks')::integer, 0)));
  end if;
  if v_vet_stacks > 0 and coalesce(v_stable->>'equippedPet', '') = 'Dragon-Veteran' then
    v_extra_dmg_mult := v_extra_dmg_mult + v_vet_stacks * (0.03 + v_pet_lv * 0.004);
  end if;
  if public.internal_can_trigger_pet_passive(v_metrics, v_stable, 'JackOLantern-Ghost', 2, v_today_key) then
    v_extra_sta_mult := v_extra_sta_mult * (1.0 - (0.30 + v_pet_lv * 0.05));
    v_rec := public.internal_record_pet_passive_use(v_metrics, v_stable, 'JackOLantern-Ghost', v_today_key);
    v_metrics := v_rec->'metrics'; v_stable := v_rec->'stable';
    v_passive_label := coalesce(v_passive_label, 'Forma Espectral');
  end if;

  v_exhaust_mult := case when v_profile.hp <= 0 and not v_crit_guar and not v_has_overcharge then 0.7 else 1.0 end;
  v_vuln_mult := case when v_boss_vuln then 1.2 else 1.0 end;
  v_level_scale := public.internal_level_scale(v_profile.level);
  v_crit_chance := public.internal_crit_chance(v_profile.hero_class, (v_attrs->>'str')::integer, (v_attrs->>'per')::integer, v_shadow, (v_deck->>'critChancePct')::numeric)
                   + v_extra_crit
                   + (case when coalesce((v_metrics->'partyBuffExtras'->>'carnageCrit')::numeric, 0) > 0 then 0.05 else 0 end);
  v_crit_overcap := coalesce(public.internal_crit_overcap_bonus(v_profile.hero_class, (v_attrs->>'str')::integer, (v_attrs->>'per')::integer, v_shadow, (v_deck->>'critChancePct')::numeric), 0);
  v_is_crit := v_crit_guar or (random()::numeric < v_crit_chance);
  v_crit_mult := case
    when v_crit_guar then (case when v_family = 'warrior' then 1.9 else 1.75 end)
    when v_is_crit then (case when v_family = 'warrior' then 1.65 else 1.5 end)
    else 1.0
  end;
  if v_is_crit and public.internal_can_trigger_pet_passive(v_metrics, v_stable, 'MantisShrimp-Base', 2, v_today_key) then
    v_crit_mult := v_crit_mult + (0.175 + v_pet_lv * 0.025);
    v_rec := public.internal_record_pet_passive_use(v_metrics, v_stable, 'MantisShrimp-Base', v_today_key);
    v_metrics := v_rec->'metrics'; v_stable := v_rec->'stable';
    v_passive_label := coalesce(v_passive_label, 'Golpe Relâmpago');
  end if;

  if public.internal_can_trigger_pet_passive(v_metrics, v_stable, 'Dragon-Hydra', 2, v_today_key) then
    v_extra_dmg_mult := v_extra_dmg_mult + (0.0875 + v_pet_lv * 0.0125);
    v_rec := public.internal_record_pet_passive_use(v_metrics, v_stable, 'Dragon-Hydra', v_today_key);
    v_metrics := v_rec->'metrics'; v_stable := v_rec->'stable';
    v_passive_label := coalesce(v_passive_label, 'Fúria da Hidra');
  end if;
  if public.internal_can_trigger_pet_passive(v_metrics, v_stable, 'Turkey-Gilded', 1, v_today_key) then
    v_extra_gold_mult := v_extra_gold_mult + (0.875 + v_pet_lv * 0.125);
    v_rec := public.internal_record_pet_passive_use(v_metrics, v_stable, 'Turkey-Gilded', v_today_key);
    v_metrics := v_rec->'metrics'; v_stable := v_rec->'stable';
    v_passive_label := coalesce(v_passive_label, 'Plumagem Real');
  end if;

  v_xp_gain := greatest(1, round(((34.0 * v_total_factor) * v_level_scale * greatest(1.0, v_catchup))::numeric)::integer);
  v_gold_crit_mult := case when v_crit_guar then 1.75 when v_is_crit then 1.5 else 1.0 end;
  v_boss_crit_mult := case when v_is_crit then v_crit_mult + v_crit_overcap else 1.0 end;
  v_gold_gain := greatest(1, round(((6.0 * v_total_factor) * (1.0 + (v_attrs->>'per')::numeric * 0.02) * (case when v_profile.hero_class = 'treasure_hunter' then 1.2 when v_family = 'rogue' or v_profile.hero_class = 'herald' then 1.1 else 1.0 end) * (case when v_shadow > 0 then (case when v_profile.hero_class = 'treasure_hunter' then 1.3 else 1.15 end) else 1.0 end) * v_gold_crit_mult * v_exhaust_mult * v_extra_gold_mult * (1.0 + (v_deck->>'goldPct')::numeric / 100.0) * (1.0 + coalesce((v_metrics->'partyBuffExtras'->>'sharedTreasureGold')::numeric, 0)))::numeric)::integer);
  v_boss_dmg := greatest(1, round(((11.0 * v_total_factor) * (1.0 + (v_attrs->>'str')::numeric * 0.02 + (v_attrs->>'int')::numeric * 0.014 + (v_attrs->>'con')::numeric * 0.012 + (v_attrs->>'per')::numeric * 0.01) * (case when v_family = 'warrior' then 1.05 else 1.0 end) * v_overcharge_mult * v_extra_dmg_mult * v_level_scale * v_boss_crit_mult * v_exhaust_mult * v_vuln_mult * (1.0 + (v_deck->>'bossDamagePct')::numeric / 100.0))::numeric)::integer);

  -- C4: MP fracionário sem piso artificial de 1 MP
  v_raw_mp := 2.2 * v_total_factor;
  v_mp_rem := coalesce((v_metrics->>'mpRemainder')::numeric, 0.0) + v_raw_mp;
  v_mp_gain := floor(v_mp_rem)::integer;
  v_metrics := jsonb_set(v_metrics, '{mpRemainder}', to_jsonb(round((v_mp_rem - v_mp_gain)::numeric, 3)), true);

  if public.internal_can_trigger_pet_passive(v_metrics, v_stable, 'MagicalBee-Base', 2, v_today_key) then
    v_mp_gain := v_mp_gain + (6 + floor(v_pet_lv * 1.5)::integer);
    v_rec := public.internal_record_pet_passive_use(v_metrics, v_stable, 'MagicalBee-Base', v_today_key);
    v_metrics := v_rec->'metrics'; v_stable := v_rec->'stable';
    v_passive_label := coalesce(v_passive_label, 'Néctar do Foco');
  end if;
  if v_did_q and v_qs >= 20 and public.internal_can_trigger_pet_passive(v_metrics, v_stable, 'JackOLantern-Glow', 2, v_today_key) then
    v_mp_gain := v_mp_gain + (8 + v_pet_lv * 2);
    v_rec := public.internal_record_pet_passive_use(v_metrics, v_stable, 'JackOLantern-Glow', v_today_key);
    v_metrics := v_rec->'metrics'; v_stable := v_rec->'stable';
    v_passive_label := coalesce(v_passive_label, 'Chama da Sabedoria');
  end if;

  -- Esquiva natural (Assassino +15% + Sombra +10%)
  v_dodge_chance := (case when v_profile.hero_class = 'assassin' then 0.15 else 0.0 end)
                  + (case when coalesce((v_metrics->'partyBuffExtras'->>'shadowDodge')::numeric, 0) > 0 then 0.10 else 0.0 end);
  if v_dodge_chance > 0 and random()::numeric < v_dodge_chance then
    v_dodged := true;
    v_stam_loss := 0;
    if v_profile.hero_class = 'assassin' then
      v_status_effects := v_status_effects || jsonb_build_array(jsonb_build_object('id', 'post_dodge_bonus', 'stacks', 1, 'expiresOn', 'consumed'));
    end if;
  else
    v_stam_loss := public.internal_compute_stamina_loss(
      v_boss_attack, v_boss_stage, (v_attrs->>'con')::integer, v_profile.hero_class,
      v_boss_weak, v_guard, v_shadow, v_effort_scale * v_extra_sta_mult,
      greatest(0.7::numeric, 1.0 - (v_deck->>'staminaMitigationPct')::numeric / 100.0),
      v_party_effects
    );
    if v_paralyzed_before and v_party.id is not null then
      perform public.internal_consume_boss_paralyze(v_party.id);
    end if;
  end if;

  if v_stam_loss > 0 and v_profile.hero_class = 'berserker' then
    v_fury_stacks := least(3, greatest(0, coalesce((v_metrics->>'furyStacks')::integer, 0)) + 1);
    v_metrics := jsonb_set(v_metrics, '{furyStacks}', to_jsonb(v_fury_stacks), true);
  end if;

  if v_stam_loss > 0 and public.internal_can_trigger_pet_passive(v_metrics, v_stable, 'Bear-Veteran', 2, v_today_key) then
    v_absorb := 8 + v_pet_lv * 2;
    v_stam_loss := greatest(0, v_stam_loss - v_absorb);
    v_rec := public.internal_record_pet_passive_use(v_metrics, v_stable, 'Bear-Veteran', v_today_key);
    v_metrics := v_rec->'metrics'; v_stable := v_rec->'stable';
    v_passive_label := coalesce(v_passive_label, 'Pele de Ferro');
  end if;
  if v_stam_loss > 0 and public.internal_can_trigger_pet_passive(v_metrics, v_stable, 'Cactus-Veteran', 2, v_today_key) then
    v_thorns_dmg := round((v_stam_loss * (1.25 + v_pet_lv * 0.25))::numeric)::integer;
    v_boss_dmg := v_boss_dmg + v_thorns_dmg;
    v_rec := public.internal_record_pet_passive_use(v_metrics, v_stable, 'Cactus-Veteran', v_today_key);
    v_metrics := v_rec->'metrics'; v_stable := v_rec->'stable';
    v_passive_label := coalesce(v_passive_label, 'Espinhos de Contra-Ataque');
  end if;

  if v_profile.hp < (v_profile.max_hp * 0.5) and public.internal_can_trigger_pet_passive(v_metrics, v_stable, 'JackOLantern-Base', 1, v_today_key) then
    v_gold_gain := v_gold_gain + (16 + v_pet_lv * 4);
    v_extra_sta := v_extra_sta + (8 + v_pet_lv * 2);
    v_rec := public.internal_record_pet_passive_use(v_metrics, v_stable, 'JackOLantern-Base', v_today_key);
    v_metrics := v_rec->'metrics'; v_stable := v_rec->'stable';
    v_passive_label := coalesce(v_passive_label, 'Colheita Sombria');
  end if;
  if public.internal_can_trigger_pet_passive(v_metrics, v_stable, 'Gryphatrice-Jubilant', 2, v_today_key) then
    v_gold_gain := v_gold_gain + (12 + v_pet_lv * 3);
    v_extra_frags := v_extra_frags + (1 + floor((v_pet_lv + 1) / 2.0)::integer);
    v_rec := public.internal_record_pet_passive_use(v_metrics, v_stable, 'Gryphatrice-Jubilant', v_today_key);
    v_metrics := v_rec->'metrics'; v_stable := v_rec->'stable';
    v_passive_label := coalesce(v_passive_label, 'Colheita Dourada');
  end if;
  if public.internal_can_trigger_pet_passive(v_metrics, v_stable, 'Turkey-Base', 2, v_today_key) then
    v_gold_gain := v_gold_gain + (10 + v_pet_lv * 2);
    v_uni_accel := 1.125 + v_pet_lv * 0.025;
    v_rec := public.internal_record_pet_passive_use(v_metrics, v_stable, 'Turkey-Base', v_today_key);
    v_metrics := v_rec->'metrics'; v_stable := v_rec->'stable';
    v_passive_label := coalesce(v_passive_label, 'Banquete da Guilda');
  end if;
  if (v_qs >= 15 or v_mins >= 30) and public.internal_can_trigger_pet_passive(v_metrics, v_stable, 'Gryphon-Gryphatrice', 1, v_today_key) then
    v_extra_frags := v_extra_frags + (1 + floor((v_pet_lv + 1) / 2.0)::integer);
    if random()::numeric < (0.16 + v_pet_lv * 0.04) then
      v_stable := jsonb_set(v_stable, '{potions}', to_jsonb(coalesce((v_stable->>'potions')::integer, 0) + 1), true);
      v_drop_label := coalesce(v_drop_label || ' + Poção de Chocar', 'Poção de Chocar');
    end if;
    v_rec := public.internal_record_pet_passive_use(v_metrics, v_stable, 'Gryphon-Gryphatrice', v_today_key);
    v_metrics := v_rec->'metrics'; v_stable := v_rec->'stable';
    v_passive_label := coalesce(v_passive_label, 'Olhar de Águia');
  end if;
  if v_mins >= 45 and public.internal_can_trigger_pet_passive(v_metrics, v_stable, 'JackOLantern-RoyalPurple', 1, v_today_key) then
    v_status_effects := v_status_effects || jsonb_build_array(jsonb_build_object('id', 'personal_boss_vuln', 'value', 0.10 + v_pet_lv * 0.02, 'stacks', 1, 'expiresOn', 'consumed'));
    v_rec := public.internal_record_pet_passive_use(v_metrics, v_stable, 'JackOLantern-RoyalPurple', v_today_key);
    v_metrics := v_rec->'metrics'; v_stable := v_rec->'stable';
    v_passive_label := coalesce(v_passive_label, 'Maldição Real');
  end if;

  if v_guard > 0 and v_stam_loss > 0 then
    v_guard_assist := round(((case when v_profile.hero_class = 'guardian' then 24.0 else 18.0 end + (v_attrs->>'con')::numeric * 0.35) * public.internal_skill_level_scale(v_profile.level))::numeric)::integer;
  end if;

  v_old_hp := v_profile.hp;
  v_prog := public.internal_grant_xp_and_resources(
    v_profile.level,
    v_profile.xp,
    least(public.internal_expected_max_hp(v_profile.level, (v_attrs->>'con')::integer), greatest(0, v_profile.hp - v_stam_loss) + v_extra_sta),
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

  if v_stam_loss > 0 and (v_prog->>'hp')::integer < ((v_prog->>'max_hp')::integer * 0.30) and public.internal_can_trigger_pet_passive(v_metrics, v_stable, 'Phoenix-Base', 1, v_today_key) then
    v_prog := jsonb_set(v_prog, '{hp}', to_jsonb(least((v_prog->>'max_hp')::integer, (v_prog->>'hp')::integer + greatest(15, round(((v_prog->>'max_hp')::integer * (0.2125 + v_pet_lv * 0.0375))::numeric)::integer))), true);
    v_rec := public.internal_record_pet_passive_use(v_metrics, v_stable, 'Phoenix-Base', v_today_key);
    v_metrics := v_rec->'metrics'; v_stable := v_rec->'stable';
    v_passive_label := coalesce(v_passive_label, 'Renascimento');
  end if;

  v_drop_roll := public.internal_effort_drop_chance((v_attrs->>'per')::integer, v_total_factor, (v_deck->>'dropChancePct')::numeric);
  if random()::numeric <= v_drop_roll then
    if random() < 0.5 then v_drop_kind := 'eggs'; v_drop_label := 'Ovo';
    else v_drop_kind := 'potions'; v_drop_label := 'Poção de Chocar'; end if;
    v_stable := jsonb_set(v_stable, ARRAY[v_drop_kind], to_jsonb(coalesce((v_stable->>v_drop_kind)::integer, 0) + 1), true);
  end if;

  if public.internal_can_trigger_pet_passive(v_metrics, v_stable, 'Orca-Base', 1, v_today_key) then
    if v_pet_lv >= 5 or random()::numeric <= v_drop_roll then
      if random() < 0.5 then
        v_stable := jsonb_set(v_stable, '{eggs}', to_jsonb(coalesce((v_stable->>'eggs')::integer, 0) + 1), true);
        v_drop_label := coalesce(v_drop_label || ' + Ovo', 'Ovo');
      else
        v_stable := jsonb_set(v_stable, '{potions}', to_jsonb(coalesce((v_stable->>'potions')::integer, 0) + 1), true);
        v_drop_label := coalesce(v_drop_label || ' + Poção de Chocar', 'Poção de Chocar');
      end if;
    end if;
    v_rec := public.internal_record_pet_passive_use(v_metrics, v_stable, 'Orca-Base', v_today_key);
    v_metrics := v_rec->'metrics'; v_stable := v_rec->'stable';
    v_passive_label := coalesce(v_passive_label, 'Caça Abissal');
  end if;

  -- Bond XP em Estudo
  v_bond_raw := greatest(5, round((v_total_factor * 22.0)::numeric)::integer);
  v_bond_res := public.internal_grant_pet_bond_xp(v_stable, v_bond_raw, v_today_key, true);
  v_stable := v_bond_res->'stable';

  -- Roleta
  v_roulette := coalesce(v_metrics->'roulette', '{"energy":0,"tokens":0,"pityCounter":0,"totalSpins":0}'::jsonb) - 'energyDayKey';
  v_energy := round(((v_mins::numeric * 0.5) + (case when v_did_q then v_qs::numeric * 1.2 else 0.0 end))::numeric, 1);
  if public.internal_can_trigger_pet_passive(v_metrics, v_stable, 'Fox-Veteran', 1, v_today_key) then
    v_energy := v_energy + (8 + v_pet_lv * 2);
    v_rec := public.internal_record_pet_passive_use(v_metrics, v_stable, 'Fox-Veteran', v_today_key);
    v_metrics := v_rec->'metrics'; v_stable := v_rec->'stable';
    v_passive_label := coalesce(v_passive_label, 'Astúcia da Roleta');
  end if;
  v_total_energy := coalesce((v_roulette->>'energy')::numeric, 0) + v_energy;
  if v_total_energy >= 100.0 then
    v_tokens_earned := floor(v_total_energy / 100.0)::integer;
    v_total_energy := round((v_total_energy - (v_tokens_earned * 100.0))::numeric, 1);
  else
    v_total_energy := round(v_total_energy::numeric, 1);
  end if;
  v_roulette := jsonb_set(v_roulette, '{tokens}', to_jsonb(coalesce((v_roulette->>'tokens')::integer, 0) + v_tokens_earned), true);
  v_roulette := jsonb_set(v_roulette, '{energy}', to_jsonb(v_total_energy), true);

  -- Universos
  v_uni := public.internal_sync_universe_progress(v_metrics->'universes', v_now_ms);
  v_active_uni := nullif(v_uni->>'activeUniverseId', '');
  if v_active_uni is not null then
    v_boost_ms := round(((v_mins::numeric + (case when v_did_q then v_qs::numeric * 2.0 else 0.0 end)) * 60000.0 * v_uni_accel)::numeric)::bigint;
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
    v_metrics := public.internal_advance_class_trial(v_metrics, 'overcharged_studies', 1);
    if v_overcharge_blind > 0 and v_party.id is not null then
      select coalesce(jsonb_agg(e), '[]'::jsonb) into v_party_effects from jsonb_array_elements(v_party_effects) e where e->>'id' <> 'boss_blinded';
      v_party_effects := v_party_effects || jsonb_build_array(jsonb_build_object('id', 'boss_blinded', 'value', v_overcharge_blind, 'expiresOn', 'boss_change'));
      update public.parties set status_effects = v_party_effects where id = v_party.id;
    end if;
  end if;

  select coalesce(jsonb_agg(elem), '[]'::jsonb) into v_status_effects
  from jsonb_array_elements(v_status_effects) elem
  where elem->>'id' not in ('arcane_overcharge', 'blade_of_discipline', 'light_meditation', 'battle_enchantment', 'post_dodge_bonus', 'personal_boss_vuln', 'pet_next_sta_half');
  v_metrics := jsonb_set(v_metrics, '{statusEffects}', v_status_effects, true);

  v_study_eq_mins := v_mins + round((v_qs * 1.8)::numeric)::integer;
  v_metrics := public.internal_advance_class_trial(v_metrics, 'study_minutes', greatest(1, v_study_eq_mins));
  v_metrics := public.internal_advance_class_trial(v_metrics, 'gold_earned', v_gold_gain);

  -- M1: avançar guarded_actions / shadow_actions também em estudos
  if v_had_guard then v_metrics := public.internal_advance_class_trial(v_metrics, 'guarded_actions', 1); end if;
  if v_had_shadow then v_metrics := public.internal_advance_class_trial(v_metrics, 'shadow_actions', 1); end if;

  if coalesce(v_metrics->>'effortChargesDayKey', '') = v_today_key then
    v_effort_charges := coalesce((v_metrics->>'effortCharges')::integer, 0);
  else
    v_effort_charges := 0;
  end if;
  if v_mins >= 60 or v_qs >= 50 then v_effort_gain := 2;
  elsif v_mins >= 30 or v_qs >= 25 then v_effort_gain := 1;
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
      v_metrics := jsonb_set(v_metrics, '{pendingSkillBuff}', to_jsonb(v_profile.hero_class), true);
    end if;
  end if;

  if coalesce(v_stable->>'equippedPet', '') = 'Dragon-Veteran' and public.internal_can_trigger_pet_passive(v_metrics, v_stable, 'Dragon-Veteran', 3, v_today_key) then
    v_metrics := jsonb_set(v_metrics, '{petVetDay}', to_jsonb(v_today_key), true);
    v_metrics := jsonb_set(v_metrics, '{petVetStacks}', to_jsonb(least(3, v_vet_stacks + 1)), true);
    v_rec := public.internal_record_pet_passive_use(v_metrics, v_stable, 'Dragon-Veteran', v_today_key);
    v_metrics := v_rec->'metrics'; v_stable := v_rec->'stable';
  end if;

  if v_extra_frags > 0 then
    v_metrics := jsonb_set(v_metrics, '{fragments}', to_jsonb(coalesce((v_metrics->>'fragments')::integer, 0) + v_extra_frags), true);
  end if;
  v_metrics := jsonb_set(v_metrics, '{lastActionKind}', '"study"'::jsonb, true);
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

  v_label := case when v_did_q then 'Bateria de Questões' else 'Estudo Teórico' end;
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
      select * into v_profile from public.profiles where id = v_uid;
      select * into v_party from public.parties where id = v_profile.party_id;
    end if;
  end if;

  return jsonb_build_object(
    'profile', to_jsonb(v_profile),
    'party', to_jsonb(v_party),
    'result', jsonb_build_object(
      'deltaXp', v_xp_gain,
      'deltaGold', v_gold_gain,
      'mpGained', v_mp_gain,
      'staminaLost', v_stam_loss,
      'dodged', v_dodged,
      'bossDamage', v_boss_dmg,
      'isCritical', v_is_crit,
      'leveledUp', coalesce((v_prog->>'leveledUp')::boolean, false) or coalesce((v_claim_res->>'leveledUp')::boolean, false),
      'nextLevel', v_profile.level,
      'becameExhausted', (v_old_hp > 0 and v_profile.hp = 0),
      'dropLabel', v_drop_label,
      'bondXpGained', coalesce((v_bond_res->>'gained')::integer, 0),
      'petLeveledUp', coalesce((v_bond_res->>'leveledUp')::boolean, false),
      'petNewLevel', coalesce((v_bond_res->>'newLevel')::integer, 1),
      'petPassiveLabel', v_passive_label,
      'bossDefeated', coalesce((v_boss_res->>'defeated')::boolean, false),
      'bossName', coalesce(v_boss_res->>'defeatedBossName', v_party.boss_name, ''),
      'nextBossName', v_party.boss_name
    )
  );
end;
$$;

revoke all on function public.log_study_entry(text, integer, boolean, integer) from public;
grant execute on function public.log_study_entry(text, integer, boolean, integer) to authenticated;

-- 4. cast_class_skill (C1 + C6 + C7 + C8 + A11 + A12 + M2 + M3 + M4)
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
  v_cls record;
  v_family text;
  v_hybrid_mult numeric := 1.0;
  v_skill_name text;
  v_mp_cost integer;
  v_gold_cost integer := 0;
  v_daily_limit integer := null;
  v_any_can_buff boolean := false;
  v_metrics jsonb;
  v_daily_casts jsonb;
  v_counts jsonb;
  v_used integer := 0;
  v_attrs jsonb;
  v_deck jsonb;
  v_pet jsonb;
  v_pet_lv integer := 1;
  v_str integer; v_int integer; v_con integer; v_per integer;
  v_posture jsonb;
  v_guard integer;
  v_crit_guar boolean;
  v_shadow integer;
  v_skill_level_scale numeric;
  v_skill_power_mult numeric;
  v_healer_heal_mult numeric;
  v_spec_assist_mult numeric := 1.0;
  v_exhaust_mult numeric;
  v_vuln_mult numeric;
  v_shadow_crit boolean;
  v_crit_chance numeric;
  v_crit_mult numeric;
  v_crit_overcap numeric;
  v_status_effects jsonb := '[]'::jsonb;
  v_party_effects jsonb := '[]'::jsonb;
  v_has_overcharge boolean := false;
  v_overcharge_val numeric := 0;
  v_loot_lv_mult numeric;
  v_raw_dmg integer := 0;
  v_boss_dmg integer := 0;
  v_assist integer := 0;
  v_healed_hp integer := 0;
  v_gold_gain integer := 0;
  v_frags_gained integer := 0;
  v_stam_loss integer := 0;
  v_stam_mult numeric := 1.0;
  v_dodged boolean := false;
  v_dodge_chance numeric := 0;
  v_armor_pen numeric := 0;
  v_group_heal integer := 0;
  v_group_mana integer := 0;
  v_applied_buff_key text := null;
  v_applied_buff_amt integer := 0;
  v_buff_bonus integer := 0;
  v_next_buff_val integer := 0;
  v_applied_buff_key2 text := null;
  v_applied_buff_amt2 integer := 0;
  v_next_buff_val2 integer := 0;
  v_buffs jsonb;
  v_hp integer;
  v_mp integer;
  v_gold integer;
  v_boss_attack integer := 12;
  v_boss_stage integer := 1;
  v_boss_arm integer := 0;
  v_boss_rm integer := 0;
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
  v_applied_vuln boolean := false;
  v_applied_weak boolean := false;
  v_already_vuln boolean := false;
  v_apply_arm_shred integer := 0;
  v_apply_mr_shred integer := 0;
  v_apply_blind integer := 0;
  v_apply_paralyze boolean := false;
  v_apply_sta_aura boolean := false;
  v_has_paralyze_immunity boolean := false;
  v_effort_charges integer := 0;
  v_dmg_profile jsonb := null;
  v_fury_stacks integer := 0;
  v_fury_mult numeric := 1.0;
  v_extra_skill_mult numeric := 1.0;
  v_extra_crit numeric := 0;
  v_war_siphon_heal boolean := false;
  v_rescue_bonus integer := 0;
  v_prev_inst_id text;
  v_ally record;
  v_ally_metrics jsonb;
  v_ally_mp_rec integer;
  v_ally_mp_add integer;
  v_ally_attrs jsonb;
  v_ally_max_hp integer;
  v_ally_buffs jsonb;
  v_new_party_effects jsonb;
  v_cur_val integer;
  v_has_effect boolean;
  v_paralyzed_before boolean := false;
  v_has_arm_shred boolean := false;
  v_has_control boolean := false;
  v_passive_label text := null;
  v_rec jsonb;
  v_absorb integer := 0;
  v_thorns_dmg integer := 0;
  v_mp_refund integer := 0;
  v_extra_buff_tag text := null;
begin
  if v_uid is null then raise exception 'UNAUTHENTICATED'; end if;
  perform set_config('habitquest.trusted_rpc', 'on', true);

  select * into v_profile from public.profiles where id = v_uid for update;
  if not found then raise exception 'PROFILE_NOT_FOUND'; end if;

  if v_profile.party_id is not null then
    select * into v_party from public.parties where id = v_profile.party_id for update;
    if found then
      v_boss_attack := v_party.boss_attack;
      v_boss_stage := coalesce(v_party.boss_stage, 1);
      v_boss_arm := coalesce(v_party.physical_armor, 0);
      v_boss_rm := coalesce(v_party.magic_resist, 0);
      v_boss_vuln := v_party.boss_vulnerable;
      v_boss_weak := v_party.boss_weakened;
      v_party_effects := case when jsonb_typeof(v_party.status_effects) = 'array' then v_party.status_effects else '[]'::jsonb end;
      select exists(select 1 from jsonb_array_elements(v_party_effects) e where e->>'id' = 'boss_paralyzed' and coalesce((e->>'stacks')::integer, 0) > 0) into v_paralyzed_before;
      select exists(select 1 from jsonb_array_elements(v_party_effects) e where e->>'id' = 'armor_shred') into v_has_arm_shred;
      select exists(select 1 from jsonb_array_elements(v_party_effects) e where e->>'id' in ('boss_paralyzed', 'boss_blinded', 'mr_shred')) into v_has_control;
    end if;
  end if;

  select * into v_skill from public.game_skills where id = p_skill_id;
  if not found then raise exception 'UNKNOWN_SKILL'; end if;
  if v_skill.class_id <> v_profile.hero_class then raise exception 'SKILL_WRONG_CLASS'; end if;

  select * into v_cls from public.game_classes where id = v_profile.hero_class;
  v_family := coalesce(v_cls.family, public.internal_class_family(v_profile.hero_class));
  -- C8: hybridTax corrigido de 0.90 para 0.96
  v_hybrid_mult := case when coalesce(v_cls.is_hybrid, false) then 0.96 else 1.0 end;
  v_skill_name := v_skill.name;
  v_daily_limit := v_skill.daily_limit;
  v_dmg_profile := v_skill.damage_profile;

  v_metrics := coalesce(v_profile.metrics, '{}'::jsonb);
  v_stable := coalesce(v_profile.stable, '{"eggs":0,"potions":0,"pets":{}}'::jsonb);
  v_attrs := public.internal_total_attributes(v_profile.hero_class, v_profile.equipped, v_profile.allocated_stats, v_profile.buffs, v_metrics, v_stable);
  v_deck := v_attrs->'deck';
  v_pet := v_attrs->'pet';
  v_pet_lv := coalesce((v_pet->>'petLevel')::integer, 1);
  v_str := (v_attrs->>'str')::integer;
  v_int := (v_attrs->>'int')::integer;
  v_con := (v_attrs->>'con')::integer;
  v_per := (v_attrs->>'per')::integer;

  v_mp_cost := public.internal_effective_skill_mp_cost(v_skill.mp_cost, v_int);
  if v_profile.mp < v_mp_cost then
    raise exception 'NO_MP: Mana insuficiente!';
  end if;

  if coalesce(v_skill.gold_cost_scale, false) then
    v_gold_cost := least(60, 30 + floor(greatest(1, v_profile.level) * 0.6)::integer);
    if v_profile.gold < v_gold_cost then
      raise exception 'INSUFFICIENT_GOLD: Você precisa de % GP para conjurar %.', v_gold_cost, v_skill_name;
    end if;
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

  -- M3: exigir que alguém precise de cura também nas curas Tier 2
  if p_skill_id in ('guild_wall', 'iron_refuge', 'restoring_light', 'redemption_flame', 'rallying_hymn') then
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

  if p_skill_id = 'thunder_chains' then
    select exists(select 1 from jsonb_array_elements(v_party_effects) e where e->>'id' = 'boss_paralyzed_immunity' and coalesce((e->>'stacks')::integer, 0) > 0) into v_has_paralyze_immunity;
    if v_has_paralyze_immunity then
      raise exception 'PARALYZE_IMMUNITY: O Boss está temporariamente imune à Paralisia!';
    end if;
  end if;

  if coalesce(v_metrics->>'effortChargesDayKey', '') = v_today_key then
    v_effort_charges := coalesce((v_metrics->>'effortCharges')::integer, 0);
  else
    v_effort_charges := 0;
  end if;

  v_buffs := coalesce(v_profile.buffs, '{"str":0,"int":0,"con":0,"per":0}'::jsonb);
  v_posture := coalesce(v_metrics->'postureState', '{"guardCharges":0,"critGuarantee":false,"shadowCharges":0}'::jsonb);
  v_guard := greatest(0, coalesce((v_posture->>'guardCharges')::integer, 0));
  v_crit_guar := coalesce((v_posture->>'critGuarantee')::boolean, false);
  v_shadow := greatest(0, coalesce((v_posture->>'shadowCharges')::integer, 0));

  v_status_effects := case when jsonb_typeof(v_metrics->'statusEffects') = 'array' then v_metrics->'statusEffects' else '[]'::jsonb end;
  if p_skill_id in ('arcane_bolt', 'arcane_lance') then
    select
      exists(select 1 from jsonb_array_elements(v_status_effects) elem where elem->>'id' = 'arcane_overcharge'),
      coalesce((select max((elem->>'value')::numeric) from jsonb_array_elements(v_status_effects) elem where elem->>'id' = 'arcane_overcharge'), 0)
    into v_has_overcharge, v_overcharge_val;
  end if;

  -- C7: Efeitos pessoais ativos em skills
  if exists(select 1 from jsonb_array_elements(v_status_effects) e where e->>'id' = 'power_trance') then
    v_extra_skill_mult := v_extra_skill_mult + 0.15;
    v_extra_crit := v_extra_crit + 0.10;
  end if;
  if exists(select 1 from jsonb_array_elements(v_status_effects) e where e->>'id' = 'post_dodge_bonus') then
    v_extra_skill_mult := v_extra_skill_mult + 0.15;
  end if;
  if exists(select 1 from jsonb_array_elements(v_status_effects) e where e->>'id' = 'personal_boss_vuln') then
    v_extra_skill_mult := v_extra_skill_mult + (select coalesce(max((e->>'value')::numeric), 0.12) from jsonb_array_elements(v_status_effects) e where e->>'id' = 'personal_boss_vuln');
  end if;
  if exists(select 1 from jsonb_array_elements(v_status_effects) e where e->>'id' = 'pet_next_sta_half') then
    v_stam_mult := v_stam_mult * 0.5;
  end if;

  -- C7: Passivas Tier 2 em skills
  if v_profile.hero_class = 'ranger' and (v_boss_vuln or v_has_arm_shred) then
    v_extra_skill_mult := v_extra_skill_mult + 0.15;
  end if;
  if v_profile.hero_class = 'elementalist' and (v_boss_weak or v_has_control) then
    v_extra_skill_mult := v_extra_skill_mult + 0.10;
  end if;
  if v_profile.hero_class = 'arcane_blade' and p_skill_id = 'rupture_seal' and coalesce(v_metrics->>'pendingSkillBuff', '') = 'arcane_blade' then
    v_extra_skill_mult := v_extra_skill_mult + 0.15;
    v_metrics := v_metrics - 'pendingSkillBuff';
  elsif v_profile.hero_class = 'templar' and coalesce(v_metrics->>'pendingSkillBuff', '') = 'templar' and v_skill.kind = 'damage' then
    v_extra_skill_mult := v_extra_skill_mult + 0.20;
    v_stam_mult := v_stam_mult * 0.75;
    v_metrics := v_metrics - 'pendingSkillBuff';
  elsif v_profile.hero_class = 'war_mage' and coalesce(v_metrics->>'pendingSkillBuff', '') = 'war_mage' and v_skill.kind = 'damage' then
    v_extra_skill_mult := v_extra_skill_mult + 0.15;
    v_metrics := v_metrics - 'pendingSkillBuff';
  end if;

  -- Pet Passiva em Skill de Combate: Wolf-Cerberus (reembolsa MP + 10% crit)
  if v_skill.kind = 'damage' and public.internal_can_trigger_pet_passive(v_metrics, v_stable, 'Wolf-Cerberus', 2, v_today_key) then
    v_mp_refund := greatest(1, round((v_mp_cost * (0.225 + v_pet_lv * 0.025))::numeric)::integer);
    v_extra_crit := v_extra_crit + 0.10;
    v_rec := public.internal_record_pet_passive_use(v_metrics, v_stable, 'Wolf-Cerberus', v_today_key);
    v_metrics := v_rec->'metrics'; v_stable := v_rec->'stable';
    v_passive_label := 'Eco Arcano';
  end if;
  if v_skill.kind = 'damage' and public.internal_can_trigger_pet_passive(v_metrics, v_stable, 'Gryphon-RoyalPurple', 1, v_today_key) then
    v_extra_skill_mult := v_extra_skill_mult + (0.1625 + v_pet_lv * 0.0375);
    v_rec := public.internal_record_pet_passive_use(v_metrics, v_stable, 'Gryphon-RoyalPurple', v_today_key);
    v_metrics := v_rec->'metrics'; v_stable := v_rec->'stable';
    v_passive_label := coalesce(v_passive_label, 'Soberania Real');
  end if;

  v_skill_level_scale := public.internal_skill_level_scale(v_profile.level);
  v_skill_power_mult := public.internal_int_skill_power_mult(v_int, v_profile.hero_class)
                        * (1.0 + (case when coalesce((v_metrics->'partyBuffExtras'->>'songSkillPower')::numeric, 0) > 0 then 0.10 else 0.0 end));
  v_healer_heal_mult := case when v_family = 'healer' then 1.15 else 1.0 end;
  v_spec_assist_mult := case when v_profile.hero_class in ('knight', 'herald', 'elementalist') then 1.2 else 1.0 end;
  v_exhaust_mult := case when v_profile.hp <= 0 and not v_crit_guar and not v_has_overcharge then 0.7 else 1.0 end;
  v_vuln_mult := case when v_boss_vuln then 1.2 else 1.0 end;
  v_crit_chance := public.internal_crit_chance(v_profile.hero_class, v_str, v_per, v_shadow, (v_deck->>'critChancePct')::numeric)
                   + v_extra_crit
                   + (case when coalesce((v_metrics->'partyBuffExtras'->>'carnageCrit')::numeric, 0) > 0 then 0.05 else 0 end);
  v_crit_overcap := public.internal_crit_overcap_bonus(v_profile.hero_class, v_str, v_per, v_shadow, (v_deck->>'critChancePct')::numeric);
  if v_profile.hero_class = 'ranger' then v_crit_chance := least(0.65, v_crit_chance + 0.10); end if;
  v_shadow_crit := (not v_crit_guar) and (random()::numeric < v_crit_chance);
  v_crit_mult := case
    when v_crit_guar then (case when v_family = 'warrior' then 1.9 else 1.75 end)
    when v_shadow_crit then (case when v_family = 'warrior' then 1.65 else 1.5 end)
    else 1.0
  end;
  if v_crit_guar or v_shadow_crit then
    v_crit_mult := v_crit_mult + v_crit_overcap;
    if public.internal_can_trigger_pet_passive(v_metrics, v_stable, 'MantisShrimp-Base', 2, v_today_key) then
      v_crit_mult := v_crit_mult + (0.175 + v_pet_lv * 0.025);
      v_rec := public.internal_record_pet_passive_use(v_metrics, v_stable, 'MantisShrimp-Base', v_today_key);
      v_metrics := v_rec->'metrics'; v_stable := v_rec->'stable';
      v_passive_label := coalesce(v_passive_label, 'Golpe Relâmpago');
    end if;
  end if;

  v_fury_stacks := least(3, greatest(0, coalesce((v_metrics->>'furyStacks')::integer, 0)));
  if v_profile.hero_class = 'berserker' and v_fury_stacks > 0 then
    v_fury_mult := 1.0 + v_fury_stacks * 0.05;
  end if;

  v_hp := v_profile.hp;
  v_mp := least(v_profile.max_mp, v_profile.mp - v_mp_cost + v_mp_refund);
  v_gold := v_profile.gold - v_gold_cost;

  case p_skill_id
    -- TIER 0 & TIER 1
    when 'improvised_strike' then
      v_raw_dmg := greatest(1, round(((8 + v_str * 0.6 + v_int * 0.3) * v_skill_level_scale * v_skill_power_mult * v_exhaust_mult * v_vuln_mult * v_crit_mult)::numeric)::integer);
      v_stam_mult := v_stam_mult * 0.9;
    when 'quick_breath' then
      v_healed_hp := least(v_profile.max_hp - v_hp, round(((10 + v_con * 0.6) * v_skill_power_mult * v_healer_heal_mult)::numeric)::integer);
      v_hp := v_hp + v_healed_hp;
    when 'shield_bash' then
      v_raw_dmg := greatest(1, round(((12 + v_con * 1.05 + v_str * 0.45) * v_skill_level_scale * v_skill_power_mult * v_exhaust_mult * v_vuln_mult * v_crit_mult)::numeric)::integer);
      v_stam_mult := v_stam_mult * 0.5;
    when 'guild_wall' then
      v_group_heal := least(240, greatest(1, round(((16 + v_con * 1.0) * v_healer_heal_mult * v_skill_power_mult)::numeric)::integer));
      v_healed_hp := least(v_profile.max_hp - v_hp, v_group_heal); v_hp := v_hp + v_healed_hp;
      v_assist := round(((45 + v_con * 0.6) * v_skill_level_scale * v_skill_power_mult)::numeric)::integer;
      v_gold_gain := 12; v_gold := v_gold + v_gold_gain;
    when 'defensive_stance' then
      v_guard := 3;
    when 'guild_bastion' then
      v_buff_bonus := greatest(8, round((v_con * 0.15)::numeric)::integer);
      v_applied_buff_key := 'con';
      v_assist := round((50 * v_skill_level_scale * v_skill_power_mult)::numeric)::integer;
      v_gold_gain := 12; v_gold := v_gold + v_gold_gain;
    when 'heavy_slash' then
      v_raw_dmg := greatest(1, round(((15 + v_str * 1.35 + v_con * 0.25) * v_skill_level_scale * v_skill_power_mult * v_exhaust_mult * v_vuln_mult * v_crit_mult)::numeric)::integer);
    when 'sure_strike' then
      v_crit_guar := true;
    when 'guard_break' then
      v_raw_dmg := greatest(1, round(((10 + v_str * 0.85) * v_skill_level_scale * v_skill_power_mult * v_exhaust_mult * v_vuln_mult * v_crit_mult)::numeric)::integer);
      v_already_vuln := v_boss_vuln; v_applied_vuln := true;
      if not v_already_vuln then
        v_assist := round((45 * v_skill_level_scale * v_skill_power_mult)::numeric)::integer;
        v_gold_gain := 12; v_gold := v_gold + v_gold_gain;
      end if;
    when 'war_cry' then
      v_buff_bonus := greatest(8, round((v_str * 0.15)::numeric)::integer);
      v_applied_buff_key := 'str';
      v_assist := round((50 * v_skill_level_scale * v_skill_power_mult)::numeric)::integer;
      v_gold_gain := 12; v_gold := v_gold + v_gold_gain;
    when 'agile_dash' then
      v_raw_dmg := greatest(1, round(((12 + v_per * 1.2 + v_str * 0.25) * v_skill_level_scale * v_skill_power_mult * v_exhaust_mult * v_vuln_mult * v_crit_mult)::numeric)::integer);
      v_dodge_chance := 0.50;
    when 'opportunist_loot' then
      v_loot_lv_mult := 1.0 + least(0.6::numeric, greatest(0, v_profile.level - 1)::numeric * 0.015);
      v_gold_gain := least(80, greatest(1, round(((14 + v_per * 0.75) * v_loot_lv_mult * v_skill_power_mult * v_exhaust_mult)::numeric)::integer));
      v_gold := v_gold + v_gold_gain;
      v_assist := round((25 * v_skill_level_scale * v_skill_power_mult)::numeric)::integer;
      v_drop_roll := public.internal_drop_chance(v_per, (v_deck->>'dropChancePct')::numeric);
      if random()::numeric <= v_drop_roll then
        if random() < 0.5 then v_drop_label := 'Ovo'; v_stable := jsonb_set(v_stable, '{eggs}', to_jsonb(coalesce((v_stable->>'eggs')::integer, 0) + 1), true);
        else v_drop_label := 'Poção de Chocar'; v_stable := jsonb_set(v_stable, '{potions}', to_jsonb(coalesce((v_stable->>'potions')::integer, 0) + 1), true); end if;
      end if;
    when 'shadow_steps' then
      v_shadow := 3;
    when 'mark_prey' then
      v_buff_bonus := greatest(8, round((v_per * 0.15)::numeric)::integer);
      v_applied_buff_key := 'per';
      v_assist := round((50 * v_skill_level_scale * v_skill_power_mult)::numeric)::integer;
      v_gold_gain := 15; v_gold := v_gold + v_gold_gain;
    when 'arcane_bolt' then
      v_raw_dmg := greatest(1, round(((14 + v_int * 1.25 + v_per * 0.2) * v_skill_level_scale * v_skill_power_mult * (case when v_has_overcharge then 1.35 else 1.0 end) * v_exhaust_mult * v_vuln_mult * v_crit_mult)::numeric)::integer);
      v_stam_mult := v_stam_mult * 0.9;
    when 'arcane_overcharge' then
      select coalesce(jsonb_agg(elem), '[]'::jsonb) into v_status_effects from jsonb_array_elements(v_status_effects) elem where elem->>'id' <> 'arcane_overcharge';
      v_status_effects := v_status_effects || jsonb_build_array(jsonb_build_object('id', 'arcane_overcharge', 'stacks', 1, 'value', public.internal_arcane_overcharge_pct(v_int), 'expiresOn', 'consumed'));
      v_metrics := jsonb_set(v_metrics, '{statusEffects}', v_status_effects, true);
    when 'ethereal_wave' then
      v_group_mana := least(18, greatest(8, round((10 + v_int * 0.1)::numeric)::integer));
      v_assist := round(((50 + v_int * 0.4) * v_skill_level_scale * v_skill_power_mult)::numeric)::integer;
      v_gold_gain := 10; v_gold := v_gold + v_gold_gain;
    when 'curse_weakness' then
      v_applied_weak := true;
      v_assist := round((55 * v_skill_level_scale * v_skill_power_mult)::numeric)::integer;
      v_gold_gain := 12; v_gold := v_gold + v_gold_gain;

    -- TIER 2 — ESPADACHIM
    when 'brutal_cleave' then
      v_raw_dmg := greatest(1, round(((19 + v_str * 1.55 + v_con * 0.2) * v_fury_mult * v_skill_level_scale * v_skill_power_mult * v_exhaust_mult * v_vuln_mult * v_crit_mult)::numeric)::integer);
    when 'advanced_training_fury' then
      v_crit_guar := true;
      v_effort_charges := least(2, v_effort_charges + 1);
      v_metrics := jsonb_set(v_metrics, '{effortCharges}', to_jsonb(v_effort_charges), true);
      v_metrics := jsonb_set(v_metrics, '{effortChargesDayKey}', to_jsonb(v_today_key), true);
    when 'rend_flesh' then
      v_raw_dmg := greatest(1, round(((18 + v_str * 1.3) * v_fury_mult * v_skill_level_scale * v_skill_power_mult * v_exhaust_mult * v_vuln_mult * v_crit_mult)::numeric)::integer);
      if v_effort_charges >= 2 then
        v_effort_charges := v_effort_charges - 2;
        v_metrics := jsonb_set(v_metrics, '{effortCharges}', to_jsonb(v_effort_charges), true);
      else
        v_dmg_profile := '{"physical":1.0}'::jsonb;
      end if;
      v_assist := round((45 * v_skill_level_scale * v_skill_power_mult)::numeric)::integer;
    when 'carnage_howl' then
      v_buff_bonus := greatest(10, round((v_str * 0.18)::numeric)::integer);
      v_applied_buff_key := 'str';
      v_extra_buff_tag := 'carnageCrit';
      v_assist := round((55 * v_skill_level_scale * v_skill_power_mult)::numeric)::integer;
      v_gold_gain := 12; v_gold := v_gold + v_gold_gain;
    when 'steel_charge' then
      v_raw_dmg := greatest(1, round(((16 + v_str * 1.1 + v_con * 0.65) * v_hybrid_mult * v_skill_level_scale * v_skill_power_mult * v_exhaust_mult * v_vuln_mult * v_crit_mult)::numeric)::integer);
      v_stam_mult := v_stam_mult * 0.6;
    when 'iron_discipline' then
      v_crit_guar := true;
      v_guard := greatest(v_guard, 2);
    when 'shatter_armor' then
      v_raw_dmg := greatest(1, round(((13 + v_str * 0.85 + v_con * 0.45) * v_hybrid_mult * v_skill_level_scale * v_skill_power_mult * v_exhaust_mult * v_vuln_mult * v_crit_mult)::numeric)::integer);
      v_apply_arm_shred := 35;
      v_already_vuln := v_boss_vuln; v_applied_vuln := true;
      v_assist := round((65 * v_skill_level_scale * v_skill_power_mult * v_spec_assist_mult)::numeric)::integer;
      v_gold_gain := 12; v_gold := v_gold + v_gold_gain;
    when 'war_banner' then
      v_buff_bonus := least(9, greatest(6, round((6 + (v_str + v_con) * 0.03)::numeric)::integer));
      v_applied_buff_key := 'str'; v_applied_buff_key2 := 'con';
      v_assist := round((60 * v_skill_level_scale * v_skill_power_mult * v_spec_assist_mult)::numeric)::integer;
      v_gold_gain := 12; v_gold := v_gold + v_gold_gain;
    when 'runic_slash' then
      v_raw_dmg := greatest(1, round(((16 + v_str * 1.05 + v_int * 0.75) * v_hybrid_mult * v_skill_level_scale * v_skill_power_mult * v_exhaust_mult * v_vuln_mult * v_crit_mult)::numeric)::integer);
      v_stam_mult := v_stam_mult * 0.9;
    when 'blade_of_discipline' then
      v_crit_guar := true;
      v_status_effects := v_status_effects || jsonb_build_array(jsonb_build_object('id', 'blade_of_discipline', 'stacks', 1, 'expiresOn', 'consumed'));
      v_metrics := jsonb_set(v_metrics, '{statusEffects}', v_status_effects, true);
    when 'rupture_seal' then
      v_raw_dmg := greatest(1, round(((14 + v_str * 0.8 + v_int * 0.65) * v_hybrid_mult * v_skill_level_scale * v_skill_power_mult * v_exhaust_mult * v_vuln_mult * v_crit_mult)::numeric)::integer);
      v_apply_mr_shred := 35;
      v_assist := round((55 * v_skill_level_scale * v_skill_power_mult)::numeric)::integer;
      v_gold_gain := 12; v_gold := v_gold + v_gold_gain;
    when 'song_of_blades' then
      v_buff_bonus := least(9, greatest(6, round((6 + v_str * 0.05)::numeric)::integer));
      v_applied_buff_key := 'str';
      v_extra_buff_tag := 'songSkillPower';
      v_assist := round((55 * v_skill_level_scale * v_skill_power_mult)::numeric)::integer;
      v_gold_gain := 12; v_gold := v_gold + v_gold_gain;

    -- TIER 2 — ESCUDEIRO (C8: sem v_hybrid_mult em curas de grupo)
    when 'bulwark_impact' then
      v_raw_dmg := greatest(1, round(((15 + v_con * 1.25 + v_str * 0.45) * v_skill_level_scale * v_skill_power_mult * v_exhaust_mult * v_vuln_mult * v_crit_mult)::numeric)::integer);
      v_stam_mult := v_stam_mult * 0.4;
      v_assist := round((35 * v_skill_level_scale * v_skill_power_mult)::numeric)::integer;
    when 'unyielding_aegis' then
      v_guard := 3;
      v_healed_hp := least(v_profile.max_hp - v_hp, 12); v_hp := v_hp + v_healed_hp;
    when 'iron_refuge' then
      v_group_heal := least(280, greatest(1, round(((22 + v_con * 1.2) * v_healer_heal_mult * v_skill_power_mult)::numeric)::integer));
      v_healed_hp := least(v_profile.max_hp - v_hp, v_group_heal); v_hp := v_hp + v_healed_hp;
      v_assist := round(((55 + v_con * 0.65) * v_skill_level_scale * v_skill_power_mult)::numeric)::integer;
      v_gold_gain := 12; v_gold := v_gold + v_gold_gain;
    when 'ktz_fortress' then
      v_buff_bonus := greatest(10, round((v_con * 0.18)::numeric)::integer);
      v_applied_buff_key := 'con';
      v_assist := round((60 * v_skill_level_scale * v_skill_power_mult)::numeric)::integer;
      v_gold_gain := 12; v_gold := v_gold + v_gold_gain;
    when 'luminous_judgment' then
      v_raw_dmg := greatest(1, round(((14 + v_con * 0.95 + v_int * 0.85) * v_hybrid_mult * v_skill_level_scale * v_skill_power_mult * v_exhaust_mult * v_vuln_mult * v_crit_mult)::numeric)::integer);
      v_stam_mult := v_stam_mult * 0.55;
    when 'light_meditation' then
      v_guard := greatest(v_guard, 1);
      v_status_effects := v_status_effects || jsonb_build_array(jsonb_build_object('id', 'light_meditation', 'stacks', 1, 'expiresOn', 'consumed'));
      v_metrics := jsonb_set(v_metrics, '{statusEffects}', v_status_effects, true);
    when 'restoring_light' then
      v_group_heal := least(300, greatest(1, round(((28 + v_con * 1.15 + v_int * 0.65) * v_healer_heal_mult * v_skill_power_mult)::numeric)::integer));
      v_rescue_bonus := 20;
      v_healed_hp := least(v_profile.max_hp - v_hp, v_group_heal + (case when v_hp < (v_profile.max_hp * 0.30) then v_rescue_bonus else 0 end));
      v_hp := v_hp + v_healed_hp;
      v_assist := round(((65 + v_con * 0.65) * v_skill_level_scale * v_skill_power_mult)::numeric)::integer;
      v_gold_gain := 12; v_gold := v_gold + v_gold_gain;
    when 'guild_sanctuary' then
      v_buff_bonus := least(9, greatest(6, round((6 + v_con * 0.05)::numeric)::integer));
      v_applied_buff_key := 'con';
      v_group_mana := 8;
      v_assist := round((60 * v_skill_level_scale * v_skill_power_mult)::numeric)::integer;
      v_gold_gain := 12; v_gold := v_gold + v_gold_gain;
    when 'verdict_hammer' then
      v_raw_dmg := greatest(1, round(((15 + v_con * 0.95 + v_str * 0.75) * v_hybrid_mult * v_skill_level_scale * v_skill_power_mult * v_exhaust_mult * v_vuln_mult * v_crit_mult)::numeric)::integer);
      v_stam_mult := v_stam_mult * 0.55;
    when 'anvil_vow' then
      v_crit_guar := true; v_guard := greatest(v_guard, 2);
    when 'redemption_flame' then
      v_group_heal := least(260, greatest(1, round(((20 + v_con * 1.0) * v_healer_heal_mult * v_skill_power_mult)::numeric)::integer));
      v_rescue_bonus := 15;
      v_healed_hp := least(v_profile.max_hp - v_hp, v_group_heal + (case when v_hp < (v_profile.max_hp * 0.30) then v_rescue_bonus else 0 end));
      v_hp := v_hp + v_healed_hp;
      v_assist := round(((55 + v_con * 0.55) * v_skill_level_scale * v_skill_power_mult)::numeric)::integer;
      v_gold_gain := 12; v_gold := v_gold + v_gold_gain;
    when 'templar_oath' then
      v_buff_bonus := least(9, greatest(6, round((6 + v_con * 0.05)::numeric)::integer));
      v_applied_buff_key := 'con'; v_apply_sta_aura := true;
      v_assist := round((60 * v_skill_level_scale * v_skill_power_mult)::numeric)::integer;
      v_gold_gain := 12; v_gold := v_gold + v_gold_gain;
    when 'impact_chord' then
      v_raw_dmg := greatest(1, round(((14 + v_con * 0.95 + v_per * 0.7) * v_hybrid_mult * v_skill_level_scale * v_skill_power_mult * v_exhaust_mult * v_vuln_mult * v_crit_mult)::numeric)::integer);
      v_stam_mult := v_stam_mult * 0.55;
    when 'discipline_march' then
      v_guard := 3;
    when 'rallying_hymn' then
      v_group_heal := least(250, greatest(1, round(((18 + v_con * 0.95) * v_healer_heal_mult * v_skill_power_mult)::numeric)::integer));
      v_healed_hp := least(v_profile.max_hp - v_hp, v_group_heal); v_hp := v_hp + v_healed_hp;
      v_gold_gain := least(30, round((8 + v_per * 0.25)::numeric)::integer); v_gold := v_gold + v_gold_gain;
      v_assist := round(((55 + v_con * 0.55) * v_skill_level_scale * v_skill_power_mult * v_spec_assist_mult)::numeric)::integer;
      v_drop_roll := public.internal_drop_chance(v_per, (v_deck->>'dropChancePct')::numeric) * 0.5;
      if random()::numeric <= v_drop_roll then
        if random() < 0.5 then v_drop_label := 'Ovo'; v_stable := jsonb_set(v_stable, '{eggs}', to_jsonb(coalesce((v_stable->>'eggs')::integer, 0) + 1), true);
        else v_drop_label := 'Poção de Chocar'; v_stable := jsonb_set(v_stable, '{potions}', to_jsonb(coalesce((v_stable->>'potions')::integer, 0) + 1), true); end if;
      end if;
    when 'victory_symphony' then
      v_buff_bonus := least(9, greatest(6, round((6 + (v_con + v_per) * 0.03)::numeric)::integer));
      v_applied_buff_key := 'con'; v_applied_buff_key2 := 'per';
      v_already_vuln := v_boss_vuln; v_applied_vuln := true;
      v_assist := round((65 * v_skill_level_scale * v_skill_power_mult * v_spec_assist_mult)::numeric)::integer;
      v_gold_gain := 12; v_gold := v_gold + v_gold_gain;

    -- TIER 2 — BATEDOR
    when 'shadow_cut' then
      v_raw_dmg := greatest(1, round(((16 + v_per * 1.45 + v_str * 0.35) * v_skill_level_scale * v_skill_power_mult * v_exhaust_mult * v_vuln_mult * v_crit_mult)::numeric)::integer);
      v_dodge_chance := 0.60;
    when 'cloak_of_shadows' then
      v_shadow := 3;
    when 'poisoned_blade' then
      v_raw_dmg := greatest(1, round(((15 + v_per * 1.25) * v_skill_level_scale * v_skill_power_mult * v_exhaust_mult * v_vuln_mult * v_crit_mult)::numeric)::integer);
      if v_effort_charges >= 2 then
        v_effort_charges := v_effort_charges - 2;
        v_metrics := jsonb_set(v_metrics, '{effortCharges}', to_jsonb(v_effort_charges), true);
      else
        v_dmg_profile := '{"physical":1.0}'::jsonb;
      end if;
      v_apply_blind := 25;
      v_gold_gain := 12; v_gold := v_gold + v_gold_gain;
      v_assist := round((45 * v_skill_level_scale * v_skill_power_mult)::numeric)::integer;
    when 'shadow_signal' then
      v_buff_bonus := greatest(10, round((v_per * 0.18)::numeric)::integer);
      v_applied_buff_key := 'per';
      v_extra_buff_tag := 'shadowDodge';
      v_assist := round((55 * v_skill_level_scale * v_skill_power_mult)::numeric)::integer;
      v_gold_gain := 15; v_gold := v_gold + v_gold_gain;
    when 'piercing_shot' then
      v_raw_dmg := greatest(1, round(((15 + v_per * 1.25 + v_str * 0.65) * v_hybrid_mult * v_skill_level_scale * v_skill_power_mult * v_exhaust_mult * v_vuln_mult * v_crit_mult)::numeric)::integer);
      v_armor_pen := 0.25; v_stam_mult := v_stam_mult * 0.7;
    when 'hunters_focus' then
      v_shadow := greatest(v_shadow, 2);
    when 'shieldbreaker_arrow' then
      v_raw_dmg := greatest(1, round(((12 + v_per * 0.9 + v_str * 0.45) * v_hybrid_mult * v_skill_level_scale * v_skill_power_mult * v_exhaust_mult * v_vuln_mult * v_crit_mult)::numeric)::integer);
      v_apply_arm_shred := 35;
      v_gold_gain := 15; v_gold := v_gold + v_gold_gain;
      v_assist := round((55 * v_skill_level_scale * v_skill_power_mult)::numeric)::integer;
    when 'target_locked' then
      v_buff_bonus := least(9, greatest(6, round((6 + (v_per + v_str) * 0.03)::numeric)::integer));
      v_applied_buff_key := 'per'; v_applied_buff_key2 := 'str';
      v_already_vuln := v_boss_vuln; v_applied_vuln := true;
      v_assist := round((60 * v_skill_level_scale * v_skill_power_mult)::numeric)::integer;
      v_gold_gain := 15; v_gold := v_gold + v_gold_gain;
    when 'mamonite_strike' then
      v_raw_dmg := greatest(1, round(((12 + v_per * 1.25 + v_str * 0.25) * 1.38 * v_skill_level_scale * v_skill_power_mult * v_exhaust_mult * v_vuln_mult * v_crit_mult)::numeric)::integer);
      v_dodge_chance := 0.38;
    when 'smugglers_route' then
      v_shadow := 3;
    when 'legendary_loot' then
      v_loot_lv_mult := 1.0 + least(0.65::numeric, greatest(0, v_profile.level - 1)::numeric * 0.015);
      v_gold_gain := least(90, greatest(1, round(((18 + v_per * 0.85) * v_loot_lv_mult * v_skill_power_mult * v_exhaust_mult)::numeric)::integer));
      v_gold := v_gold + v_gold_gain;
      v_assist := round((30 * v_skill_level_scale * v_skill_power_mult)::numeric)::integer;
      v_drop_roll := public.internal_drop_chance(v_per, (v_deck->>'dropChancePct')::numeric);
      if random()::numeric <= v_drop_roll then
        if random() < 0.5 then v_drop_label := 'Ovo'; v_stable := jsonb_set(v_stable, '{eggs}', to_jsonb(coalesce((v_stable->>'eggs')::integer, 0) + 1), true);
        else v_drop_label := 'Poção de Chocar'; v_stable := jsonb_set(v_stable, '{potions}', to_jsonb(coalesce((v_stable->>'potions')::integer, 0) + 1), true); end if;
      end if;
      if random() < 0.25 then
        v_frags_gained := 2;
        v_metrics := jsonb_set(v_metrics, '{fragments}', to_jsonb(coalesce((v_metrics->>'fragments')::integer, 0) + 2), true);
      end if;
    when 'shared_treasure' then
      v_buff_bonus := greatest(10, round((v_per * 0.18)::numeric)::integer);
      v_applied_buff_key := 'per';
      v_extra_buff_tag := 'sharedTreasureGold';
      v_assist := round((55 * v_skill_level_scale * v_skill_power_mult)::numeric)::integer;
      v_gold_gain := 15; v_gold := v_gold + v_gold_gain;

    -- TIER 2 — NOVIÇO ARCANO
    when 'arcane_lance' then
      v_raw_dmg := greatest(1, round(((17 + v_int * 1.5 + v_per * 0.2) * 1.10 * v_skill_level_scale * v_skill_power_mult * (case when v_has_overcharge then 1.0 + greatest(0.45::numeric, v_overcharge_val / 100.0) else 1.0 end) * v_exhaust_mult * v_vuln_mult * v_crit_mult)::numeric)::integer);
      v_stam_mult := v_stam_mult * 0.9;
    when 'supreme_overcharge' then
      select coalesce(jsonb_agg(elem), '[]'::jsonb) into v_status_effects from jsonb_array_elements(v_status_effects) elem where elem->>'id' <> 'arcane_overcharge';
      v_status_effects := v_status_effects || jsonb_build_array(jsonb_build_object('id', 'arcane_overcharge', 'stacks', 1, 'value', least(60, public.internal_arcane_overcharge_pct(v_int) + 10), 'expiresOn', 'consumed'));
      v_metrics := jsonb_set(v_metrics, '{statusEffects}', v_status_effects, true);
    when 'ethereal_collapse' then
      v_raw_dmg := greatest(1, round(((16 + v_int * 1.35) * 1.10 * v_skill_level_scale * v_skill_power_mult * v_exhaust_mult * v_vuln_mult * v_crit_mult)::numeric)::integer);
      if v_effort_charges >= 2 then
        v_effort_charges := v_effort_charges - 2;
        v_metrics := jsonb_set(v_metrics, '{effortCharges}', to_jsonb(v_effort_charges), true);
      else
        v_dmg_profile := '{"magic":1.0}'::jsonb;
      end if;
      v_apply_mr_shred := 35;
      v_assist := round((50 * v_skill_level_scale * v_skill_power_mult)::numeric)::integer;
    when 'power_trance' then
      -- C7: aplica efeito próprio power_trance (+15% dano mágico e +10% crit) em vez de v_shadow
      select coalesce(jsonb_agg(elem), '[]'::jsonb) into v_status_effects from jsonb_array_elements(v_status_effects) elem where elem->>'id' <> 'power_trance';
      v_status_effects := v_status_effects || jsonb_build_array(jsonb_build_object('id', 'power_trance', 'stacks', 3, 'expiresOn', 'consumed'));
      v_metrics := jsonb_set(v_metrics, '{statusEffects}', v_status_effects, true);
    when 'elemental_storm' then
      v_raw_dmg := greatest(1, round(((16 + v_int * 1.35 + v_per * 0.2) * v_skill_level_scale * v_skill_power_mult * v_exhaust_mult * v_vuln_mult * v_crit_mult)::numeric)::integer);
      v_stam_mult := v_stam_mult * 0.85;
    when 'elemental_attunement' then
      -- C7: aplica boss_blinded apenas ao concluir estudo (via flag 'blind': 30)
      select coalesce(jsonb_agg(elem), '[]'::jsonb) into v_status_effects from jsonb_array_elements(v_status_effects) elem where elem->>'id' <> 'arcane_overcharge';
      v_status_effects := v_status_effects || jsonb_build_array(jsonb_build_object('id', 'arcane_overcharge', 'stacks', 1, 'value', 30, 'blind', 30, 'expiresOn', 'consumed'));
      v_metrics := jsonb_set(v_metrics, '{statusEffects}', v_status_effects, true);
      v_assist := round((45 * v_skill_level_scale * v_skill_power_mult * v_spec_assist_mult)::numeric)::integer;
    when 'thunder_chains' then
      v_apply_paralyze := true;
      v_group_mana := 10;
      v_assist := round(((65 + v_int * 0.4) * v_skill_level_scale * v_skill_power_mult * v_spec_assist_mult)::numeric)::integer;
      v_gold_gain := 10; v_gold := v_gold + v_gold_gain;
    when 'frost_plague' then
      v_applied_weak := true; v_apply_mr_shred := 35;
      v_assist := round((65 * v_skill_level_scale * v_skill_power_mult * v_spec_assist_mult)::numeric)::integer;
      v_gold_gain := 12; v_gold := v_gold + v_gold_gain;
    when 'arcane_thunder_strike' then
      v_raw_dmg := greatest(1, round(((16 + v_int * 1.05 + v_str * 0.75) * v_hybrid_mult * v_skill_level_scale * v_skill_power_mult * v_exhaust_mult * v_vuln_mult * v_crit_mult)::numeric)::integer);
      v_stam_mult := v_stam_mult * 0.75;
    when 'battle_enchantment' then
      v_guard := 3;
      v_status_effects := v_status_effects || jsonb_build_array(jsonb_build_object('id', 'battle_enchantment', 'stacks', 1, 'expiresOn', 'consumed'));
      v_metrics := jsonb_set(v_metrics, '{statusEffects}', v_status_effects, true);
    when 'war_siphon' then
      v_raw_dmg := greatest(1, round(((14 + v_int * 0.9 + v_str * 0.65) * v_hybrid_mult * v_skill_level_scale * v_skill_power_mult * v_exhaust_mult * v_vuln_mult * v_crit_mult)::numeric)::integer);
      v_war_siphon_heal := true;
      v_assist := round((40 * v_skill_level_scale * v_skill_power_mult)::numeric)::integer;
    when 'battle_rupture' then
      v_apply_arm_shred := 20; v_apply_mr_shred := 20;
      v_assist := round((60 * v_skill_level_scale * v_skill_power_mult)::numeric)::integer;
      v_gold_gain := 12; v_gold := v_gold + v_gold_gain;
  end case;

  -- Aplica Buffs de Grupo
  if v_applied_buff_key is not null then
    v_next_buff_val := least(25, coalesce((v_buffs->>v_applied_buff_key)::integer, 0) + v_buff_bonus);
    v_applied_buff_amt := v_next_buff_val - coalesce((v_buffs->>v_applied_buff_key)::integer, 0);
    v_any_can_buff := v_applied_buff_amt > 0;
    if v_applied_buff_key2 is not null then
      v_next_buff_val2 := least(25, coalesce((v_buffs->>v_applied_buff_key2)::integer, 0) + v_buff_bonus);
      v_applied_buff_amt2 := v_next_buff_val2 - coalesce((v_buffs->>v_applied_buff_key2)::integer, 0);
      v_any_can_buff := v_any_can_buff or (v_applied_buff_amt2 > 0);
    end if;
    if not v_any_can_buff and v_party.id is not null then
      select exists (
        select 1 from public.profiles
        where party_id = v_party.id and id <> v_uid
          and (coalesce((buffs->>v_applied_buff_key)::integer, 0) < 25
               or (v_applied_buff_key2 is not null and coalesce((buffs->>v_applied_buff_key2)::integer, 0) < 25))
      ) into v_any_can_buff;
    end if;
    if not v_any_can_buff and not v_applied_vuln and not v_apply_sta_aura and v_group_mana = 0 and v_extra_buff_tag is null then
      raise exception 'BUFF_MAXED';
    end if;
    v_buffs := jsonb_set(v_buffs, ARRAY[v_applied_buff_key], to_jsonb(v_next_buff_val), true);
    if v_applied_buff_key2 is not null then
      v_buffs := jsonb_set(v_buffs, ARRAY[v_applied_buff_key2], to_jsonb(v_next_buff_val2), true);
    end if;
    if v_extra_buff_tag is not null then
      v_metrics := jsonb_set(v_metrics, array['partyBuffExtras', v_extra_buff_tag], '1'::jsonb, true);
    end if;
    if v_applied_buff_amt <= 0 then v_applied_buff_amt := v_buff_bonus; end if;
  end if;

  -- Aplica Dano (ARM / RM / Dano Verdadeiro) & Contra-ataque
  if v_raw_dmg > 0 then
    v_raw_dmg := round((v_raw_dmg * v_extra_skill_mult)::numeric)::integer;
    if public.internal_can_trigger_pet_passive(v_metrics, v_stable, 'Dragon-Hydra', 2, v_today_key) then
      v_raw_dmg := round((v_raw_dmg * (1.0875 + v_pet_lv * 0.0125))::numeric)::integer;
      v_rec := public.internal_record_pet_passive_use(v_metrics, v_stable, 'Dragon-Hydra', v_today_key);
      v_metrics := v_rec->'metrics'; v_stable := v_rec->'stable';
      v_passive_label := coalesce(v_passive_label, 'Fúria da Hidra');
    end if;

    v_boss_dmg := public.internal_apply_damage_profile(v_raw_dmg, v_dmg_profile, v_boss_arm, v_boss_rm, v_party_effects, v_armor_pen);
    v_boss_dmg := greatest(1, round((v_boss_dmg * (1.0 + ((v_deck->>'skillDamagePct')::numeric + (v_deck->>'bossDamagePct')::numeric) / 100.0))::numeric)::integer);
    v_shadow := greatest(0, v_shadow - 1);
    v_crit_guar := false;
    if v_has_overcharge then
      select coalesce(jsonb_agg(elem), '[]'::jsonb) into v_status_effects from jsonb_array_elements(v_status_effects) elem where elem->>'id' <> 'arcane_overcharge';
      v_metrics := jsonb_set(v_metrics, '{statusEffects}', v_status_effects, true);
    end if;

    -- Decrementar power_trance / consumir post_dodge / personal_boss_vuln / pet_next_sta_half
    select coalesce(jsonb_agg(
      case when (elem->>'id') = 'power_trance' and coalesce((elem->>'stacks')::integer, 0) > 1
        then jsonb_set(elem, '{stacks}', to_jsonb(coalesce((elem->>'stacks')::integer, 1) - 1), true)
        else elem end
    ), '[]'::jsonb) into v_status_effects
    from jsonb_array_elements(v_status_effects) elem
    where not ((elem->>'id') = 'power_trance' and coalesce((elem->>'stacks')::integer, 0) <= 1)
      and (elem->>'id') not in ('post_dodge_bonus', 'personal_boss_vuln', 'pet_next_sta_half');
    v_metrics := jsonb_set(v_metrics, '{statusEffects}', v_status_effects, true);

    v_dodge_chance := least(0.85, v_dodge_chance
      + (case when v_profile.hero_class = 'assassin' then 0.15 else 0.0 end)
      + (case when coalesce((v_metrics->'partyBuffExtras'->>'shadowDodge')::numeric, 0) > 0 then 0.10 else 0.0 end));

    if v_dodge_chance > 0 and random()::numeric < v_dodge_chance then
      v_dodged := true;
      if v_profile.hero_class = 'assassin' then
        v_status_effects := v_status_effects || jsonb_build_array(jsonb_build_object('id', 'post_dodge_bonus', 'stacks', 1, 'expiresOn', 'consumed'));
        v_metrics := jsonb_set(v_metrics, '{statusEffects}', v_status_effects, true);
      end if;
    elsif v_skill.kind = 'damage' then
      v_stam_loss := public.internal_compute_stamina_loss(
        v_boss_attack, v_boss_stage, v_con, v_profile.hero_class,
        v_boss_weak, v_guard, v_shadow, v_stam_mult,
        greatest(0.7::numeric, 1.0 - (v_deck->>'staminaMitigationPct')::numeric / 100.0),
        v_party_effects
      );
      if v_paralyzed_before and v_party.id is not null then
        perform public.internal_consume_boss_paralyze(v_party.id);
      end if;
      if v_stam_loss > 0 and v_profile.hero_class = 'berserker' then
        v_fury_stacks := least(3, v_fury_stacks + 1);
        v_metrics := jsonb_set(v_metrics, '{furyStacks}', to_jsonb(v_fury_stacks), true);
      end if;
      if v_stam_loss > 0 and public.internal_can_trigger_pet_passive(v_metrics, v_stable, 'Bear-Veteran', 2, v_today_key) then
        v_absorb := 8 + v_pet_lv * 2;
        v_stam_loss := greatest(0, v_stam_loss - v_absorb);
        v_rec := public.internal_record_pet_passive_use(v_metrics, v_stable, 'Bear-Veteran', v_today_key);
        v_metrics := v_rec->'metrics'; v_stable := v_rec->'stable';
        v_passive_label := coalesce(v_passive_label, 'Pele de Ferro');
      end if;
      if v_stam_loss > 0 and public.internal_can_trigger_pet_passive(v_metrics, v_stable, 'Cactus-Veteran', 2, v_today_key) then
        v_thorns_dmg := round((v_stam_loss * (1.25 + v_pet_lv * 0.25))::numeric)::integer;
        v_boss_dmg := v_boss_dmg + v_thorns_dmg;
        v_rec := public.internal_record_pet_passive_use(v_metrics, v_stable, 'Cactus-Veteran', v_today_key);
        v_metrics := v_rec->'metrics'; v_stable := v_rec->'stable';
        v_passive_label := coalesce(v_passive_label, 'Espinhos de Contra-Ataque');
      end if;
      v_hp := greatest(0, v_hp - v_stam_loss);
      if v_hp < (v_profile.max_hp * 0.30) and public.internal_can_trigger_pet_passive(v_metrics, v_stable, 'Phoenix-Base', 1, v_today_key) then
        v_hp := least(v_profile.max_hp, v_hp + greatest(15, round((v_profile.max_hp * (0.2125 + v_pet_lv * 0.0375))::numeric)::integer));
        v_rec := public.internal_record_pet_passive_use(v_metrics, v_stable, 'Phoenix-Base', v_today_key);
        v_metrics := v_rec->'metrics'; v_stable := v_rec->'stable';
        v_passive_label := coalesce(v_passive_label, 'Renascimento');
      end if;
    end if;

    -- M3: war_siphon cura após o contra-ataque
    if v_war_siphon_heal then
      v_healed_hp := least(v_profile.max_hp - v_hp, greatest(8, round((v_profile.max_hp * 0.12)::numeric)::integer));
      v_hp := v_hp + v_healed_hp;
    end if;
  end if;

  if v_stam_loss > 0 then v_guard := greatest(0, v_guard - 1); end if;
  if v_assist > 0 and coalesce((v_deck->>'assistPct')::numeric, 0) > 0 then
    v_assist := round((v_assist * (1.0 + (v_deck->>'assistPct')::numeric / 100.0))::numeric)::integer;
  end if;

  -- Avança objetivos de Provação da Classe
  if v_family = 'warrior' then
    v_metrics := public.internal_advance_class_trial(v_metrics, 'warrior_skills', 1);
    if p_skill_id in ('heavy_slash', 'sure_strike') then v_metrics := public.internal_advance_class_trial(v_metrics, 'warrior_dps_skills', 1); end if;
    if p_skill_id in ('guard_break', 'war_cry') then v_metrics := public.internal_advance_class_trial(v_metrics, 'warrior_group_skills', 1); end if;
  elsif v_family = 'healer' then
    v_metrics := public.internal_advance_class_trial(v_metrics, 'healer_skills', 1);
    if p_skill_id = 'shield_bash' then v_metrics := public.internal_advance_class_trial(v_metrics, 'shield_bash_casts', 1); end if;
    if p_skill_id = 'guild_bastion' then v_metrics := public.internal_advance_class_trial(v_metrics, 'guild_bastion_casts', 1); end if;
  elsif v_family = 'rogue' then
    if p_skill_id = 'agile_dash' then v_metrics := public.internal_advance_class_trial(v_metrics, 'agile_dash_casts', 1); end if;
    if p_skill_id = 'mark_prey' then v_metrics := public.internal_advance_class_trial(v_metrics, 'mark_prey_casts', 1); end if;
    if p_skill_id = 'opportunist_loot' then v_metrics := public.internal_advance_class_trial(v_metrics, 'pilfer_casts', 1); end if;
  elsif v_family = 'wizard' then
    v_metrics := public.internal_advance_class_trial(v_metrics, 'wizard_skills', 1);
  end if;
  if v_gold_gain > 0 then
    v_metrics := public.internal_advance_class_trial(v_metrics, 'gold_earned', v_gold_gain);
    v_metrics := jsonb_set(v_metrics, '{totalGoldEarned}', to_jsonb(coalesce((v_metrics->>'totalGoldEarned')::integer, 0) + v_gold_gain), true);
  end if;

  if v_daily_limit is not null then
    v_counts := jsonb_set(v_counts, ARRAY[p_skill_id], to_jsonb(v_used + 1), true);
    v_metrics := jsonb_set(v_metrics, '{dailySkillCasts}', jsonb_build_object('dayKey', v_today_key, 'counts', v_counts), true);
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

  -- A11: Recalcular max_hp do conjurador caso o buff tenha alterado CON
  v_attrs := public.internal_total_attributes(v_profile.hero_class, v_profile.equipped, v_profile.allocated_stats, v_buffs, v_metrics, v_stable);
  update public.profiles
  set hp = least(v_hp, public.internal_expected_max_hp(v_profile.level, (v_attrs->>'con')::integer)),
      max_hp = public.internal_expected_max_hp(v_profile.level, (v_attrs->>'con')::integer),
      mp = v_mp,
      gold = v_gold,
      buffs = v_buffs,
      stable = v_stable,
      metrics = v_metrics
  where id = v_uid
  returning * into v_profile;

  if v_party.id is not null then
    v_new_party_effects := v_party_effects;
    if v_apply_arm_shred > 0 then
      select coalesce(max((e->>'value')::integer), 0) into v_cur_val from jsonb_array_elements(v_new_party_effects) e where e->>'id' = 'armor_shred';
      if v_apply_arm_shred > v_cur_val then
        select coalesce(jsonb_agg(e), '[]'::jsonb) into v_new_party_effects from jsonb_array_elements(v_new_party_effects) e where e->>'id' <> 'armor_shred';
        v_new_party_effects := v_new_party_effects || jsonb_build_array(jsonb_build_object('id', 'armor_shred', 'value', v_apply_arm_shred, 'expiresOn', 'boss_change'));
      end if;
    end if;
    if v_apply_mr_shred > 0 then
      select coalesce(max((e->>'value')::integer), 0) into v_cur_val from jsonb_array_elements(v_new_party_effects) e where e->>'id' = 'mr_shred';
      if v_apply_mr_shred > v_cur_val then
        select coalesce(jsonb_agg(e), '[]'::jsonb) into v_new_party_effects from jsonb_array_elements(v_new_party_effects) e where e->>'id' <> 'mr_shred';
        v_new_party_effects := v_new_party_effects || jsonb_build_array(jsonb_build_object('id', 'mr_shred', 'value', v_apply_mr_shred, 'expiresOn', 'boss_change'));
      end if;
    end if;
    if v_apply_blind > 0 then
      select coalesce(max((e->>'value')::integer), 0) into v_cur_val from jsonb_array_elements(v_new_party_effects) e where e->>'id' = 'boss_blinded';
      if v_apply_blind > v_cur_val then
        select coalesce(jsonb_agg(e), '[]'::jsonb) into v_new_party_effects from jsonb_array_elements(v_new_party_effects) e where e->>'id' <> 'boss_blinded';
        v_new_party_effects := v_new_party_effects || jsonb_build_array(jsonb_build_object('id', 'boss_blinded', 'value', v_apply_blind, 'expiresOn', 'boss_change'));
      end if;
    end if;
    if v_apply_paralyze then
      select coalesce(jsonb_agg(e), '[]'::jsonb) into v_new_party_effects from jsonb_array_elements(v_new_party_effects) e where e->>'id' <> 'boss_paralyzed';
      v_new_party_effects := v_new_party_effects || jsonb_build_array(jsonb_build_object('id', 'boss_paralyzed', 'stacks', 3, 'expiresOn', 'consumed'));
    end if;
    if v_apply_sta_aura then
      select exists(select 1 from jsonb_array_elements(v_new_party_effects) e where e->>'id' = 'party_sta_aura') into v_has_effect;
      if not v_has_effect then
        v_new_party_effects := v_new_party_effects || jsonb_build_array(jsonb_build_object('id', 'party_sta_aura', 'value', 15, 'expiresOn', 'boss_change'));
      end if;
    end if;

    if v_new_party_effects is distinct from v_party_effects or (v_applied_vuln and not v_already_vuln) or v_applied_weak then
      update public.parties
      set
        status_effects = v_new_party_effects,
        boss_vulnerable = boss_vulnerable or (v_applied_vuln and not v_already_vuln),
        boss_weakened = boss_weakened or v_applied_weak
      where id = v_party.id
      returning * into v_party;
    end if;

    if v_group_heal > 0 then
      update public.profiles
      set hp = least(max_hp, hp + v_group_heal + (case when hp < (max_hp * 0.30) then v_rescue_bonus else 0 end))
      where party_id = v_party.id and id <> v_uid;
    end if;

    if v_group_mana > 0 then
      for v_ally in select id, mp, max_mp, metrics from public.profiles where party_id = v_party.id and id <> v_uid for update
      loop
        v_ally_metrics := coalesce(v_ally.metrics, '{}'::jsonb);
        if coalesce(v_ally_metrics->>'dailyAllyMpDayKey', '') = v_today_key then
          v_ally_mp_rec := coalesce((v_ally_metrics->>'dailyAllyMpReceived')::integer, 0);
        else
          v_ally_mp_rec := 0;
        end if;
        v_ally_mp_add := least(v_group_mana, greatest(0, 24 - v_ally_mp_rec));
        if v_ally_mp_add > 0 then
          v_ally_metrics := jsonb_set(v_ally_metrics, '{dailyAllyMpReceived}', to_jsonb(v_ally_mp_rec + v_ally_mp_add), true);
          v_ally_metrics := jsonb_set(v_ally_metrics, '{dailyAllyMpDayKey}', to_jsonb(v_today_key), true);
          update public.profiles set mp = least(v_ally.max_mp, v_ally.mp + v_ally_mp_add), metrics = v_ally_metrics where id = v_ally.id;
        end if;
      end loop;
    end if;

    if v_applied_buff_key is not null then
      for v_ally in select * from public.profiles where party_id = v_party.id and id <> v_uid for update
      loop
        v_ally_buffs := jsonb_set(
          case when v_applied_buff_key2 is not null then
            jsonb_set(coalesce(v_ally.buffs, '{"str":0,"int":0,"con":0,"per":0}'::jsonb), ARRAY[v_applied_buff_key2], to_jsonb(least(25, coalesce((v_ally.buffs->>v_applied_buff_key2)::integer, 0) + v_buff_bonus)), true)
          else coalesce(v_ally.buffs, '{"str":0,"int":0,"con":0,"per":0}'::jsonb) end,
          ARRAY[v_applied_buff_key],
          to_jsonb(least(25, coalesce((v_ally.buffs->>v_applied_buff_key)::integer, 0) + v_buff_bonus)),
          true
        );
        v_ally_metrics := coalesce(v_ally.metrics, '{}'::jsonb);
        if v_extra_buff_tag is not null then
          v_ally_metrics := jsonb_set(v_ally_metrics, array['partyBuffExtras', v_extra_buff_tag], '1'::jsonb, true);
        end if;
        v_ally_attrs := public.internal_total_attributes(v_ally.hero_class, v_ally.equipped, v_ally.allocated_stats, v_ally_buffs, v_ally_metrics, v_ally.stable);
        v_ally_max_hp := public.internal_expected_max_hp(v_ally.level, (v_ally_attrs->>'con')::integer);
        update public.profiles
        set buffs = v_ally_buffs,
            metrics = v_ally_metrics,
            max_hp = v_ally_max_hp,
            hp = least(v_ally.hp, v_ally_max_hp)
        where id = v_ally.id;
      end loop;
    end if;

    v_log_msg := '✨ ' || v_profile.username || ' usou ' || v_skill_name || '.';
    if v_group_heal > 0 then
      v_log_msg := '🤝 ' || v_profile.username || ' lançou ' || v_skill_name || ' (+' || v_group_heal || ' STA para toda a KTZ)!';
    elsif v_group_mana > 0 and v_applied_buff_key is null and not v_apply_paralyze then
      v_log_msg := '🤝 ' || v_profile.username || ' lançou ' || v_skill_name || ' (+' || v_group_mana || ' MP para os aliados)!';
    elsif v_applied_buff_key is not null then
      -- A12: incluir v_applied_buff_key2 no log de buffs duplos
      v_log_msg := '🤝 ' || v_profile.username || ' lançou ' || v_skill_name || ' (+' || v_applied_buff_amt || ' ' || upper(v_applied_buff_key) ||
                   case when v_applied_buff_key2 is not null then ' / +' || v_applied_buff_amt2 || ' ' || upper(v_applied_buff_key2) else '' end ||
                   ' para toda a KTZ)!';
    elsif v_apply_paralyze then
      v_log_msg := '⚡ ' || v_profile.username || ' lançou ' || v_skill_name || ' (Boss Paralisado por 3 ações + ' || v_group_mana || ' MP)!';
    elsif v_apply_arm_shred > 0 or v_apply_mr_shred > 0 then
      v_log_msg := '💥 ' || v_profile.username || ' lançou ' || v_skill_name || ' (Defesas do Boss quebradas)!';
    elsif v_applied_vuln and not v_already_vuln then
      v_log_msg := '🤝 ' || v_profile.username || ' usou ' || v_skill_name || ' (Boss Vulnerável: +20% dano)!';
    elsif v_applied_weak then
      v_log_msg := '🤝 ' || v_profile.username || ' lançou ' || v_skill_name || ' (Boss Enfraquecido: -25% ataque)!';
    end if;

    insert into public.party_messages (party_id, user_id, username, kind, content)
    values (v_party.id, v_uid, 'Sistema', 'system', v_log_msg);

    if v_drop_label is not null then
      insert into public.party_messages (party_id, user_id, username, kind, content)
      values (v_party.id, v_uid, 'Sistema', 'system', '🎁 ' || v_profile.username || ' encontrou ' || v_drop_label || ' usando ' || v_skill_name || '!');
    end if;
    if v_frags_gained > 0 then
      insert into public.party_messages (party_id, user_id, username, kind, content)
      values (v_party.id, v_uid, 'Sistema', 'system', '💎 ' || v_profile.username || ' encontrou +' || v_frags_gained || ' Fragmentos usando ' || v_skill_name || '!');
    end if;

    if v_boss_dmg > 0 or v_assist > 0 then
      v_boss_res := public.internal_apply_boss_damage(v_party.id, v_uid, v_profile.username, v_boss_dmg, v_assist, v_skill_name);
      if coalesce((v_boss_res->>'defeated')::boolean, false) then
        select array_agg(val::uuid) into v_defeated_ids from jsonb_array_elements_text(v_boss_res->'defeatIds') val;
        v_claim_res := public.internal_claim_boss_defeats_for_user(v_uid, v_defeated_ids, true);
      end if;
      select * into v_profile from public.profiles where id = v_uid;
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
      'fragmentsGained', v_frags_gained,
      'staminaLost', v_stam_loss,
      'dodged', v_dodged,
      'groupHealAmount', v_group_heal,
      'groupManaAmount', v_group_mana,
      'groupBuffStat', v_applied_buff_key,
      'groupBuffStat2', v_applied_buff_key2,
      'groupBuffAmount', v_applied_buff_amt,
      'appliedBossVulnerable', (v_applied_vuln and not v_already_vuln),
      'appliedBossWeakened', v_applied_weak,
      'dropLabel', v_drop_label,
      'petPassiveLabel', v_passive_label,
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
