create table public.bootstrap_credentials (
 id smallint primary key check(id=1),
 secret_hash text not null,
 created_at timestamptz not null default now()
);
alter table public.bootstrap_credentials enable row level security;
revoke all on public.bootstrap_credentials from public,anon,authenticated;
create or replace function public.verify_initial_bootstrap_secret(p_secret text)
returns boolean language sql stable security definer set search_path=public,pg_temp
as $fn$
 select exists(select 1 from public.bootstrap_credentials c
  where c.id=1 and c.secret_hash=encode(extensions.digest(convert_to(coalesce(p_secret,''),'UTF8'),'sha256'),'hex'))
 and not exists(select 1 from public.bootstrap_state where id=1)
$fn$;
revoke all on function public.verify_initial_bootstrap_secret(text) from public,anon,authenticated;
grant execute on function public.verify_initial_bootstrap_secret(text) to service_role;
