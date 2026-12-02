-- ============================================================================
-- HabitQuest KTZ — Migration v3.0.0 (Classes Tier 2, Combate ARM/RM & Provação)
-- Script 100% idempotente para execução direta no Supabase SQL Editor.
-- ============================================================================

-- 1. Novas colunas estruturais
alter table public.game_classes
  add column if not exists badge_class text,
  add column if not exists passive_name text,
  add column if not exists passive_description text,
  add column if not exists gear_families text[] not null default array[]::text[],
  add column if not exists is_hybrid boolean not null default false,
  add column if not exists spec_passive_name text,
  add column if not exists spec_passive_description text;

alter table public.game_skills
  add column if not exists description text,
  add column if not exists party_effect text,
  add column if not exists sort_order integer not null default 0,
  add column if not exists damage_profile jsonb,
  add column if not exists gold_cost_scale boolean not null default false,
  add column if not exists uses_effort_charges integer not null default 0;

alter table public.game_boss_catalog
  add column if not exists defense_archetype text not null default 'balanced';

alter table public.parties
  add column if not exists status_effects jsonb not null default '[]'::jsonb,
  add column if not exists physical_armor integer not null default 0,
  add column if not exists magic_resist integer not null default 0;

alter table public.player_grants
  add column if not exists redestiny_scroll_available boolean not null default false;

-- 2. Catálogo de Classes (18 classes: Aprendiz + 4 Tier 1 + 13 Tier 2)
insert into public.game_classes (
  id, label, subtitle, primary_attr, tier, family, gear_families, is_hybrid,
  parent_class_id, unlock_level, is_selectable, badge_class,
  passive_name, passive_description, spec_passive_name, spec_passive_description
) values
  ('apprentice', 'Aprendiz', 'Classe Inicial', 'Geral', 0, 'apprentice', array[]::text[], false, null, 1, false, 'bg-slate-500/20 text-slate-200 border-slate-400/40', 'Iniciante Versátil', 'Alcance o Nível 5 para escolher uma das 4 classes base.', null, null),
  ('healer', 'Escudeiro', 'Tank & Suporte', 'CON', 1, 'healer', ARRAY['healer']::text[], false, 'apprentice', 5, true, 'bg-emerald-500/20 text-emerald-300 border-emerald-500/40', 'Vontade Inabalável', '-15% perda de Estamina em todas as ações e +15% eficácia em curas.', null, null),
  ('warrior', 'Espadachim', 'Lutador / Dano Bruto', 'STR', 1, 'warrior', ARRAY['warrior']::text[], false, 'apprentice', 5, true, 'bg-rose-500/20 text-rose-300 border-rose-500/40', 'Fúria do Combate', '+5% dano ao Boss em atividades e +15% dano extra em acertos Críticos.', null, null),
  ('rogue', 'Batedor', 'Agilidade & Saque', 'PER', 1, 'rogue', ARRAY['rogue']::text[], false, 'apprentice', 5, true, 'bg-amber-500/20 text-amber-300 border-amber-500/40', 'Instinto de Caça', '+10% Ouro em Estudos/Treinos e +5% chance de Crítico em todas as ações.', null, null),
  ('wizard', 'Noviço Arcano', 'Magia & Mana', 'INT', 1, 'wizard', ARRAY['wizard']::text[], false, 'apprentice', 5, true, 'bg-sky-500/20 text-sky-300 border-sky-500/40', 'Mente Disciplinada', '+12% Poder em todas as Skills e +5 MP bônus ao subir de nível ou derrotar Boss.', null, null),
  ('berserker', 'Berserker', 'Fúria Pura & Dano Verdadeiro', 'STR', 2, 'warrior', ARRAY['warrior']::text[], false, 'warrior', 15, true, 'bg-red-500/25 text-red-200 border-red-400/50', 'Fúria do Combate', '+5% dano ao Boss em atividades e +15% dano extra em acertos Críticos.', 'Fúria Acumulada', '+1 carga de Fúria (máx. 3) ao sofrer contra-ataque (STA > 0) ou concluir Treino Físico válido (+5% dano/carga).'),
  ('knight', 'Cavaleiro', 'Vanguarda & Quebra de Armadura', 'STR + CON', 2, 'warrior', ARRAY['warrior', 'healer']::text[], true, 'warrior', 15, true, 'bg-orange-500/20 text-orange-200 border-orange-400/50', 'Fúria do Combate', '+5% dano ao Boss em atividades e +15% dano extra em acertos Críticos.', 'Vanguarda de Aço', '-10% perda de Estamina em todas as ações e +20% Assistência extra em skills de grupo/debuff.'),
  ('arcane_blade', 'Espada Arcana', 'Lâmina Mista (70% Fís / 30% Mág)', 'STR + INT', 2, 'warrior', ARRAY['warrior', 'wizard']::text[], true, 'warrior', 15, true, 'bg-fuchsia-500/20 text-fuchsia-200 border-fuchsia-400/50', 'Fúria do Combate', '+5% dano ao Boss em atividades e +15% dano extra em acertos Críticos.', 'Ressonância Rúnica', 'Estudo válido carrega +12% dano no próximo Treino/Skill e vice-versa (máx. 2x/dia).'),
  ('guardian', 'Guardião', 'Fortaleza Pura & Espinhos', 'CON', 2, 'healer', ARRAY['healer']::text[], false, 'healer', 15, true, 'bg-emerald-600/25 text-emerald-200 border-emerald-400/50', 'Vontade Inabalável', '-15% perda de Estamina em todas as ações e +15% eficácia em curas.', 'Escudo de Espinhos', '-10% adicionais na perda de Estamina e devolve resistência como Assistência ao ser contra-atacado.'),
  ('oracle', 'Oráculo', 'Cura Suprema & Luz Sagrada', 'CON + INT', 2, 'healer', ARRAY['healer', 'wizard']::text[], true, 'healer', 15, true, 'bg-teal-500/20 text-teal-200 border-teal-400/50', 'Vontade Inabalável', '-15% perda de Estamina em todas as ações e +15% eficácia em curas.', 'Bênção Restauradora', '+20 STA extras em aliados Exaustos e restaura +10% da própria STA máx. ao concluir Estudo válido (máx. 2x/dia).'),
  ('templar', 'Templário', 'Paladino Misto (60% Fís / 40% Mág)', 'CON + STR', 2, 'healer', ARRAY['healer', 'warrior']::text[], true, 'healer', 15, true, 'bg-lime-500/20 text-lime-200 border-lime-400/50', 'Vontade Inabalável', '-15% perda de Estamina em todas as ações e +15% eficácia em curas.', 'Martelo da Justiça', 'Treino Físico válido concede Carga de Retaliação (+20% dano e -25% contra-ataque na próxima skill; máx. 2x/dia).'),
  ('herald', 'Arauto', 'Auras Coletivas & Vulnerável', 'CON + PER', 2, 'healer', ARRAY['healer', 'rogue']::text[], true, 'healer', 15, true, 'bg-yellow-500/20 text-yellow-200 border-yellow-400/50', 'Vontade Inabalável', '-15% perda de Estamina em todas as ações e +15% eficácia em curas.', 'Moral da KTZ', '+10% Ouro em atividades reais, +20% Assistência extra em skills de grupo e -10% perda de STA.'),
  ('assassin', 'Assassino', 'Esquiva Letal & Dano Verdadeiro', 'PER', 2, 'rogue', ARRAY['rogue']::text[], false, 'rogue', 15, true, 'bg-purple-500/25 text-purple-200 border-purple-400/50', 'Instinto de Caça', '+10% Ouro em Estudos/Treinos e +5% chance de Crítico em todas as ações.', 'Passo Fantasma', '+15% Esquiva natural contra contra-ataques e +15% dano na próxima ação ofensiva após esquivar.'),
  ('ranger', 'Atirador', 'Penetração de ARM & Vulnerável', 'PER + STR', 2, 'rogue', ARRAY['rogue', 'warrior']::text[], true, 'rogue', 15, true, 'bg-amber-600/25 text-amber-200 border-amber-400/50', 'Instinto de Caça', '+10% Ouro em Estudos/Treinos e +5% chance de Crítico em todas as ações.', 'Mira Letal', '+15% dano em skills contra Bosses sob Vulnerável ou ARM Quebrada e +10% Crítico em skills ofensivas.'),
  ('treasure_hunter', 'Caçador de Tesouros', 'Fortuna & Golpe Mamonita', 'PER', 2, 'rogue', ARRAY['rogue']::text[], false, 'rogue', 15, true, 'bg-yellow-600/25 text-yellow-200 border-yellow-400/60', 'Instinto de Caça', '+10% Ouro em Estudos/Treinos e +5% chance de Crítico em todas as ações.', 'Fortuna em Combate', '+10% Ouro adicional (+20% total), +10% Fragmentos ao desfragmentar e habilita Golpe Mamonita.'),
  ('arcane_conjuror', 'Conjurador Arcano', 'Burst Mágico & Dano Verdadeiro', 'INT', 2, 'wizard', ARRAY['wizard']::text[], false, 'wizard', 15, true, 'bg-sky-600/25 text-sky-200 border-sky-400/50', 'Mente Disciplinada', '+12% Poder em todas as Skills e +5 MP bônus ao subir de nível ou derrotar Boss.', 'Poder Irrestrito', '+10% dano em skills ofensivas (aditivo com Transe) e gera Cargas de Esforço Arcano em Estudos (máx. 2/dia).'),
  ('elementalist', 'Elementalista', 'Controle Elemental & Quebra de RM', 'INT', 2, 'wizard', ARRAY['wizard']::text[], false, 'wizard', 15, true, 'bg-cyan-500/20 text-cyan-200 border-cyan-400/50', 'Mente Disciplinada', '+12% Poder em todas as Skills e +5 MP bônus ao subir de nível ou derrotar Boss.', 'Domínio Elemental', '+20% Assistência em debuffs/controle; -15% STA e +10% dano mágico contra Bosses sob controle elemental.'),
  ('war_mage', 'Mago de Guerra', 'Bruiser Misto (30% Fís / 70% Mág)', 'INT + STR', 2, 'wizard', ARRAY['wizard', 'warrior']::text[], true, 'wizard', 15, true, 'bg-indigo-500/25 text-indigo-200 border-indigo-400/50', 'Mente Disciplinada', '+12% Poder em todas as Skills e +5 MP bônus ao subir de nível ou derrotar Boss.', 'Armadura de Mana', '-12% perda de STA e ganha 1 Carga de Foco Bélico (+15% dano na próxima skill) por Estudo/Treino válido (máx. 2x/dia).')
on conflict (id) do update set
  label = excluded.label,
  subtitle = excluded.subtitle,
  primary_attr = excluded.primary_attr,
  tier = excluded.tier,
  family = excluded.family,
  gear_families = excluded.gear_families,
  is_hybrid = excluded.is_hybrid,
  parent_class_id = excluded.parent_class_id,
  unlock_level = excluded.unlock_level,
  is_selectable = excluded.is_selectable,
  badge_class = excluded.badge_class,
  passive_name = excluded.passive_name,
  passive_description = excluded.passive_description,
  spec_passive_name = excluded.spec_passive_name,
  spec_passive_description = excluded.spec_passive_description;

-- 3. Catálogo de Habilidades (68 skills: 16 Tier 1 + 52 Tier 2)
insert into public.game_skills (
  id, class_id, name, description, mp_cost, kind, is_group, party_effect,
  daily_limit, sort_order, damage_profile, gold_cost_scale, uses_effort_charges
) values
  ('improvised_strike', 'apprentice', 'Golpe Improvisado', 'Golpe básico no Boss (STR/INT + nível), com -10% no contra-ataque.', 14, 'damage', false, null, null, 1, '{"physical":1}'::jsonb, false, 0),
  ('quick_breath', 'apprentice', 'Fôlego Rápido', 'Recupera Estamina imediata (CON + Poder de Skill).', 14, 'heal', false, null, null, 2, null, false, 0),
  ('shield_bash', 'healer', 'Golpe de Escudo', 'Causa dano no Boss (CON + STR + nível) e reduz em 50% o contra-ataque.', 16, 'damage', false, null, null, 1, '{"physical":1}'::jsonb, false, 0),
  ('guild_wall', 'healer', 'Muralha da Guilda', 'Cura Estamina sua e de toda a KTZ + gera Assistência e Ouro.', 20, 'heal', true, 'heal_all', 2, 2, null, false, 0),
  ('defensive_stance', 'healer', 'Voto do Guardião', '3 cargas: -50% perda de Estamina nas próximas 3 ações e gera Assistência por ação.', 16, 'stance', false, null, null, 3, null, false, 0),
  ('guild_bastion', 'healer', 'Bastião da Guilda', 'Aumenta a CON de toda a KTZ até o Boss cair + gera Assistência e Ouro.', 24, 'buff', true, 'buff_con', null, 4, null, false, 0),
  ('heavy_slash', 'warrior', 'Corte Pesado', 'Golpe bruto de alto impacto no Boss (STR + CON + nível).', 20, 'damage', false, null, null, 1, '{"physical":1}'::jsonb, false, 0),
  ('sure_strike', 'warrior', 'Fúria do Treino', 'Próximo ataque tem Crítico Garantido (ignora Exaustão) e +25% dano extra em Treino Físico.', 18, 'stance', false, null, null, 2, null, false, 0),
  ('guard_break', 'warrior', 'Quebra-Guarda', 'Causa dano no Boss e aplica Vulnerável (+20% dano de toda a KTZ) + Assistência e Ouro.', 22, 'damage', true, 'boss_vulnerable', null, 3, '{"physical":1}'::jsonb, false, 0),
  ('war_cry', 'warrior', 'Grito de Guerra', 'Aumenta a STR de toda a KTZ até o Boss cair + gera Assistência e Ouro.', 24, 'buff', true, 'buff_str', null, 4, null, false, 0),
  ('agile_dash', 'rogue', 'Investida Ágil', 'Golpe veloz no Boss (PER + STR + nível) com 50% de chance de esquivar o contra-ataque.', 16, 'damage', false, null, null, 1, '{"physical":1}'::jsonb, false, 0),
  ('opportunist_loot', 'rogue', 'Saque Oportunista', 'Garante Ouro imediato (PER + nível), chance de Ovo/Poção e Assistência.', 18, 'gold', false, null, 2, 2, null, false, 0),
  ('shadow_steps', 'rogue', 'Passos Sombrios', '3 cargas: +20% Crítico, -40% perda de Estamina e +15% Ouro nas próximas 3 ações.', 16, 'stance', false, null, null, 3, null, false, 0),
  ('mark_prey', 'rogue', 'Marcar Presa', 'Aumenta a PER de toda a KTZ até o Boss cair + gera Assistência e Ouro.', 24, 'buff', true, 'buff_per', null, 4, null, false, 0),
  ('arcane_bolt', 'wizard', 'Raio Arcano', 'Disparo arcano no Boss (INT + PER + nível) com -10% no contra-ataque.', 18, 'damage', false, null, null, 1, '{"magic":1}'::jsonb, false, 0),
  ('arcane_overcharge', 'wizard', 'Sobrecarga Arcana', 'Prepara o próximo Estudo (ou Raio Arcano) com bônus massivo de dano ao Boss e ignora Exaustão.', 20, 'stance', false, null, null, 2, null, false, 0),
  ('ethereal_wave', 'wizard', 'Onda Etérea', 'Restaura MP dos aliados da KTZ (não afeta a si mesmo) + gera Assistência e Ouro.', 24, 'heal', true, 'mana_all', 2, 3, null, false, 0),
  ('curse_weakness', 'wizard', 'Maldição da Fraqueza', 'Enfraquece o Boss (-25% ataque contra toda a KTZ) + gera Assistência e Ouro.', 20, 'buff', true, 'boss_weaken', null, 4, null, false, 0),
  ('brutal_cleave', 'berserker', 'Machadada Brutal', 'Golpe físico pesado (STR + nível), amplificado por Fúria Acumulada.', 20, 'damage', false, null, null, 1, '{"physical":1}'::jsonb, false, 0),
  ('advanced_training_fury', 'berserker', 'Fúria do Treino Avançada', 'Próximo Treino Físico ganha Crítico Garantido (1.90x), +35% dano, ignora Exaustão e gera +1 Carga de Esforço.', 18, 'stance', false, null, null, 2, null, false, 0),
  ('rend_flesh', 'berserker', 'Fender a Carne', 'Golpe de execução. Com 2 Cargas de Esforço, converte 40% em Dano Verdadeiro (ignora ARM).', 24, 'damage', false, null, null, 3, '{"physical":0.6,"trueDmg":0.4}'::jsonb, false, 2),
  ('carnage_howl', 'berserker', 'Uivo da Carnificina', 'Aumenta a STR de toda a KTZ (teto +25) e concede +5% Crítico ao grupo até o Boss cair + Assistência e Ouro.', 24, 'buff', true, 'buff_str', null, 4, null, false, 0),
  ('steel_charge', 'knight', 'Investida de Aço', 'Golpe físico (STR + CON + nível) com -40% de contra-ataque recebido.', 18, 'damage', false, null, null, 1, '{"physical":1}'::jsonb, false, 0),
  ('iron_discipline', 'knight', 'Disciplina de Ferro', 'Próximo Treino Físico ganha Crítico Garantido (1.90x) +20% dano e ativa 2 cargas defensivas (-40% STA).', 18, 'stance', false, null, null, 2, null, false, 0),
  ('shatter_armor', 'knight', 'Estilhaçar Armadura', 'Causa dano físico e aplica Quebra de Armadura (-35% ARM) + Vulnerável (+20% dano KTZ) + alta Assistência.', 22, 'damage', true, 'armor_shred', null, 3, '{"physical":1}'::jsonb, false, 0),
  ('war_banner', 'knight', 'Estandarte de Guerra', 'Buff duplo de STR (+6..+9) e CON (+6..+9) para toda a KTZ até o Boss cair + alta Assistência e Ouro.', 24, 'buff', true, 'buff_str_con', null, 4, null, false, 0),
  ('runic_slash', 'arcane_blade', 'Corte Rúnico', 'Golpe misto (70% Físico / 30% Mágico, STR + INT) com -10% de contra-ataque.', 18, 'damage', false, null, null, 1, '{"physical":0.7,"magic":0.3}'::jsonb, false, 0),
  ('blade_of_discipline', 'arcane_blade', 'Lâmina da Disciplina', 'Treino ganha Crítico (1.90x) +25% dano; Estudo válido ganha +30% dano. Ignora Exaustão e ativa Ressonância.', 18, 'stance', false, null, null, 2, null, false, 0),
  ('rupture_seal', 'arcane_blade', 'Selo de Ruptura', 'Golpe misto (70% Fís / 30% Mág) que aplica Quebra de RM (-35% RM) + Assistência (+15% dano se Ressonância ativa).', 22, 'damage', true, 'mr_shred', null, 3, '{"physical":0.7,"magic":0.3}'::jsonb, false, 0),
  ('song_of_blades', 'arcane_blade', 'Cântico das Lâminas', 'Concede STR (+6..+9) e +10% Poder de Skills para toda a KTZ até o Boss cair + Assistência e Ouro.', 24, 'buff', true, 'buff_str', null, 4, null, false, 0),
  ('bulwark_impact', 'guardian', 'Impacto da Muralha', 'Golpe físico (CON + STR + nível) com -60% de contra-ataque recebido e Assistência extra.', 16, 'damage', false, null, null, 1, '{"physical":1}'::jsonb, false, 0),
  ('unyielding_aegis', 'guardian', 'Égide Inabalável', '3 cargas de -60% perda de STA, alta Assistência por ação e recupera +8 STA própria por ação.', 16, 'stance', false, null, null, 2, null, false, 0),
  ('iron_refuge', 'guardian', 'Refúgio de Ferro', 'Cura Estamina de toda a KTZ e concede 1 carga leve de proteção (-25% perda de STA) aos aliados.', 20, 'heal', true, 'heal_all', 2, 3, null, false, 0),
  ('ktz_fortress', 'guardian', 'Fortaleza da KTZ', 'Forte buff de CON para toda a KTZ até o Boss cair (teto +25) + alta Assistência e Ouro.', 24, 'buff', true, 'buff_con', null, 4, null, false, 0),
  ('luminous_judgment', 'oracle', 'Julgamento Luminoso', 'Disparo sagrado 100% Mágico (CON + INT) com -45% de contra-ataque — atravessa ARM alta.', 16, 'damage', false, null, null, 1, '{"magic":1}'::jsonb, false, 0),
  ('light_meditation', 'oracle', 'Meditação da Luz', 'Prepara próximo Estudo válido (-50% perda STA, +20% dano ao Boss) e ao concluir cura +15 STA na KTZ.', 18, 'stance', false, null, null, 2, null, false, 0),
  ('restoring_light', 'oracle', 'Luz Restauradora', 'A maior cura em grupo (CON + INT) com +20 STA extras em aliados Exaustos + alta Assistência.', 20, 'heal', true, 'heal_all', 2, 3, null, false, 0),
  ('guild_sanctuary', 'oracle', 'Santuário da Guilda', 'Aumenta CON (+6..+9) de toda a KTZ e restaura +8 MP nos aliados (sujeito ao teto +24 MP/dia).', 24, 'buff', true, 'buff_con', 2, 4, null, false, 0),
  ('verdict_hammer', 'templar', 'Martelo do Veredito', 'Golpe sagrado misto (60% Físico / 40% Mágico, CON + STR) com -45% de contra-ataque.', 18, 'damage', false, null, null, 1, '{"physical":0.6,"magic":0.4}'::jsonb, false, 0),
  ('anvil_vow', 'templar', 'Voto da Bigorna', 'Próximo Treino Físico ganha Crítico Garantido (1.75x) +25% dano e ativa 2 cargas defensivas (-50% STA).', 18, 'stance', false, null, null, 2, null, false, 0),
  ('redemption_flame', 'templar', 'Chama da Redenção', 'Cura Estamina de toda a KTZ + bônus de resgate (+15 STA) em aliados com <30% STA + Assistência.', 22, 'heal', true, 'heal_all', 2, 3, null, false, 0),
  ('templar_oath', 'templar', 'Juramento Templário', 'Concede CON (+6..+9) + Aura Sagrada (-15% perda de STA coletiva até o Boss cair) + Assistência.', 24, 'buff', true, 'buff_con', null, 4, null, false, 0),
  ('impact_chord', 'herald', 'Acorde de Impacto', 'Golpe sonoro misto (60% Físico / 40% Mágico, CON + PER) com -45% de contra-ataque.', 16, 'damage', false, null, null, 1, '{"physical":0.6,"magic":0.4}'::jsonb, false, 0),
  ('discipline_march', 'herald', 'Marcha da Disciplina', '3 cargas de -45% perda de STA, +15% Ouro e Assistência por ação nas próximas 3 atividades.', 16, 'stance', false, null, null, 2, null, false, 0),
  ('rallying_hymn', 'herald', 'Hino de Alento', 'Cura Estamina de toda a KTZ + concede Ouro bônus (PER) e chance extra de Drop + alta Assistência.', 20, 'heal', true, 'heal_all', 2, 3, null, false, 0),
  ('victory_symphony', 'herald', 'Sinfonia da Vitória', 'Buff duplo de CON (+6..+9) + PER (+6..+9) e aplica Vulnerável (+20% dano KTZ) + Assistência e Ouro.', 24, 'buff', true, 'buff_con_per', null, 4, null, false, 0),
  ('shadow_cut', 'assassin', 'Corte Sombrio', 'Golpe letal (100% Físico, PER + STR) com 60% de chance de Esquiva do contra-ataque.', 16, 'damage', false, null, null, 1, '{"physical":1}'::jsonb, false, 0),
  ('cloak_of_shadows', 'assassin', 'Manto das Sombras', '3 cargas: +25% Crítico, -50% perda STA, +15% Ouro e atividades válidas geram +1 Carga de Esforço.', 16, 'stance', false, null, null, 2, null, false, 0),
  ('poisoned_blade', 'assassin', 'Lâmina Envenenada', 'Aplica Precisão Reduzida (25% erro) + Ouro. Com 2 Cargas de Esforço, converte 50% em Dano Verdadeiro.', 20, 'damage', true, 'boss_blind', 2, 3, '{"physical":0.5,"trueDmg":0.5}'::jsonb, false, 2),
  ('shadow_signal', 'assassin', 'Sinal das Sombras', 'Aumenta PER de toda a KTZ (teto +25) e concede +10% Esquiva coletiva até o Boss cair + Assistência.', 24, 'buff', true, 'buff_per', null, 4, null, false, 0),
  ('piercing_shot', 'ranger', 'Disparo Perfurante', 'Disparo (100% Físico, PER + STR) com -30% contra-ataque e penetração inata de 25% da ARM.', 16, 'damage', false, null, null, 1, '{"physical":1}'::jsonb, false, 0),
  ('hunters_focus', 'ranger', 'Foco do Caçador', '2 cargas para atividades válidas: +25% Crítico, +20% dano ao Boss, -40% perda STA e +15% Ouro.', 18, 'stance', false, null, null, 2, null, false, 0),
  ('shieldbreaker_arrow', 'ranger', 'Flecha Quebra-Escudo', 'Disparo tático que aplica Quebra de Armadura (-35% ARM) + Ouro moderado + alta Assistência.', 22, 'damage', true, 'armor_shred', null, 3, '{"physical":1}'::jsonb, false, 0),
  ('target_locked', 'ranger', 'Alvo na Mira', 'Buff duplo de PER (+6..+9) + STR (+6..+9) e aplica Vulnerável (+20% dano KTZ) + Assistência e Ouro.', 24, 'buff', true, 'buff_per_str', null, 4, null, false, 0),
  ('mamonite_strike', 'treasure_hunter', 'Golpe Mamonita', 'Gasta Ouro escalonado (30 + floor(lv*0.6) GP, máx. 60 GP) para impacto físico massivo (1.38x) e 38% Esquiva.', 18, 'damage', false, null, 3, 1, '{"physical":1}'::jsonb, true, 0),
  ('smugglers_route', 'treasure_hunter', 'Rota do Contrabando', '3 cargas nas próximas atividades: +30% Ouro extra, +15% Crítico e -40% perda de STA.', 16, 'stance', false, null, null, 2, null, false, 0),
  ('legendary_loot', 'treasure_hunter', 'Saque Lendário', 'O maior saque do jogo (até 90 GP), alta chance de Ovo/Poção, 25% chance de Fragmentos de Forja + Assistência.', 18, 'gold', false, null, 2, 3, null, false, 0),
  ('shared_treasure', 'treasure_hunter', 'Tesouro Compartilhado', 'Aumenta PER de toda a KTZ (teto +25) e concede +15% Ouro bônus para a guilda contra o Boss atual.', 24, 'buff', true, 'buff_per', null, 4, null, false, 0),
  ('arcane_lance', 'arcane_conjuror', 'Lança Arcana', 'Golpe 100% Mágico de maior scaling do Tier 2 (INT + Poder Irrestrito) com -10% de contra-ataque.', 18, 'damage', false, null, null, 1, '{"magic":1}'::jsonb, false, 0),
  ('supreme_overcharge', 'arcane_conjuror', 'Sobrecarga Suprema', 'Potencializa próximo Estudo válido (+45%..+60% dano) e ignora Exaustão — ou +45% no próximo golpe mágico.', 20, 'stance', false, null, null, 2, null, false, 0),
  ('ethereal_collapse', 'arcane_conjuror', 'Colapso Etéreo', 'Explosão que aplica Quebra de RM (-35% RM). Com 2 Cargas de Esforço, converte 40% em Dano Verdadeiro.', 24, 'damage', true, 'mr_shred', 2, 3, '{"magic":0.6,"trueDmg":0.4}'::jsonb, false, 2),
  ('power_trance', 'arcane_conjuror', 'Transe de Poder', 'Ativa Transe Arcano pessoal (+15% dano mágico aditivo e +10% Crítico nas próximas 3 ações ofensivas).', 22, 'stance', false, null, null, 4, null, false, 0),
  ('elemental_storm', 'elementalist', 'Tempestade Elemental', 'Disparo 100% Mágico (INT) com -15% contra-ataque e +10% dano extra contra Bosses sob controle.', 18, 'damage', false, null, null, 1, '{"magic":1}'::jsonb, false, 0),
  ('elemental_attunement', 'elementalist', 'Sintonia Elemental', 'Prepara próximo Estudo válido (+30% dano, ignora Exaustão) e ao concluir aplica Precisão Reduzida (30% erro).', 18, 'stance', false, null, null, 2, null, false, 0),
  ('thunder_chains', 'elementalist', 'Correntes de Trovão', 'Aplica Paralisado (anula 3 contra-ataques, respeitando imunidade global) + restaura +10 MP nos aliados.', 24, 'buff', true, 'boss_paralyze', 2, 3, null, false, 0),
  ('frost_plague', 'elementalist', 'Praga Gélida', 'Aplica Enfraquecido (-25% ataque do Boss) + Quebra de RM (-35% RM) até o Boss cair + alta Assistência.', 22, 'buff', true, 'mr_shred', null, 4, null, false, 0),
  ('arcane_thunder_strike', 'war_mage', 'Golpe do Trovão Arcano', 'Golpe marcial encantado (30% Físico / 70% Mágico, INT + STR) com -25% de contra-ataque.', 18, 'damage', false, null, null, 1, '{"physical":0.3,"magic":0.7}'::jsonb, false, 0),
  ('battle_enchantment', 'war_mage', 'Encantamento de Batalha', 'Ativa 3 cargas de Égide Arcana (-40% perda STA) e +25% dano no próximo Estudo ou Treino válido.', 18, 'stance', false, null, null, 2, null, false, 0),
  ('war_siphon', 'war_mage', 'Sifão de Guerra', 'Ataque misto (30% Físico / 70% Mágico) que recupera +12% da própria Estamina máxima ao acertar.', 22, 'damage', false, null, 2, 3, '{"physical":0.3,"magic":0.7}'::jsonb, false, 0),
  ('battle_rupture', 'war_mage', 'Ruptura de Batalha', 'Aplica Quebra Híbrida (-20% ARM e -20% RM simultâneos no Boss) até o Boss cair + Assistência e Ouro.', 22, 'buff', true, 'hybrid_shred', null, 4, null, false, 0)
on conflict (id) do update set
  class_id = excluded.class_id,
  name = excluded.name,
  description = excluded.description,
  mp_cost = excluded.mp_cost,
  kind = excluded.kind,
  is_group = excluded.is_group,
  party_effect = excluded.party_effect,
  daily_limit = excluded.daily_limit,
  sort_order = excluded.sort_order,
  damage_profile = excluded.damage_profile,
  gold_cost_scale = excluded.gold_cost_scale,
  uses_effort_charges = excluded.uses_effort_charges;

-- 4. Arquétipos de Defesa dos 101 Bosses
update public.game_boss_catalog set defense_archetype = 'armored' where id = 'dustbunnies';
update public.game_boss_catalog set defense_archetype = 'arcane' where id = 'basilist';
update public.game_boss_catalog set defense_archetype = 'arcane' where id = 'atom2';
update public.game_boss_catalog set defense_archetype = 'balanced' where id = 'evilsanta';
update public.game_boss_catalog set defense_archetype = 'armored' where id = 'amber';
update public.game_boss_catalog set defense_archetype = 'arcane' where id = 'dolphin';
update public.game_boss_catalog set defense_archetype = 'arcane' where id = 'sheep';
update public.game_boss_catalog set defense_archetype = 'colossus' where id = 'bunny';
update public.game_boss_catalog set defense_archetype = 'armored' where id = 'turtle';
update public.game_boss_catalog set defense_archetype = 'armored' where id = 'rooster';
update public.game_boss_catalog set defense_archetype = 'arcane' where id = 'dilatory_derby';
update public.game_boss_catalog set defense_archetype = 'balanced' where id = 'gryphon';
update public.game_boss_catalog set defense_archetype = 'armored' where id = 'peacock';
update public.game_boss_catalog set defense_archetype = 'arcane' where id = 'frog';
update public.game_boss_catalog set defense_archetype = 'armored' where id = 'moon2';
update public.game_boss_catalog set defense_archetype = 'colossus' where id = 'jade';
update public.game_boss_catalog set defense_archetype = 'arcane' where id = 'hedgehog';
update public.game_boss_catalog set defense_archetype = 'balanced' where id = 'spider';
update public.game_boss_catalog set defense_archetype = 'arcane' where id = 'butterfly';
update public.game_boss_catalog set defense_archetype = 'arcane' where id = 'chameleon';
update public.game_boss_catalog set defense_archetype = 'armored' where id = 'rock';
update public.game_boss_catalog set defense_archetype = 'balanced' where id = 'ferret';
update public.game_boss_catalog set defense_archetype = 'arcane' where id = 'guineapig';
update public.game_boss_catalog set defense_archetype = 'colossus' where id = 'monkey';
update public.game_boss_catalog set defense_archetype = 'arcane' where id = 'nudibranch';
update public.game_boss_catalog set defense_archetype = 'balanced' where id = 'penguin';
update public.game_boss_catalog set defense_archetype = 'arcane' where id = 'sloth';
update public.game_boss_catalog set defense_archetype = 'armored' where id = 'slime';
update public.game_boss_catalog set defense_archetype = 'arcane' where id = 'cow';
update public.game_boss_catalog set defense_archetype = 'arcane' where id = 'dilatoryDistress2';
update public.game_boss_catalog set defense_archetype = 'armored' where id = 'stoikalmCalamity1';
update public.game_boss_catalog set defense_archetype = 'colossus' where id = 'taskwoodsTerror1';
update public.game_boss_catalog set defense_archetype = 'armored' where id = 'mayhemMistiflying1';
update public.game_boss_catalog set defense_archetype = 'arcane' where id = 'owl';
update public.game_boss_catalog set defense_archetype = 'arcane' where id = 'axolotl';
update public.game_boss_catalog set defense_archetype = 'balanced' where id = 'beetle';
update public.game_boss_catalog set defense_archetype = 'arcane' where id = 'whale';
update public.game_boss_catalog set defense_archetype = 'arcane' where id = 'snail';
update public.game_boss_catalog set defense_archetype = 'armored' where id = 'yarn';
update public.game_boss_catalog set defense_archetype = 'colossus' where id = 'horse';
update public.game_boss_catalog set defense_archetype = 'armored' where id = 'fungi';
update public.game_boss_catalog set defense_archetype = 'balanced' where id = 'trex_undead';
update public.game_boss_catalog set defense_archetype = 'armored' where id = 'alien';
update public.game_boss_catalog set defense_archetype = 'balanced' where id = 'waffle';
update public.game_boss_catalog set defense_archetype = 'armored' where id = 'virtualpet';
update public.game_boss_catalog set defense_archetype = 'balanced' where id = 'cat';
update public.game_boss_catalog set defense_archetype = 'armored' where id = 'unicorn';
update public.game_boss_catalog set defense_archetype = 'colossus' where id = 'cheetah';
update public.game_boss_catalog set defense_archetype = 'arcane' where id = 'harpy';
update public.game_boss_catalog set defense_archetype = 'balanced' where id = 'badger';
update public.game_boss_catalog set defense_archetype = 'arcane' where id = 'dog';
update public.game_boss_catalog set defense_archetype = 'balanced' where id = 'armadillo';
update public.game_boss_catalog set defense_archetype = 'arcane' where id = 'treeling';
update public.game_boss_catalog set defense_archetype = 'arcane' where id = 'falcon';
update public.game_boss_catalog set defense_archetype = 'armored' where id = 'kangaroo';
update public.game_boss_catalog set defense_archetype = 'colossus' where id = 'squirrel';
update public.game_boss_catalog set defense_archetype = 'arcane' where id = 'giraffe';
update public.game_boss_catalog set defense_archetype = 'balanced' where id = 'blackPearl';
update public.game_boss_catalog set defense_archetype = 'armored' where id = 'vice1';
update public.game_boss_catalog set defense_archetype = 'arcane' where id = 'atom3';
update public.game_boss_catalog set defense_archetype = 'armored' where id = 'alpaca';
update public.game_boss_catalog set defense_archetype = 'balanced' where id = 'bronze';
update public.game_boss_catalog set defense_archetype = 'armored' where id = 'raccoon';
update public.game_boss_catalog set defense_archetype = 'colossus' where id = 'hippo';
update public.game_boss_catalog set defense_archetype = 'arcane' where id = 'kraken';
update public.game_boss_catalog set defense_archetype = 'balanced' where id = 'trex';
update public.game_boss_catalog set defense_archetype = 'armored' where id = 'velociraptor';
update public.game_boss_catalog set defense_archetype = 'balanced' where id = 'windup';
update public.game_boss_catalog set defense_archetype = 'arcane' where id = 'dilatoryDistress3';
update public.game_boss_catalog set defense_archetype = 'balanced' where id = 'taskwoodsTerror3';
update public.game_boss_catalog set defense_archetype = 'armored' where id = 'moon3';
update public.game_boss_catalog set defense_archetype = 'colossus' where id = 'mayhemMistiflying3';
update public.game_boss_catalog set defense_archetype = 'armored' where id = 'platypus';
update public.game_boss_catalog set defense_archetype = 'arcane' where id = 'pterodactyl';
update public.game_boss_catalog set defense_archetype = 'armored' where id = 'stoikalmCalamity3';
update public.game_boss_catalog set defense_archetype = 'balanced' where id = 'sabretooth';
update public.game_boss_catalog set defense_archetype = 'arcane' where id = 'goldenknight2';
update public.game_boss_catalog set defense_archetype = 'armored' where id = 'alligator';
update public.game_boss_catalog set defense_archetype = 'arcane' where id = 'snake';
update public.game_boss_catalog set defense_archetype = 'colossus' where id = 'pinkMarble';
update public.game_boss_catalog set defense_archetype = 'armored' where id = 'fluorite';
update public.game_boss_catalog set defense_archetype = 'armored' where id = 'seaserpent';
update public.game_boss_catalog set defense_archetype = 'balanced' where id = 'crab';
update public.game_boss_catalog set defense_archetype = 'balanced' where id = 'otter';
update public.game_boss_catalog set defense_archetype = 'armored' where id = 'octopus';
update public.game_boss_catalog set defense_archetype = 'balanced' where id = 'rat';
update public.game_boss_catalog set defense_archetype = 'arcane' where id = 'triceratops';
update public.game_boss_catalog set defense_archetype = 'colossus' where id = 'ghost_stag';
update public.game_boss_catalog set defense_archetype = 'balanced' where id = 'solarSystem';
update public.game_boss_catalog set defense_archetype = 'balanced' where id = 'lostMasterclasser2';
update public.game_boss_catalog set defense_archetype = 'balanced' where id = 'moonstone2';
update public.game_boss_catalog set defense_archetype = 'armored' where id = 'vice3';
update public.game_boss_catalog set defense_archetype = 'balanced' where id = 'goldenknight3';
update public.game_boss_catalog set defense_archetype = 'balanced' where id = 'lostMasterclasser3';
update public.game_boss_catalog set defense_archetype = 'balanced' where id = 'moonstone3';
update public.game_boss_catalog set defense_archetype = 'colossus' where id = 'lostMasterclasser4';
update public.game_boss_catalog set defense_archetype = 'colossus' where id = 'stressbeast';
update public.game_boss_catalog set defense_archetype = 'colossus' where id = 'dilatory';
update public.game_boss_catalog set defense_archetype = 'colossus' where id = 'burnout';
update public.game_boss_catalog set defense_archetype = 'colossus' where id = 'dysheartener';
update public.game_boss_catalog set defense_archetype = 'colossus' where id = 'bewilder';

-- 5. Funções Internas de Combate v3.0.0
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
  v_idx integer := (v_safe_stage - 1) % 101;
  v_cycle integer := floor((v_safe_stage - 1)::numeric / 101.0)::integer;
  v_progress numeric := v_idx::numeric / 100.0;
  v_cycle_mult numeric := 1.0 + v_cycle * 0.10;
  v_base_arm numeric := 10;
  v_base_rm numeric := 10;
begin
  if p_archetype = 'armored' then
    v_base_arm := round((15.0 + v_progress * 65.0)::numeric);
    v_base_rm := round((5.0 + v_progress * 10.0)::numeric);
  elsif p_archetype = 'arcane' then
    v_base_arm := round((5.0 + v_progress * 10.0)::numeric);
    v_base_rm := round((15.0 + v_progress * 65.0)::numeric);
  elsif p_archetype = 'colossus' then
    v_base_arm := round((15.0 + v_progress * 40.0)::numeric);
    v_base_rm := round((15.0 + v_progress * 40.0)::numeric);
  else
    v_base_arm := round((10.0 + v_progress * 30.0)::numeric);
    v_base_rm := round((10.0 + v_progress * 30.0)::numeric);
  end if;

  physical_armor := least(120, greatest(0, round((v_base_arm * v_cycle_mult)::numeric)::integer));
  magic_resist := least(120, greatest(0, round((v_base_rm * v_cycle_mult)::numeric)::integer));
  return next;
end;
$$;

revoke all on function public.internal_boss_defenses(text, integer) from public, anon, authenticated;

drop function if exists public.internal_progressive_boss(integer) cascade;
create or replace function public.internal_progressive_boss(p_stage integer)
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
  select * into v_def from public.internal_boss_defenses(coalesce(v_base.defense_archetype, 'balanced'), v_safe_stage);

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
  physical_armor := v_def.physical_armor;
  magic_resist := v_def.magic_resist;
  return next;
end;
$$;

revoke all on function public.internal_progressive_boss(integer) from public, anon, authenticated;

drop function if exists public.internal_boss_at_index_cycle(integer, integer) cascade;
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
  from public.internal_progressive_boss(target_stage) b;
end;
$$;

revoke all on function public.internal_boss_at_index_cycle(integer, integer) from public, anon, authenticated;

create or replace function public.internal_class_gear_families(p_hero_class text)
returns text[]
language sql
stable
set search_path = public, pg_temp
as $$
  select coalesce(
    (select gear_families from public.game_classes where id = p_hero_class),
    array[]::text[]
  );
$$;

revoke all on function public.internal_class_gear_families(text) from public, anon, authenticated;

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
  v_gear_families text[] := public.internal_class_gear_families(p_hero_class);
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
  v_aff := case when p_item_class = any(v_gear_families) then 1.5::numeric else 1.0::numeric end;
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
  v_gear_families text[] := public.internal_class_gear_families(p_hero_class);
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
      v_aff := case when v_item.hero_class = any(v_gear_families) then 1.5::numeric else 1.0::numeric end;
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

create or replace function public.internal_int_skill_power_mult(p_total_int integer, p_hero_class text)
returns numeric
language sql
stable
set search_path = public, pg_temp
as $$
  select (1.0 + (greatest(0, p_total_int)::numeric * 0.6) / (greatest(0, p_total_int)::numeric + 100.0))
       * (case when public.internal_class_family(p_hero_class) = 'wizard' then 1.12 else 1.0 end);
$$;

revoke all on function public.internal_int_skill_power_mult(integer, text) from public, anon, authenticated;

create or replace function public.internal_apply_damage_profile(
  p_base_damage integer,
  p_profile jsonb,
  p_arm integer,
  p_rm integer,
  p_party_effects jsonb,
  p_armor_pen numeric default 0
)
returns integer
language plpgsql
stable
set search_path = public, pg_temp
as $$
declare
  v_phys numeric := greatest(0, coalesce((p_profile->>'physical')::numeric, case when p_profile is null then 1.0 else 0 end));
  v_mag numeric := greatest(0, coalesce((p_profile->>'magic')::numeric, 0));
  v_true numeric := greatest(0, coalesce((p_profile->>'trueDmg')::numeric, 0));
  v_sum numeric := v_phys + v_mag + v_true;
  v_arm_shred numeric := 0;
  v_mr_shred numeric := 0;
  v_eff_arm numeric;
  v_eff_rm numeric;
  v_phys_mult numeric;
  v_mag_mult numeric;
  v_comb numeric;
begin
  if p_base_damage <= 0 then return 0; end if;
  if v_sum <= 0 then return p_base_damage; end if;

  if jsonb_typeof(p_party_effects) = 'array' then
    select coalesce(max((elem->>'value')::numeric), 0) into v_arm_shred
    from jsonb_array_elements(p_party_effects) elem where elem->>'id' = 'armor_shred';
    select coalesce(max((elem->>'value')::numeric), 0) into v_mr_shred
    from jsonb_array_elements(p_party_effects) elem where elem->>'id' = 'mr_shred';
  end if;

  v_eff_arm := greatest(0, coalesce(p_arm, 0) * (1.0 - least(80, v_arm_shred) / 100.0)) * (1.0 - least(1.0, greatest(0.0, coalesce(p_armor_pen, 0))));
  v_eff_rm := greatest(0, coalesce(p_rm, 0) * (1.0 - least(80, v_mr_shred) / 100.0));

  v_phys_mult := 100.0 / (100.0 + v_eff_arm);
  v_mag_mult := 100.0 / (100.0 + v_eff_rm);
  v_comb := (v_phys / v_sum) * v_phys_mult + (v_mag / v_sum) * v_mag_mult + (v_true / v_sum) * 1.0;
  return greatest(1, round((p_base_damage * v_comb)::numeric)::integer);
end;
$$;

revoke all on function public.internal_apply_damage_profile(integer, jsonb, integer, integer, jsonb, numeric) from public, anon, authenticated;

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
stable
set search_path = public, pg_temp
as $$
declare
  v_paralyzed boolean := false;
  v_has_aura boolean := false;
  v_has_control boolean := false;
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
    select exists(select 1 from jsonb_array_elements(p_party_effects) e where e->>'id' = 'party_sta_aura') into v_has_aura;
    select exists(select 1 from jsonb_array_elements(p_party_effects) e where e->>'id' in ('boss_blinded', 'mr_shred', 'boss_paralyzed')) into v_has_control;
  end if;

  if v_has_aura then v_aura_mit := 0.85; end if;
  if p_hero_class in ('guardian', 'knight') then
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

create or replace function public.internal_advance_class_trial(
  p_metrics jsonb,
  p_key text,
  p_delta integer
)
returns jsonb
language plpgsql
immutable
set search_path = public, pg_temp
as $$
declare
  v_trial jsonb := p_metrics->'activeClassTrial';
  v_prog jsonb;
  v_cur integer;
begin
  if v_trial is null or jsonb_typeof(v_trial) <> 'object' or coalesce(p_delta, 0) <= 0 then
    return p_metrics;
  end if;
  v_prog := coalesce(v_trial->'progress', '{}'::jsonb);
  v_cur := coalesce((v_prog->>p_key)::integer, 0);
  v_prog := jsonb_set(v_prog, array[p_key], to_jsonb(v_cur + p_delta), true);
  v_trial := jsonb_set(v_trial, '{progress}', v_prog, true);
  return jsonb_set(p_metrics, '{activeClassTrial}', v_trial, true);
end;
$$;

revoke all on function public.internal_advance_class_trial(jsonb, text, integer) from public, anon, authenticated;

-- 6. Novas RPCs: Provação da Classe & Pergaminho de Redestino
create or replace function public.start_class_trial(p_class_id text)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_uid uuid := auth.uid();
  v_profile public.profiles%rowtype;
  v_cls record;
  v_metrics jsonb;
  v_trial jsonb;
begin
  if v_uid is null then raise exception 'UNAUTHENTICATED'; end if;
  perform set_config('habitquest.trusted_rpc', 'on', true);

  select * into v_profile from public.profiles where id = v_uid for update;
  if not found then raise exception 'PROFILE_NOT_FOUND'; end if;

  select * into v_cls from public.game_classes where id = p_class_id;
  if not found or not v_cls.is_selectable or v_cls.tier <> 2 then
    raise exception 'TRIAL_INVALID_CLASS: Especialização Tier 2 inválida.';
  end if;
  if v_profile.level < v_cls.unlock_level then
    raise exception 'TRIAL_LEVEL_LOW: Alcance o Nível % para iniciar esta Provação.', v_cls.unlock_level;
  end if;
  if v_profile.hero_class <> v_cls.parent_class_id then
    raise exception 'TRIAL_WRONG_PARENT: Sua classe atual não pode evoluir para %.', v_cls.label;
  end if;

  v_metrics := coalesce(v_profile.metrics, '{}'::jsonb);
  v_trial := jsonb_build_object(
    'targetClassId', p_class_id,
    'startedAt', now()::text,
    'progress', '{}'::jsonb
  );
  v_metrics := jsonb_set(v_metrics, '{activeClassTrial}', v_trial, true);

  update public.profiles set metrics = v_metrics where id = v_uid returning * into v_profile;

  return jsonb_build_object(
    'profile', to_jsonb(v_profile),
    'party', null,
    'result', jsonb_build_object('targetClassId', p_class_id)
  );
end;
$$;

revoke all on function public.start_class_trial(text) from public;
grant execute on function public.start_class_trial(text) to authenticated;

create or replace function public.cancel_class_trial()
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_uid uuid := auth.uid();
  v_profile public.profiles%rowtype;
  v_metrics jsonb;
begin
  if v_uid is null then raise exception 'UNAUTHENTICATED'; end if;
  perform set_config('habitquest.trusted_rpc', 'on', true);

  select * into v_profile from public.profiles where id = v_uid for update;
  if not found then raise exception 'PROFILE_NOT_FOUND'; end if;

  v_metrics := coalesce(v_profile.metrics, '{}'::jsonb) - 'activeClassTrial';
  update public.profiles set metrics = v_metrics where id = v_uid returning * into v_profile;

  return jsonb_build_object('profile', to_jsonb(v_profile), 'party', null, 'result', '{}'::jsonb);
end;
$$;

revoke all on function public.cancel_class_trial() from public;
grant execute on function public.cancel_class_trial() to authenticated;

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

  v_metrics := coalesce(v_profile.metrics, '{}'::jsonb) - 'activeClassTrial';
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


-- 5B. Atualização das funções de combate e progressão (v3.0.0)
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
        physical_armor = v_next_boss.physical_armor,
        magic_resist = v_next_boss.magic_resist,
        boss_vulnerable = false,
        boss_weakened = false,
        status_effects = '[]'::jsonb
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
    physical_armor = v_chosen.physical_armor,
    magic_resist = v_chosen.magic_resist,
    boss_vulnerable = false,
    boss_weakened = false,
    status_effects = '[]'::jsonb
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
  v_boss_stage integer := 1;
  v_boss_vuln boolean := false;
  v_boss_weak boolean := false;
  v_party_effects jsonb := '[]'::jsonb;
  v_catchup numeric := 1.0;
  v_base_xp numeric;
  v_base_gold numeric;
  v_base_dmg numeric;
  v_base_mp numeric;
  v_effort_scale numeric;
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

  v_base_xp := (case when v_musc then 68 else 0 end) + (case when v_cardio then 32 * v_km_eq else 0 end);
  v_base_gold := (case when v_musc then 10 else 0 end) + (case when v_cardio then 5 * v_km_eq else 0 end);
  v_base_dmg := (case when v_musc then 17 else 0 end) + (case when v_cardio then 9 * v_km_eq else 0 end);
  v_base_mp := (case when v_musc then 6 else 0 end) + (case when v_cardio then least(12, v_km_eq * 2.5) else 0 end);
  v_effort_scale := least(1.5::numeric, greatest(0.2::numeric, (case when v_musc then 1.0 else 0.0 end) + v_km_eq / 3.0));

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
  v_mp_gain := case when v_base_mp > 0 then greatest(1, floor(v_base_mp)::integer) else 0 end;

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
  v_drop_roll := public.internal_drop_chance((v_attrs->>'per')::integer, (v_deck->>'dropChancePct')::numeric);
  if random()::numeric <= v_drop_roll then
    if random() < 0.5 then
      v_drop_label := 'Ovo';
      v_stable := jsonb_set(v_stable, '{eggs}', to_jsonb(coalesce((v_stable->>'eggs')::integer, 0) + 1), true);
    else
      v_drop_label := 'Poção de Chocar';
      v_stable := jsonb_set(v_stable, '{potions}', to_jsonb(coalesce((v_stable->>'potions')::integer, 0) + 1), true);
    end if;
  end if;

  v_roulette := coalesce(v_metrics->'roulette', '{"tokens":0,"totalSpins":0,"energy":0,"energyDayKey":null}'::jsonb);
  v_energy := least(1.0, ((case when v_musc then 1.0 else 0.0 end) + v_km_eq / 3.0) * 0.55);
  v_total_energy := (case when v_roulette->>'energyDayKey' = v_today_key then coalesce((v_roulette->>'energy')::numeric, 0) else 0 end) + v_energy;
  if v_total_energy >= 1.0 then
    v_tokens_earned := floor(v_total_energy)::integer;
    v_total_energy := v_total_energy - v_tokens_earned;
  end if;
  v_roulette := jsonb_set(v_roulette, '{tokens}', to_jsonb(coalesce((v_roulette->>'tokens')::integer, 0) + v_tokens_earned), true);
  v_roulette := jsonb_set(v_roulette, '{energy}', to_jsonb(round(v_total_energy::numeric, 4)), true);
  v_roulette := jsonb_set(v_roulette, '{energyDayKey}', to_jsonb(v_today_key), true);

  v_uni := coalesce(v_metrics->'universes', '{"activeExpeditions":{},"ownedCards":{},"equippedDeck":[]}'::jsonb);
  v_boost_ms := greatest(60000::bigint, round(((15.0 + least(4.0, (case when v_musc then 1.0 else 0.0 end) + v_km_eq / 2.5) * 15.0) * 60000.0))::bigint);
  if jsonb_typeof(v_uni->'activeExpeditions') = 'object' then
    for v_label in select key from jsonb_object_keys(v_uni->'activeExpeditions') key
    loop
      v_prev_ms := coalesce((v_uni->'activeExpeditions'->v_label->>'completesAt')::bigint, v_now_ms);
      if v_prev_ms > v_now_ms then
        v_next_ms := greatest(v_now_ms, v_prev_ms - v_boost_ms);
        v_uni := jsonb_set(v_uni, ARRAY['activeExpeditions', v_label, 'completesAt'], to_jsonb(v_next_ms), true);
        if v_next_ms <= v_now_ms then
          v_newly_ready := v_newly_ready + 1;
        end if;
      end if;
    end loop;
  end if;

  if v_stam_loss > 0 then v_guard := greatest(0, v_guard - 1); end if;
  if v_shadow > 0 then v_shadow := greatest(0, v_shadow - 1); end if;
  v_crit_guar := false;

  -- Cargas de Esforço Real & Passivas Tier 2 (Treino Físico válido)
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
    -- Gatilhos anti-fatiamento 2x/dia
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

  v_total_factor := least(20.0::numeric, (v_mins::numeric / 30.0) + (v_qs::numeric * 0.08));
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

  v_xp_gain := greatest(1, round(((26.0 * v_total_factor) * v_level_scale * greatest(1.0, v_catchup))::numeric)::integer);
  v_gold_gain := greatest(1, round(((6.0 * v_total_factor) * (1.0 + (v_attrs->>'per')::numeric * 0.02) * (case when v_profile.hero_class = 'treasure_hunter' then 1.2 when v_family = 'rogue' or v_profile.hero_class = 'herald' then 1.1 else 1.0 end) * (case when v_shadow > 0 then (case when v_profile.hero_class = 'treasure_hunter' then 1.3 else 1.15 end) else 1.0 end) * v_crit_mult * v_exhaust_mult * (1.0 + (v_deck->>'goldPct')::numeric / 100.0))::numeric)::integer);
  v_boss_dmg := greatest(1, round(((10.0 * v_total_factor) * (1.0 + (v_attrs->>'str')::numeric * 0.02 + (v_attrs->>'int')::numeric * 0.014 + (v_attrs->>'con')::numeric * 0.012 + (v_attrs->>'per')::numeric * 0.01) * (case when v_family = 'warrior' then 1.05 else 1.0 end) * v_overcharge_mult * v_level_scale * v_crit_mult * v_exhaust_mult * v_vuln_mult * (1.0 + (v_deck->>'bossDamagePct')::numeric / 100.0))::numeric)::integer);
  v_mp_gain := case when v_total_factor > 0 then greatest(1, floor(3.5 * least(4.0::numeric, v_total_factor))::integer) else 0 end;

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
  v_drop_roll := public.internal_drop_chance((v_attrs->>'per')::integer, (v_deck->>'dropChancePct')::numeric);
  if random()::numeric <= v_drop_roll then
    if random() < 0.5 then
      v_drop_kind := 'eggs'; v_drop_label := 'Ovo';
    else
      v_drop_kind := 'potions'; v_drop_label := 'Poção de Chocar';
    end if;
    v_stable := jsonb_set(v_stable, ARRAY[v_drop_kind], to_jsonb(coalesce((v_stable->>v_drop_kind)::integer, 0) + 1), true);
  end if;

  v_roulette := coalesce(v_metrics->'roulette', '{"tokens":0,"totalSpins":0,"energy":0,"energyDayKey":null}'::jsonb);
  v_energy := least(1.0, (v_total_factor / 2.0) * 0.45);
  v_total_energy := (case when v_roulette->>'energyDayKey' = v_today_key then coalesce((v_roulette->>'energy')::numeric, 0) else 0 end) + v_energy;
  if v_total_energy >= 1.0 then
    v_tokens_earned := floor(v_total_energy)::integer;
    v_total_energy := v_total_energy - v_tokens_earned;
  end if;
  v_roulette := jsonb_set(v_roulette, '{tokens}', to_jsonb(coalesce((v_roulette->>'tokens')::integer, 0) + v_tokens_earned), true);
  v_roulette := jsonb_set(v_roulette, '{energy}', to_jsonb(round(v_total_energy::numeric, 4)), true);
  v_roulette := jsonb_set(v_roulette, '{energyDayKey}', to_jsonb(v_today_key), true);

  v_uni := coalesce(v_metrics->'universes', '{"activeExpeditions":{},"ownedCards":{},"equippedDeck":[]}'::jsonb);
  v_boost_ms := greatest(60000::bigint, round(((15.0 + least(4.0, v_total_factor) * 15.0) * 60000.0))::bigint);
  if jsonb_typeof(v_uni->'activeExpeditions') = 'object' then
    for v_label in select key from jsonb_object_keys(v_uni->'activeExpeditions') key
    loop
      v_prev_ms := coalesce((v_uni->'activeExpeditions'->v_label->>'completesAt')::bigint, v_now_ms);
      if v_prev_ms > v_now_ms then
        v_next_ms := greatest(v_now_ms, v_prev_ms - v_boost_ms);
        v_uni := jsonb_set(v_uni, ARRAY['activeExpeditions', v_label, 'completesAt'], to_jsonb(v_next_ms), true);
        if v_next_ms <= v_now_ms then
          v_newly_ready := v_newly_ready + 1;
        end if;
      end if;
    end loop;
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

  -- Cargas de Esforço Real & Passivas Tier 2 em Estudo
  v_study_eq_mins := v_mins + round((v_qs * 2.4)::numeric)::integer;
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
  v_status_effects jsonb := '[]'::jsonb;
  v_party_effects jsonb := '[]'::jsonb;
  v_has_overcharge boolean := false;
  v_loot_lv_mult numeric;
  v_raw_dmg integer := 0;
  v_boss_dmg integer := 0;
  v_assist integer := 0;
  v_healed_hp integer := 0;
  v_gold_gain integer := 0;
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
  v_prev_inst_id text;
  v_ally record;
  v_ally_metrics jsonb;
  v_ally_mp_rec integer;
  v_ally_mp_add integer;
  v_new_party_effects jsonb;
  v_cur_val integer;
  v_has_effect boolean;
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
    end if;
  end if;

  select * into v_skill from public.game_skills where id = p_skill_id;
  if not found then raise exception 'UNKNOWN_SKILL'; end if;
  if v_skill.class_id <> v_profile.hero_class then raise exception 'SKILL_WRONG_CLASS'; end if;

  select * into v_cls from public.game_classes where id = v_profile.hero_class;
  v_family := coalesce(v_cls.family, public.internal_class_family(v_profile.hero_class));
  v_hybrid_mult := case when coalesce(v_cls.is_hybrid, false) then 0.90 else 1.0 end;
  v_skill_name := v_skill.name;
  v_daily_limit := v_skill.daily_limit;
  v_dmg_profile := v_skill.damage_profile;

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

  if p_skill_id in ('guild_wall', 'iron_refuge', 'restoring_light', 'redemption_flame', 'rallying_hymn') then
    select exists (
      select 1 from public.profiles
      where (id = v_uid or (v_party.id is not null and party_id = v_party.id)) and hp < max_hp
    ) into v_any_needs_heal;
    if not v_any_needs_heal and p_skill_id in ('guild_wall', 'restoring_light') then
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
    select exists (
      select 1 from jsonb_array_elements(v_status_effects) elem where elem->>'id' = 'arcane_overcharge'
    ) into v_has_overcharge;
  end if;

  v_skill_level_scale := public.internal_skill_level_scale(v_profile.level);
  v_skill_power_mult := public.internal_int_skill_power_mult(v_int, v_profile.hero_class);
  v_healer_heal_mult := case when v_family = 'healer' then 1.15 else 1.0 end;
  v_spec_assist_mult := case when v_profile.hero_class in ('knight', 'herald', 'elementalist') then 1.2 else 1.0 end;
  v_exhaust_mult := case when v_profile.hp <= 0 and not v_crit_guar and not v_has_overcharge then 0.7 else 1.0 end;
  v_vuln_mult := case when v_boss_vuln then 1.2 else 1.0 end;
  v_crit_chance := public.internal_crit_chance(v_profile.hero_class, v_str, v_per, v_shadow, (v_deck->>'critChancePct')::numeric);
  if v_profile.hero_class = 'ranger' then v_crit_chance := least(0.65, v_crit_chance + 0.10); end if;
  v_shadow_crit := (not v_crit_guar) and (random()::numeric < v_crit_chance);
  v_crit_mult := case
    when v_crit_guar then (case when v_family = 'warrior' then 1.9 else 1.75 end)
    when v_shadow_crit then (case when v_family = 'warrior' then 1.65 else 1.5 end)
    else 1.0
  end;

  v_fury_stacks := least(3, greatest(0, coalesce((v_metrics->>'furyStacks')::integer, 0)));
  if v_profile.hero_class = 'berserker' and v_fury_stacks > 0 then
    v_fury_mult := 1.0 + v_fury_stacks * 0.05;
  end if;

  v_hp := v_profile.hp;
  v_mp := v_profile.mp - v_mp_cost;
  v_gold := v_profile.gold - v_gold_cost;
  v_stable := coalesce(v_profile.stable, '{"eggs":0,"potions":0,"pets":{}}'::jsonb);

  case p_skill_id
    -- TIER 0 & TIER 1
    when 'improvised_strike' then
      v_raw_dmg := greatest(1, round(((8 + v_str * 0.6 + v_int * 0.3) * v_skill_level_scale * v_skill_power_mult * v_exhaust_mult * v_vuln_mult * v_crit_mult)::numeric)::integer);
      v_stam_mult := 0.9;
    when 'quick_breath' then
      v_healed_hp := least(v_profile.max_hp - v_hp, round(((10 + v_con * 0.6) * v_skill_power_mult * v_healer_heal_mult)::numeric)::integer);
      v_hp := v_hp + v_healed_hp;
    when 'shield_bash' then
      v_raw_dmg := greatest(1, round(((12 + v_con * 1.05 + v_str * 0.45) * v_skill_level_scale * v_skill_power_mult * v_exhaust_mult * v_vuln_mult * v_crit_mult)::numeric)::integer);
      v_stam_mult := 0.5;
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
      v_stam_mult := 0.9;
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
      v_assist := round((55 * v_skill_level_scale * v_skill_power_mult)::numeric)::integer;
      v_gold_gain := 12; v_gold := v_gold + v_gold_gain;
    when 'steel_charge' then
      v_raw_dmg := greatest(1, round(((16 + v_str * 1.1 + v_con * 0.65) * v_hybrid_mult * v_skill_level_scale * v_skill_power_mult * v_exhaust_mult * v_vuln_mult * v_crit_mult)::numeric)::integer);
      v_stam_mult := 0.6;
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
      v_stam_mult := 0.9;
    when 'blade_of_discipline' then
      v_crit_guar := true;
    when 'rupture_seal' then
      v_raw_dmg := greatest(1, round(((14 + v_str * 0.8 + v_int * 0.65) * v_hybrid_mult * v_skill_level_scale * v_skill_power_mult * v_exhaust_mult * v_vuln_mult * v_crit_mult)::numeric)::integer);
      v_apply_mr_shred := 35;
      v_assist := round((55 * v_skill_level_scale * v_skill_power_mult)::numeric)::integer;
      v_gold_gain := 12; v_gold := v_gold + v_gold_gain;
    when 'song_of_blades' then
      v_buff_bonus := least(9, greatest(6, round((6 + v_str * 0.05)::numeric)::integer));
      v_applied_buff_key := 'str';
      v_assist := round((55 * v_skill_level_scale * v_skill_power_mult)::numeric)::integer;
      v_gold_gain := 12; v_gold := v_gold + v_gold_gain;

    -- TIER 2 — ESCUDEIRO
    when 'bulwark_impact' then
      v_raw_dmg := greatest(1, round(((15 + v_con * 1.25 + v_str * 0.45) * v_skill_level_scale * v_skill_power_mult * v_exhaust_mult * v_vuln_mult * v_crit_mult)::numeric)::integer);
      v_stam_mult := 0.4;
      v_assist := round((35 * v_skill_level_scale * v_skill_power_mult)::numeric)::integer;
    when 'unyielding_aegis' then
      v_guard := 3;
      v_healed_hp := least(v_profile.max_hp - v_hp, 8); v_hp := v_hp + v_healed_hp;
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
      v_stam_mult := 0.55;
    when 'light_meditation' then
      v_guard := greatest(v_guard, 1);
    when 'restoring_light' then
      v_group_heal := least(300, greatest(1, round(((28 + v_con * 1.15 + v_int * 0.65) * v_hybrid_mult * v_healer_heal_mult * v_skill_power_mult)::numeric)::integer));
      v_healed_hp := least(v_profile.max_hp - v_hp, v_group_heal); v_hp := v_hp + v_healed_hp;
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
      v_stam_mult := 0.55;
    when 'anvil_vow' then
      v_crit_guar := true; v_guard := greatest(v_guard, 2);
    when 'redemption_flame' then
      v_group_heal := least(260, greatest(1, round(((20 + v_con * 1.0) * v_hybrid_mult * v_healer_heal_mult * v_skill_power_mult)::numeric)::integer));
      v_healed_hp := least(v_profile.max_hp - v_hp, v_group_heal); v_hp := v_hp + v_healed_hp;
      v_assist := round(((55 + v_con * 0.55) * v_skill_level_scale * v_skill_power_mult)::numeric)::integer;
      v_gold_gain := 12; v_gold := v_gold + v_gold_gain;
    when 'templar_oath' then
      v_buff_bonus := least(9, greatest(6, round((6 + v_con * 0.05)::numeric)::integer));
      v_applied_buff_key := 'con'; v_apply_sta_aura := true;
      v_assist := round((60 * v_skill_level_scale * v_skill_power_mult)::numeric)::integer;
      v_gold_gain := 12; v_gold := v_gold + v_gold_gain;
    when 'impact_chord' then
      v_raw_dmg := greatest(1, round(((14 + v_con * 0.95 + v_per * 0.7) * v_hybrid_mult * v_skill_level_scale * v_skill_power_mult * v_exhaust_mult * v_vuln_mult * v_crit_mult)::numeric)::integer);
      v_stam_mult := 0.55;
    when 'discipline_march' then
      v_guard := 3;
    when 'rallying_hymn' then
      v_group_heal := least(250, greatest(1, round(((18 + v_con * 0.95) * v_hybrid_mult * v_healer_heal_mult * v_skill_power_mult)::numeric)::integer));
      v_healed_hp := least(v_profile.max_hp - v_hp, v_group_heal); v_hp := v_hp + v_healed_hp;
      v_gold_gain := least(30, round((8 + v_per * 0.25)::numeric)::integer); v_gold := v_gold + v_gold_gain;
      v_assist := round(((55 + v_con * 0.55) * v_skill_level_scale * v_skill_power_mult * v_spec_assist_mult)::numeric)::integer;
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
      v_assist := round((55 * v_skill_level_scale * v_skill_power_mult)::numeric)::integer;
      v_gold_gain := 15; v_gold := v_gold + v_gold_gain;
    when 'piercing_shot' then
      v_raw_dmg := greatest(1, round(((15 + v_per * 1.25 + v_str * 0.65) * v_hybrid_mult * v_skill_level_scale * v_skill_power_mult * v_exhaust_mult * v_vuln_mult * v_crit_mult)::numeric)::integer);
      v_armor_pen := 0.25; v_stam_mult := 0.7;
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
        v_metrics := jsonb_set(v_metrics, '{fragments}', to_jsonb(coalesce((v_metrics->>'fragments')::integer, 0) + 2), true);
      end if;
    when 'shared_treasure' then
      v_buff_bonus := greatest(10, round((v_per * 0.18)::numeric)::integer);
      v_applied_buff_key := 'per';
      v_assist := round((55 * v_skill_level_scale * v_skill_power_mult)::numeric)::integer;
      v_gold_gain := 15; v_gold := v_gold + v_gold_gain;

    -- TIER 2 — NOVIÇO ARCANO
    when 'arcane_lance' then
      v_raw_dmg := greatest(1, round(((17 + v_int * 1.5 + v_per * 0.2) * 1.10 * v_skill_level_scale * v_skill_power_mult * (case when v_has_overcharge then 1.45 else 1.0 end) * v_exhaust_mult * v_vuln_mult * v_crit_mult)::numeric)::integer);
      v_stam_mult := 0.9;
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
      v_shadow := greatest(v_shadow, 3);
    when 'elemental_storm' then
      v_raw_dmg := greatest(1, round(((16 + v_int * 1.35 + v_per * 0.2) * v_skill_level_scale * v_skill_power_mult * v_exhaust_mult * v_vuln_mult * v_crit_mult)::numeric)::integer);
      v_stam_mult := 0.85;
    when 'elemental_attunement' then
      select coalesce(jsonb_agg(elem), '[]'::jsonb) into v_status_effects from jsonb_array_elements(v_status_effects) elem where elem->>'id' <> 'arcane_overcharge';
      v_status_effects := v_status_effects || jsonb_build_array(jsonb_build_object('id', 'arcane_overcharge', 'stacks', 1, 'value', 30, 'expiresOn', 'consumed'));
      v_metrics := jsonb_set(v_metrics, '{statusEffects}', v_status_effects, true);
      v_apply_blind := 30;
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
      v_stam_mult := 0.75;
    when 'battle_enchantment' then
      v_guard := 3;
    when 'war_siphon' then
      v_raw_dmg := greatest(1, round(((14 + v_int * 0.9 + v_str * 0.65) * v_hybrid_mult * v_skill_level_scale * v_skill_power_mult * v_exhaust_mult * v_vuln_mult * v_crit_mult)::numeric)::integer);
      v_healed_hp := least(v_profile.max_hp - v_hp, greatest(8, round((v_profile.max_hp * 0.12)::numeric)::integer));
      v_hp := v_hp + v_healed_hp;
      v_assist := round((40 * v_skill_level_scale * v_skill_power_mult)::numeric)::integer;
    when 'battle_rupture' then
      v_apply_arm_shred := 20; v_apply_mr_shred := 20;
      v_assist := round((60 * v_skill_level_scale * v_skill_power_mult)::numeric)::integer;
      v_gold_gain := 12; v_gold := v_gold + v_gold_gain;
  end case;

  -- Aplica Buffs de Grupo (com suporte a Buff Duplo & correção BUFF_MAXED)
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
    if not v_any_can_buff and not v_applied_vuln and not v_apply_sta_aura and v_group_mana = 0 then
      raise exception 'BUFF_MAXED';
    end if;
    v_buffs := jsonb_set(v_buffs, ARRAY[v_applied_buff_key], to_jsonb(v_next_buff_val), true);
    if v_applied_buff_key2 is not null then
      v_buffs := jsonb_set(v_buffs, ARRAY[v_applied_buff_key2], to_jsonb(v_next_buff_val2), true);
    end if;
    if v_applied_buff_amt <= 0 then v_applied_buff_amt := v_buff_bonus; end if;
  end if;

  -- Aplica Dano (ARM / RM / Dano Verdadeiro) & Contra-ataque
  if v_raw_dmg > 0 then
    v_boss_dmg := public.internal_apply_damage_profile(v_raw_dmg, v_dmg_profile, v_boss_arm, v_boss_rm, v_party_effects, v_armor_pen);
    v_boss_dmg := greatest(1, round((v_boss_dmg * (1.0 + ((v_deck->>'skillDamagePct')::numeric + (v_deck->>'bossDamagePct')::numeric) / 100.0))::numeric)::integer);
    v_shadow := greatest(0, v_shadow - 1);
    v_crit_guar := false;
    if v_has_overcharge then
      select coalesce(jsonb_agg(elem), '[]'::jsonb) into v_status_effects from jsonb_array_elements(v_status_effects) elem where elem->>'id' <> 'arcane_overcharge';
      v_metrics := jsonb_set(v_metrics, '{statusEffects}', v_status_effects, true);
    end if;
    if v_dodge_chance > 0 and random() < v_dodge_chance then
      v_dodged := true;
    elsif v_skill.kind = 'damage' then
      v_stam_loss := public.internal_compute_stamina_loss(
        v_boss_attack, v_boss_stage, v_con, v_profile.hero_class,
        v_boss_weak, v_guard, v_shadow, v_stam_mult,
        greatest(0.7::numeric, 1.0 - (v_deck->>'staminaMitigationPct')::numeric / 100.0),
        v_party_effects
      );
      v_hp := greatest(0, v_hp - v_stam_loss);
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

  update public.profiles
  set hp = v_hp, mp = v_mp, gold = v_gold, buffs = v_buffs, stable = v_stable, metrics = v_metrics
  where id = v_uid
  returning * into v_profile;

  if v_party.id is not null then
    -- Atualiza parties.status_effects (Highest Value Rule)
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
      update public.profiles set hp = least(max_hp, hp + v_group_heal) where party_id = v_party.id and id <> v_uid;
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
      update public.profiles
      set buffs = jsonb_set(
        case when v_applied_buff_key2 is not null then
          jsonb_set(coalesce(buffs, '{"str":0,"int":0,"con":0,"per":0}'::jsonb), ARRAY[v_applied_buff_key2], to_jsonb(least(25, coalesce((buffs->>v_applied_buff_key2)::integer, 0) + v_buff_bonus)), true)
        else coalesce(buffs, '{"str":0,"int":0,"con":0,"per":0}'::jsonb) end,
        ARRAY[v_applied_buff_key],
        to_jsonb(least(25, coalesce((buffs->>v_applied_buff_key)::integer, 0) + v_buff_bonus)),
        true
      )
      where party_id = v_party.id and id <> v_uid;
    end if;

    v_log_msg := '✨ ' || v_profile.username || ' usou ' || v_skill_name || '.';
    if v_group_heal > 0 then
      v_log_msg := '🤝 ' || v_profile.username || ' lançou ' || v_skill_name || ' (+' || v_group_heal || ' STA para toda a KTZ)!';
    elsif v_group_mana > 0 and v_applied_buff_key is null and not v_apply_paralyze then
      v_log_msg := '🤝 ' || v_profile.username || ' lançou ' || v_skill_name || ' (+' || v_group_mana || ' MP para os aliados)!';
    elsif v_applied_buff_key is not null then
      v_log_msg := '🤝 ' || v_profile.username || ' lançou ' || v_skill_name || ' (+' || v_applied_buff_amt || ' ' || upper(v_applied_buff_key) || ' para toda a KTZ)!';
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

-- 7. Conceder Pergaminho de Redestino (1x) para todas as contas já cadastradas
insert into public.player_grants (user_id, redestiny_scroll_available)
select id, true from public.profiles
on conflict (user_id) do update
  set redestiny_scroll_available = true;

-- 8. Sincronizar ARM e RM das Guildas (parties) ativas com o estágio atual
update public.parties p
set
  physical_armor = sub.physical_armor,
  magic_resist = sub.magic_resist
from (
  select pt.id, b.physical_armor, b.magic_resist
  from public.parties pt
  cross join lateral public.internal_progressive_boss(coalesce(pt.boss_stage, 1)) b
) sub
where p.id = sub.id;

-- 9. Atualizar trava de versão mínima para v3.0.0
insert into public.app_config (id, min_client_info)
values ('global', 'habitquest-ktz/3.0.0')
on conflict (id) do update
  set min_client_info = excluded.min_client_info,
      updated_at = now();
