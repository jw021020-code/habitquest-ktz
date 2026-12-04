-- =============================================================================
-- HabitQuest KTZ v3.3.2 — Recalibração de Recompensas de Boss & Relatório no Chat
-- =============================================================================
-- 1. Nova curva de Ouro/XP base em internal_progressive_boss
-- 2. Novos limiares de contribuição (0% / 5% / 12% / 20% + Top 1 MVP), XP escalado por nível,
--    Fragmentos de Forja, Bond XP de Mascotes, Drops de Equipamento e STA/MP por faixa
-- 3. Marcos de fase (75%/50%/25%) com +30 GP, +15% STA, +5 MP e +10 Fragmentos
-- 4. Relatório completo no chat da KTZ ao derrotar um Boss (MVP, lista de participação, Golpe Final)
-- 5. Atualização imediata do Boss #27 ativo e min_client_info = 'habitquest-ktz/3.3.2'
-- =============================================================================

create or replace function public.internal_progressive_boss(
  p_stage integer,
  p_active_members integer default 5
)
returns table(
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
  reward_gold := round(((220.0 + v_safe_stage * 4.0) * (1.0 + 0.35 * v_cycle))::numeric)::integer;
  reward_xp := round(((320.0 + v_safe_stage * 5.0) * (1.0 + 0.30 * v_cycle))::numeric)::integer;
  drop_count := greatest(2, v_base.drop_count + 1);
  physical_armor := v_def.physical_armor;
  magic_resist := v_def.magic_resist;
  return next;
end;
$$;

revoke all on function public.internal_progressive_boss(integer, integer) from public, anon, authenticated;

create or replace function public.internal_boss_contrib_reward_v2(
  p_dmg integer,
  p_max_hp integer,
  p_base_xp integer,
  p_base_gold integer,
  p_assist integer,
  p_player_level integer default 1,
  p_is_top_mvp boolean default false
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
  v_scaled_xp integer := greatest(1, round((p_base_xp * public.internal_level_scale(greatest(1, coalesce(p_player_level, 1))))::numeric)::integer);
begin
  if v_total <= 0 then
    return jsonb_build_object(
      'tierId', 'absent', 'badge', '😴 Ausente', 'damagePct', 0,
      'xp', 0, 'gold', 0, 'drops', 0, 'fragments', 0, 'bondXp', 0,
      'staRestorePct', 0, 'mpRestoreBase', 0, 'equipMode', 'none'
    );
  elsif coalesce(p_is_top_mvp, false) or v_pct >= 20 then
    return jsonb_build_object(
      'tierId', 'mvp', 'badge', '👑 MVP', 'damagePct', v_pct,
      'xp', greatest(1, round((v_scaled_xp * 1.65)::numeric)::integer),
      'gold', greatest(1, round((p_base_gold * 1.85)::numeric)::integer),
      'drops', 4, 'fragments', 100, 'bondXp', 220,
      'staRestorePct', 60, 'mpRestoreBase', 20, 'equipMode', 'mvp'
    );
  elsif v_pct >= 12 then
    return jsonb_build_object(
      'tierId', 'vanguard', 'badge', '🥇 Vanguarda', 'damagePct', v_pct,
      'xp', greatest(1, round((v_scaled_xp * 1.35)::numeric)::integer),
      'gold', greatest(1, round((p_base_gold * 1.45)::numeric)::integer),
      'drops', 3, 'fragments', 60, 'bondXp', 140,
      'staRestorePct', 45, 'mpRestoreBase', 16, 'equipMode', 'vanguard'
    );
  elsif v_pct >= 5 then
    return jsonb_build_object(
      'tierId', 'frontline', 'badge', '🥈 Linha de Frente', 'damagePct', v_pct,
      'xp', greatest(1, round((v_scaled_xp * 1.10)::numeric)::integer),
      'gold', greatest(1, round((p_base_gold * 1.10)::numeric)::integer),
      'drops', 2, 'fragments', 35, 'bondXp', 80,
      'staRestorePct', 35, 'mpRestoreBase', 12, 'equipMode', 'frontline'
    );
  else
    return jsonb_build_object(
      'tierId', 'support', 'badge', '🥉 Apoio', 'damagePct', v_pct,
      'xp', greatest(1, round((v_scaled_xp * 0.85)::numeric)::integer),
      'gold', greatest(1, round((p_base_gold * 0.75)::numeric)::integer),
      'drops', 1, 'fragments', 15, 'bondXp', 40,
      'staRestorePct', 30, 'mpRestoreBase', 10, 'equipMode', 'support'
    );
  end if;
end;
$$;

revoke all on function public.internal_boss_contrib_reward_v2(integer, integer, integer, integer, integer, integer, boolean) from public, anon, authenticated;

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
  v_final numeric;
  v_weights jsonb;
begin
  if p_equip_mode = 'none' then
    return null;
  end if;

  if p_equip_mode = 'mvp' then
    v_final := 1.0;
    v_weights := '{"rare":0,"epic":55,"legendary":45}'::jsonb;
  elsif p_equip_mode = 'vanguard' then
    v_final := 1.0;
    v_weights := '{"rare":0,"epic":75,"legendary":25}'::jsonb;
  elsif p_equip_mode = 'frontline' then
    v_final := 1.0;
    v_weights := '{"rare":55,"epic":40,"legendary":5}'::jsonb;
  else
    v_final := 0.65;
    v_weights := '{"rare":70,"epic":30,"legendary":0}'::jsonb;
  end if;

  if random() > v_final then
    return null;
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
  v_defeated_boss_max_hp integer := 1;
  v_defeated_boss_inst uuid;
  v_next_stage integer;
  v_next_boss record;
  v_new_inst uuid;
  v_iter integer := 0;
  v_active_cnt integer := 5;
  v_new_hp integer;
  v_phases integer[];
  v_phase integer;
  v_phase_rewarded integer;
  v_mvp_name text := null;
  v_mvp_pct numeric := 0;
  v_mvp_dmg integer := 0;
  v_roster_lines text := '';
  v_row record;
  v_row_total integer;
  v_row_pct numeric;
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
          gold = pr.gold + 30,
          hp = least(pr.max_hp, pr.hp + greatest(5, round((pr.max_hp * 0.15)::numeric)::integer)),
          mp = least(pr.max_mp, pr.mp + 5),
          metrics = jsonb_set(
            jsonb_set(
              coalesce(pr.metrics, '{}'::jsonb),
              '{totalGoldEarned}',
              to_jsonb(coalesce((pr.metrics->>'totalGoldEarned')::integer, 0) + 30),
              true
            ),
            '{fragments}',
            to_jsonb(coalesce((pr.metrics->>'fragments')::integer, 0) + 10),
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
          '🔥 Marco de Fase (' || v_phase || '% HP) atingido em ' || v_party.boss_name || '! ' || v_phase_rewarded || ' membro(s) elegível(is) receberam +30 GP, +15% STA, +5 MP e +10 Fragmentos!'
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
      v_defeated_boss_max_hp := greatest(1, v_party.boss_max_hp);
      v_defeated_boss_inst := v_party.boss_instance_id;

      insert into public.party_boss_defeats (
        party_id, boss_instance_id, boss_stage, boss_id, boss_name,
        boss_max_hp, reward_xp, reward_gold, defeated_by, defeated_by_name
      )
      values (
        p_party_id, v_party.boss_instance_id, v_party.boss_stage, v_party.boss_id, v_party.boss_name,
        v_party.boss_max_hp, v_party.reward_xp, v_party.reward_gold, p_user_id, p_username
      )
      returning id into v_defeat_id;

      v_mvp_name := null;
      v_mvp_pct := 0;
      v_mvp_dmg := 0;
      v_roster_lines := '';

      for v_row in
        select
          pr.username,
          bc.damage,
          bc.assist,
          bc.real_habits,
          (bc.damage + least(bc.assist, round((v_defeated_boss_max_hp * 0.5)::numeric)::integer)) as total_pts
        from public.boss_contributions bc
        join public.profiles pr on pr.id = bc.user_id
        where bc.boss_instance_id = v_defeated_boss_inst
          and (bc.damage > 0 or bc.assist > 0 or bc.real_habits > 0)
        order by total_pts desc, bc.damage desc, bc.updated_at asc
      loop
        v_row_total := coalesce(v_row.total_pts, 0);
        v_row_pct := least(100::numeric, round(((v_row_total::numeric / v_defeated_boss_max_hp::numeric) * 1000.0)::numeric) / 10.0);

        if v_mvp_name is null and (v_row.real_habits > 0 or (v_party.boss_stage <= 26 and v_row_total > 0)) then
          v_mvp_name := v_row.username;
          v_mvp_pct := v_row_pct;
          v_mvp_dmg := coalesce(v_row.damage, 0);
        end if;

        v_roster_lines := v_roster_lines ||
          case when v_roster_lines <> '' then E'\n' else '' end ||
          '• ' || v_row.username || ': ' || v_row_pct || '% (' || coalesce(v_row.damage, 0) || ' dano' ||
          case when coalesce(v_row.assist, 0) > 0 then ' · ' || v_row.assist || ' assist.' else '' end ||
          case when v_row.real_habits <= 0 and v_party.boss_stage > 26 then ' · sem hábito real' else '' end ||
          ')';
      end loop;

      v_defeated_ids := array_append(v_defeated_ids, v_defeat_id);
      v_next_stage := v_party.boss_stage + 1;
      v_active_cnt := public.internal_guild_active_count(p_party_id);
      select * into v_next_boss from public.internal_progressive_boss(v_next_stage, v_active_cnt);
      v_new_inst := gen_random_uuid();

      update public.parties
      set
        boss_instance_id = v_new_inst,
        boss_stage = v_next_stage,
        boss_id = v_next_boss.boss_id,
        boss_name = v_next_boss.boss_name,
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

      insert into public.party_messages (party_id, user_id, username, kind, content)
      values (
        p_party_id,
        p_user_id,
        'Sistema',
        'system',
        '🏆 BOSS DERROTADO: ' || v_last_boss_name || '!' || E'\n' ||
        '⚔️ Golpe Final: ' || p_username || E'\n' ||
        case
          when v_mvp_name is not null then '👑 MVP: ' || v_mvp_name || ' — ' || v_mvp_pct || '% (' || v_mvp_dmg || ' dano)' || E'\n'
          else ''
        end ||
        case
          when v_roster_lines <> '' then '📊 Participação:' || E'\n' || v_roster_lines || E'\n'
          else ''
        end ||
        '🧭 Próximo Boss: #' || v_next_stage || ' ' || v_next_boss.boss_name || ' (' || v_next_boss.max_hp || ' HP)'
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
  v_fragments integer;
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
  v_total_fragments integer := 0;
  v_total_bond_xp integer := 0;
  v_counted integer := 0;
  v_gear_labels text[] := ARRAY[]::text[];
  v_last_boss_name text := '';
  v_claimed_cnt integer := 0;
  v_peak_lv integer;
  v_leveled_up boolean := false;
  v_is_eligible boolean;
  v_is_wizard boolean;
  v_top_mvp_uid uuid;
  v_is_top_mvp boolean;
  v_sta_restore integer;
  v_mp_restore integer;
  v_frag_gain integer;
  v_bond_gain integer;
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
  v_fragments := greatest(0, coalesce((v_metrics->>'fragments')::integer, 0));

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
  v_is_wizard := public.internal_class_family(v_profile.hero_class) = 'wizard';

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

    v_top_mvp_uid := null;
    if v_is_eligible then
      select bc.user_id into v_top_mvp_uid
      from public.boss_contributions bc
      where bc.boss_instance_id = v_defeat.boss_instance_id
        and (bc.real_habits > 0 or (v_defeat.boss_stage <= 26 and (bc.damage > 0 or bc.assist > 0)))
      order by
        (bc.damage + least(bc.assist, round((greatest(1, v_defeat.boss_max_hp) * 0.5)::numeric)::integer)) desc,
        bc.damage desc,
        bc.updated_at asc
      limit 1;
    end if;

    v_is_top_mvp := v_is_eligible and (v_top_mvp_uid = p_user_id);

    v_reward := public.internal_boss_contrib_reward_v2(
      v_dmg, v_defeat.boss_max_hp, v_defeat.reward_xp, v_defeat.reward_gold, v_assist, v_cur_level, v_is_top_mvp
    );
    v_attrs := public.internal_total_attributes(v_profile.hero_class, v_profile.equipped, v_profile.allocated_stats, v_cur_buffs, v_metrics, v_stable);

    v_sta_restore := case
      when v_is_eligible then round((v_cur_max_hp * (coalesce((v_reward->>'staRestorePct')::numeric, 0) / 100.0))::numeric)::integer
      else 0
    end;
    v_mp_restore := case
      when v_is_eligible and coalesce((v_reward->>'mpRestoreBase')::integer, 0) > 0
        then (v_reward->>'mpRestoreBase')::integer + (case when v_is_wizard then 4 else 0 end)
      else 0
    end;

    v_res := public.internal_grant_xp_and_resources(
      v_cur_level, v_cur_xp,
      least(v_cur_max_hp, v_cur_hp + v_sta_restore), v_cur_max_hp,
      least(v_cur_max_mp, v_cur_mp + v_mp_restore), v_cur_max_mp,
      v_cur_gold, v_cur_buffs, coalesce((v_attrs->>'int')::integer, 0),
      (v_reward->>'xp')::integer, (v_reward->>'gold')::integer,
      false, false, true,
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
    v_gear := null;
    if (v_reward->>'tierId') <> 'absent' then
      v_frag_gain := coalesce((v_reward->>'fragments')::integer, 0);
      v_bond_gain := coalesce((v_reward->>'bondXp')::integer, 0);

      v_total_gold := v_total_gold + (v_reward->>'gold')::integer;
      v_total_eggs := v_total_eggs + (v_reward->>'drops')::integer;
      v_total_potions := v_total_potions + (v_reward->>'drops')::integer;
      v_total_fragments := v_total_fragments + v_frag_gain;
      v_total_bond_xp := v_total_bond_xp + v_bond_gain;
      v_eggs := v_eggs + (v_reward->>'drops')::integer;
      v_potions := v_potions + (v_reward->>'drops')::integer;
      v_fragments := v_fragments + v_frag_gain;
      v_counted := v_counted + 1;

      if v_bond_gain > 0 then
        v_bond_res := public.internal_grant_pet_bond_xp(v_stable, v_bond_gain, v_today, false);
        v_stable := v_bond_res->'stable';
      end if;

      v_gear := public.internal_roll_boss_gear(v_inv, v_defeat.boss_stage, v_reward->>'equipMode');
      if v_gear is not null and not (v_inv ? (v_gear->>'id')) then
        v_inv := v_inv || jsonb_build_array(v_gear->>'id');
        v_gear_labels := array_append(v_gear_labels, v_gear->>'label');
      end if;
    end if;

    v_claimed := v_claimed || jsonb_build_array(v_defeat.id::text);
    v_last_boss_name := v_defeat.boss_name;
    v_claimed_cnt := v_claimed_cnt + 1;

    if p_post_killer_log and coalesce((v_res->>'leveledUp')::boolean, false) then
      insert into public.party_messages (party_id, user_id, username, kind, content)
      values (v_profile.party_id, p_user_id, 'Sistema', 'system', '🎉 ' || v_profile.username || ' alcançou o Nível ' || v_cur_level || '!');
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
  v_metrics := jsonb_set(v_metrics, '{fragments}', to_jsonb(v_fragments), true);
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
    'totalFragments', v_total_fragments,
    'totalBondXp', v_total_bond_xp,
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

-- Atualizar Boss #27 atual (Preguiça Sonolenta) em public.parties
update public.parties
set
  reward_gold = 328,
  reward_xp = 455
where boss_stage = 27;

-- Atualizar versão mínima para 3.3.2
insert into public.app_config (id, min_client_info)
values ('global', 'habitquest-ktz/3.3.2')
on conflict (id) do update
  set min_client_info = excluded.min_client_info,
      updated_at = now();
