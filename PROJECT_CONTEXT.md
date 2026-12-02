# HabitQuest KTZ — Project Context (`v3.0.0`)

## Visão Geral
Aplicação gamificada de estudos e treinamento físico para a guilda **KTZ - Know The Zero**, inspirada no Habitica e construída com **Next.js 16**, **React 19**, **TypeScript**, **Tailwind CSS** e **Supabase/Postgres** (auth + Realtime + RPCs `SECURITY DEFINER`).

## Arquitetura Server-Authoritative (`v2.0.2` → `v2.1.0`)
- **RLS & Privilégios em [supabase/schema.sql](file:///c:/Users/BioBryy/Desktop/REA%20Project/app/supabase/schema.sql) e [supabase/migrations/harden_security.sql](file:///c:/Users/BioBryy/Desktop/REA%20Project/app/supabase/migrations/harden_security.sql):**
  - `profiles`: usuários autenticados possuem `UPDATE` apenas em cosméticos (`appearance`, `costume`, `use_costume`); toda progressão (`level`, `xp`, `gold`, `hp`, `mp`, `metrics`, `inventory`, `stable`, `study_entries`, `workout_entries`, `username`) é protegida por trigger `protect_profile_progression()`.
  - `parties`: somente RPCs `SECURITY DEFINER` alteram estado do Boss, estágio (`boss_instance_id`), debuffs persistidos (`boss_vulnerable`, `boss_weakened`) e `status_effects`.
  - `party_messages`: inserção direta do cliente permitida apenas para `kind = 'chat'` e `auth.uid() = user_id`; mensagens `system` são geradas exclusivamente pelas RPCs do servidor.
  - `party_boss_defeats`, `boss_contributions` e `player_grants`: somente leitura para membros/próprio UUID; concessões e compensações vinculadas a `auth.uid()` (sem verificação por `username`).
  - Cadastro requer `invite_code` válido no trigger `handle_new_user()` e `enforce_min_app_version()` exige `'habitquest-ktz/3.0.0'`.
- **Evoluções Tier 2 & Reformulação de Combate (`v3.0.0`):**
  - **13 Especializações Tier 2 (Nível 15 + Provação da Classe)**: 3 ou 4 ramos por classe base (*Berserker*, *Cavaleiro*, *Espada Arcana*; *Guardião*, *Oráculo*, *Templário*, *Arauto*; *Assassino*, *Atirador*, *Caçador de Tesouros*; *Conjurador Arcano*, *Elementalista*, *Mago de Guerra*), totalizando **68 habilidades** (4 slots por classe) + Passiva Base + Passiva de Especialização.
  - **Afinidade Dual & Taxa Híbrida**: Classes híbridas recebem `+50%` de afinidade de equipamentos em duas famílias (`gear_families`) e aplicam *Hybrid Tax* (`0.90x`) no escalonamento base de skills.
  - **Combate ARM / RM & Cargas de Esforço**: Os 101 Bosses possuem arquétipos (`armored`, `arcane`, `balanced`, `colossus`) com `physical_armor` e `magic_resist` progressivos (`100 / (100 + Def)`). Estudos e Treinos reais permanecem Neutros (`0%` mitigação) e geram **Cargas de Esforço** (`effortCharges`, máx. `2/dia`) para habilitar **Dano Verdadeiro** nas 3 Puras de DPS.
  - **Debuffs Táticos & Contra-ataque Recalibrado**: `armor_shred` (`-35%`), `mr_shred` (`-35%`), Quebra Híbrida (`-20%/-20%`), `boss_vulnerable` (`+20%`), `boss_weakened` (`-25%`), `boss_paralyzed` (3 ações + imunidade) e `boss_blinded` (`25%/30%`) sob *Highest Value Rule*. Contra-ataque recalibrado (`RawThreat = (bossAttack * 1.20 + min(100, stage) * 0.22) * onboardingMult`) com `effortScale` limitado a `1.50`.
  - **Provação da Classe & Pergaminho de Redestino**: RPCs `start_class_trial`, `cancel_class_trial`, `complete_class_trial` e `use_redestiny_scroll` (`1x` gratuito para contas existentes, preservando Nível/XP/Inventário/Cartas/Mascotes).
- **Rework de Classes, Atributos e Economia de Mana (`v2.1.0`):**
  - **Economia de Mana Equilibrada**: ganho de MP em Estudos (`3.5 * min(4, totalFactor)`) e Treinos (`5` Musculação + `2..9` Cárdio) é **igual para todas as classes** (desacoplado de INT e sem teto diário). `max_mp = 50 + level + floor(INT * 0.5)`. Check-in (`+15 MP`), Level Up (`+20 MP`, `+25` Noviço) e Vitória de Boss (`+15 MP`, `+20` Noviço) usam restaurações fixas.
  - **Atributos com Curvas Suaves**: `STR` (dano bruto + crítico `+0.35%/pt`), `INT` (Poder de Skill até `+60%`, Eficiência Arcana até `-15%` custo de MP, `+0.5 Max MP/pt`), `CON` (`+2 Max Estamina/pt` + mitigação suave até `-75%`), `PER` (`+2% Ouro/pt`, `+0.40%/pt` crítico, drop suave até `50%`).
  - **4 Classes Base & Passivas**: `game_classes` (`family`, `tier`, `parent_class_id`) e `game_skills` no SQL + [classes.ts](file:///c:/Users/BioBryy/Desktop/REA%20Project/app/src/lib/game/classes.ts). Passivas: **Espadachim** (*Fúria do Combate*: `+5%` dano em atividades, `+15%` dano crítico), **Escudeiro** (*Vontade Inabalável*: `-15%` perda de STA, `+15%` cura), **Batedor** (*Instinto de Caça*: `+10%` Ouro, `+5%` crítico), **Noviço Arcano** (*Mente Disciplinada*: `+12%` Poder de Skills, `+5 MP` extra em Level Up/Boss).
  - **Skills com 4 Pilares & Prévia em Tempo Real**: Todas as skills ofensivas escalam com `skillLevelScale` + `INT` + crítico natural; cada classe possui uma skill de preparação de atividade real (*Fúria do Treino*, *Voto do Guardião*, *Passos Sombrios*, *Sobrecarga Arcana* via `statusEffects`); cards em [SkillsBar.tsx](file:///c:/Users/BioBryy/Desktop/REA%20Project/app/src/components/SkillsBar.tsx) exibem números reais calculados antes da conjuração.
  - **Orbe do Renascimento**: Trava atualizada para **Nível 50** (`REBIRTH_MIN_LEVEL = 50`).
- **Exploração de Universos (`v2.0.3`):** `12` universos ativos (`240` cartas Nível 1 em WebP) + `1` slot Em Breve (`?`) em `lg:grid-cols-4`, incluindo `O Eclipse (Berserk)`, `Sede da Fairy Tail (Fairy Tail)` e `As 12 Casas do Zodíaco (Cavaleiros do Zodíaco)`.
- **Relógio do Servidor & Validação:**
  - `get_server_now()` (Postgres) e [src/app/api/time/route.ts](file:///c:/Users/BioBryy/Desktop/REA%20Project/app/src/app/api/time/route.ts) ancoram o tempo no frontend para Check-in, Roleta, Missões e Expedição de Universos (`lastTickAt` nunca aceita timestamp futuro).
  - Estudos (`480 min` / `250 questões` por registro; `960 min` / `600 questões`/dia) e Treinos (validação física de pace/velocidade/HIIT + `1x/dia` Musculação sem exigência de duração) validados tanto na UI quanto nas RPCs.
- **Lojas, Forja & Recálculo:**
  - Itens comprados na loja são registrados em `purchasedShopIds` para impedir recompra após desfragmentação na Forja.
  - Catch-Up usa `peakLevel` e o Renascimento concede bônus de ouro inédito apenas na 1ª vez.
  - Recálculo imediato de `max_hp` (CON) e `max_mp` (INT) ao alterar atributos/equipamentos/cartas.
