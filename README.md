# HabitQuest: KTZ - Know The Zero (`v3.0.0`)

Plataforma gamificada de acompanhamento de estudos, treinos e combate cooperativo contra Bosses com **Next.js 16**, **React 19**, **TypeScript** e **Supabase/Postgres**.

## Setup Local

```bash
npm install
npm run dev
```

Configure `.env.local` com base em `.env.local.example`:
- `NEXT_PUBLIC_SUPABASE_URL`
- `NEXT_PUBLIC_SUPABASE_ANON_KEY`

## Banco de Dados (Supabase)

- Novo projeto: execute [supabase/schema.sql](supabase/schema.sql) e [supabase/enforce_app_version.sql](supabase/enforce_app_version.sql) no SQL Editor do Supabase.
- Projeto existente: execute [supabase/migrations/release_v3_0_0.sql](supabase/migrations/release_v3_0_0.sql) (idempotente — já atualiza o cadeado de versão para `habitquest-ktz/3.0.0` e concede 1x Pergaminho de Redestino às contas existentes).

## Verificações

```bash
npx tsc --noEmit
npm run lint
npm run build
```
