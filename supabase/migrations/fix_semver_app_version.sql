-- Corrige a checagem de versão mínima para comparação semântica (>=)
-- em vez de igualdade exata (=), permitindo versões mais novas (ex.: 2.1.1, 2.1.2).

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

-- Mantém versão mínima em 2.1.0 para destravar imediatamente 2.1.1+ e futuras versões.
insert into public.app_config (id, min_client_info)
values ('global', 'habitquest-ktz/2.1.0')
on conflict (id) do update
set min_client_info = excluded.min_client_info,
    updated_at = now();
