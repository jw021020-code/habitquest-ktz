# HabitQuest KTZ — Project Context

> Arquivo de referência rápida para novos chats. Leia este arquivo primeiro para se localizar sem precisar varrer a codebase inteira.

## 1. Visão Geral & Infraestrutura
- **Projeto:** HabitQuest KTZ — RPG gamificado de estudos e treinos da guilda KTZ.
- **Stack:** Next.js 16 (Turbopack) + React + TypeScript + Tailwind CSS + Supabase (Auth, Postgres, Realtime) + Vercel.
- **Diretório do Repo:** `c:\Users\BioBryy\Desktop\REA Project\app`
- **Produção:** `https://habitquest-ktz.vercel.app` (versão em `/api/version`)
- **Git Remote:** `https://github.com/jw021020-code/habitquest-ktz.git` (`main` faz auto-deploy na Vercel)
- **Supabase SQL Editor:** `https://supabase.com/dashboard/project/yxshlrzuosimxbkpdpjz/sql/new`

## 2. Versão Atual & Releases Recentes
- **Versão em Produção:** `v1.2.4` (`APP_VERSION = '1.2.4'`)
- **`v1.2.4`** — Novos universos ativos: `U.A. High School (Boku no Hero)` e `Aureole (Frieren)` (9 universos ativos + 1 Em Breve, 180 cartas Nível 1 em WebP, grid responsivo 2×5).
- **`v1.2.0`** — Exploração de Universos & Coleção de Cartas (7 universos ativos, 140 cartas Nível 1 em WebP, `U.A. High School` como *Coming Soon*, engine de 8h/carta até 3 cartas, RNG 2 estágios `48/28/15/7/2%`, Deck Ativo de 3 cartas com bônus reais sem XP extra).
- **`v1.2.1`** — Campo `Matéria` opcional em Estudos (`Teoria` e `Questões`) com fallback via `getStudyDisplayTitle(entry)`.
- **`v1.2.2`** — Sync confiável de Skills Coletivas (online/offline via `party_messages` + deduplicação em `HeroMetrics`) e badges visuais de Buffs da KTZ e Debuffs no Boss.
- **`v1.2.3`** — Concessão pontual de `Treinamento Muscular (Mensal)` em `2026-11` para `Milca` e `zxmcz` (`hasNov2026WorkoutGrant`) + fix em `canClaimMonthlyBonus` (`MONTHLY_QUESTS_POOL.length` = 4).

## 3. Mapa de Arquivos Principais
- **Orquestrador principal:** `src/app/page.tsx`
- **Versão & trava mínima:** `src/lib/version.ts` e `supabase/enforce_app_version.sql`
- **Camada Supabase:** `src/lib/supabase/data.ts` (incluindo `loadOnlineBundle`, `refreshPartyFromServer`, `fetchLatestPartyMessages`)
- **Regras do Jogo (`src/lib/game/`):**
  - `formulas.ts` — stats, combate, bônus de deck e modificadores do Boss
  - `party-effects.ts` — parser e reconciliação idempotente das 7 skills coletivas da KTZ (`PARTY_BUFF_CAP = 25`)
  - `quests.ts` — missões diárias/semanais/mensais, totais de período e baú mensal
  - `achievements.ts` — `HeroMetrics` (inclui `lastAppliedPartyEffectAt` e `appliedPartyEffectIds`)
  - `universes.ts` & `universes-catalog.json` — sistema de exploração e catálogo de cartas
- **UI Principal (`src/components/`):**
  - `HabiticaHeader.tsx` — cabeçalho do herói, barras, deck ativo e badges de buff/debuff
  - `PartyPanel.tsx` — painel da guilda KTZ, boss, debuffs ativos e chat/log
  - `SkillsBar.tsx` — barra de habilidades e indicadores de buffs ativos
  - `StudyLogCard.tsx` — registro de estudos (`Teoria` / `Questões`)
  - `UniversesPanel.tsx` — exploração de universos e coleção de cartas
  - `MemberProfileModal.tsx` — perfil de membros da guilda

## 4. Regras de Arquitetura & Armadilhas Conhecidas
- **Supabase RLS em `profiles`:** Apenas `auth.uid() = id` pode atualizar a própria linha. Efeitos entre jogadores (ex: skills coletivas) devem ser publicados em `party_messages` e reconciliados no client de cada jogador com deduplicação em `profiles.metrics` (JSONB).
- **Next.js 16 `cacheComponents`:** Client components que usam `Date.now()` devem inicializar o estado com `null` e popular dentro de `useEffect` para não quebrar o prerender estático.
- **Ambiente Windows/PowerShell:** `rg` não está instalado; usar `Select-String` no PowerShell.
- **Testes rápidos em Node:** Ao rodar scripts TS com `node --experimental-strip-types`, usar `import type { ... }` para tipos.

## 5. Convenções de Deploy & Comunicação
- **Idioma:** Responder sempre em **português**, de forma direta e concisa.
- **Version Lock:** Em todo deploy de produção, atualizar `APP_VERSION` em `src/lib/version.ts` e `min_client_info` em `supabase/enforce_app_version.sql`, e entregar o comando SQL de 1 linha para o usuário rodar no Supabase:
  ```sql
  update public.app_config set min_client_info = 'habitquest-ktz/<VERSAO>', updated_at = now() where id = 'global';
  ```
- **Patch Notes:** Sempre formatar pronto para copiar e colar no **WhatsApp** (`*negrito*`, `_itálico_`, emojis limpos, sem títulos com `#`) e incluir `https://habitquest-ktz.vercel.app`.
- **Economia de Limite:** Agrupar edições, evitar reler arquivos grandes sem necessidade e pular verificação de timer da Vercel salvo se solicitado.
