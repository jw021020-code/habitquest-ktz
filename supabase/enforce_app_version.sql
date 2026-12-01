-- Cadeado Server-Side de Versão Mínima do HabitQuest KTZ
-- Execute este script no SQL Editor do Supabase APÓS o deploy na Vercel.
-- Ele bloqueia qualquer gravação (INSERT/UPDATE) vinda de clientes em abas antigas.

create table if not exists public.app_config (
  id text primary key,
  min_client_info text not null,
  updated_at timestamptz not null default now()
);

insert into public.app_config (id, min_client_info)
values ('global', 'habitquest-ktz/2.1.0')
on conflict (id) do update
set min_client_info = excluded.min_client_info,
    updated_at = now();

alter table public.app_config enable row level security;

drop policy if exists "Allow read app_config" on public.app_config;
create policy "Allow read app_config"
  on public.app_config
  for select
  to authenticated, anon
  using (true);

create or replace function public.internal_parse_app_semver(p_header text)
returns integer[]
language plpgsql
immutable
as $$
declare
  v_tok text;
  v_ver_str text;
  v_parts text[];
begin
  if coalesce(p_header, '') = '' then
    return null;
  end if;

  foreach v_tok in array string_to_array(replace(p_header, ',', ' '), ' ')
  loop
    if v_tok like 'habitquest-ktz/%' then
      v_ver_str := substring(v_tok from length('habitquest-ktz/') + 1);
      v_ver_str := regexp_replace(v_ver_str, '[^0-9.].*$', '');
      if v_ver_str = '' then
        return null;
      end if;
      v_parts := string_to_array(v_ver_str, '.');
      return ARRAY[
        coalesce(nullif(v_parts[1], '')::integer, 0),
        coalesce(nullif(v_parts[2], '')::integer, 0),
        coalesce(nullif(v_parts[3], '')::integer, 0),
        coalesce(nullif(v_parts[4], '')::integer, 0)
      ];
    end if;
  end loop;

  return null;
exception when others then
  return null;
end;
$$;

create or replace function public.enforce_min_app_version()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  req_headers json;
  client_info text;
  expected_info text;
  v_client_ver integer[];
  v_expected_ver integer[];
begin
  -- Só bloqueia requisições vindas de usuários logados via API (auth.role() = 'authenticated');
  -- nunca bloqueia SQL manual no Dashboard do Supabase.
  if coalesce(auth.role(), '') <> 'authenticated' then
    return new;
  end if;

  select min_client_info
    into expected_info
    from public.app_config
   where id = 'global';

  if expected_info is null then
    return new;
  end if;

  req_headers := coalesce(nullif(current_setting('request.headers', true), ''), '{}')::json;
  client_info := coalesce(req_headers->>'x-client-info', '');

  v_expected_ver := public.internal_parse_app_semver(expected_info);
  v_client_ver := public.internal_parse_app_semver(client_info);

  if v_expected_ver is not null then
    if v_client_ver is null or v_client_ver < v_expected_ver then
      raise exception 'APP_OUTDATED: Versão desatualizada (%). Recarregue a página para atualizar para % ou superior.', client_info, expected_info;
    end if;
  elsif not (expected_info = any(string_to_array(replace(client_info, ',', ' '), ' '))) then
    raise exception 'APP_OUTDATED: Versão desatualizada (%). Recarregue a página para atualizar para %.', client_info, expected_info;
  end if;

  return new;
end;
$$;

drop trigger if exists trg_enforce_version_profiles on public.profiles;
create trigger trg_enforce_version_profiles
  before insert or update on public.profiles
  for each row execute function public.enforce_min_app_version();

drop trigger if exists trg_enforce_version_parties on public.parties;
create trigger trg_enforce_version_parties
  before insert or update on public.parties
  for each row execute function public.enforce_min_app_version();

drop trigger if exists trg_enforce_version_party_messages on public.party_messages;
create trigger trg_enforce_version_party_messages
  before insert or update on public.party_messages
  for each row execute function public.enforce_min_app_version();
