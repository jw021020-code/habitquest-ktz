# HabitQuest: KTZ - Know The Zero (`v2.0.2`)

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
- Projeto existente: execute [supabase/migrations/harden_security.sql](supabase/migrations/harden_security.sql) (idempotente) e [supabase/enforce_app_version.sql](supabase/enforce_app_version.sql) (`habitquest-ktz/2.0.2`).

## Verificações

```bash
npx tsc --noEmit
npm run lint
npm run build
```
