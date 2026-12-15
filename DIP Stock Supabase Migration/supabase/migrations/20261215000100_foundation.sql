-- DIP Stock v1 foundation
-- Greenfield schema. Safe to apply to the verified empty project.
create extension if not exists pgcrypto;

create table public.tenants (
  id uuid primary key default gen_random_uuid(),
  unit_code text not null unique,
  name text not null,
  address text,
  status text not null default 'PENDING' check (status in ('PENDING','ACTIVE','SUSPENDED')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  activated_at timestamptz,
  constraint tenants_unit_code_format check (unit_code = upper(btrim(unit_code)) and length(unit_code) between 3 and 20)
);

create table public.user_profiles (
  id uuid primary key references auth.users(id) on delete restrict,
  full_name text not null,
  position text,
  status text not null default 'ACTIVE' check (status in ('ACTIVE','SUSPENDED','DEACTIVATED')),
  must_change_password boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  last_login_at timestamptz
);

create table public.tenant_memberships (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete restrict,
  user_id uuid not null references public.user_profiles(id) on delete restrict,
  username text not null,
  normalized_username text not null,
  role text not null check (role in ('UNIT_ADMIN','STAFF')),
  status text not null default 'ACTIVE' check (status in ('ACTIVE','SUSPENDED','DEACTIVATED')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deactivated_at timestamptz,
  unique (tenant_id, normalized_username),
  unique (tenant_id, user_id),
  constraint membership_username_normalized check (normalized_username = lower(btrim(username)) and length(normalized_username) between 3 and 64)
);
create index tenant_memberships_user_idx on public.tenant_memberships(user_id, status);

create table public.platform_grants (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.user_profiles(id) on delete restrict,
  grant_code text not null check (grant_code in ('PLATFORM_ADMIN')),
  granted_by uuid references public.user_profiles(id) on delete restrict,
  created_at timestamptz not null default now(),
  unique(user_id, grant_code)
);

create table public.medicine_references (
  id uuid primary key default gen_random_uuid(),
  reference_code text not null unique,
  generic_name text not null,
  display_name text not null,
  dosage_form text,
  strength text,
  category_code text,
  base_unit_code text not null,
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.tenant_medicines (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete restrict,
  medicine_reference_id uuid not null references public.medicine_references(id) on delete restrict,
  local_code text,
  local_name text,
  enabled boolean not null default true,
  min_stock numeric(14,3) not null default 0 check (min_stock >= 0),
  max_stock numeric(14,3) check (max_stock is null or max_stock >= min_stock),
  reorder_level numeric(14,3) check (reorder_level is null or reorder_level >= 0),
  allow_fractional boolean not null default false,
  current_average_cost numeric(16,4) not null default 0 check (current_average_cost >= 0),
  valuation_quantity numeric(16,3) not null default 0 check (valuation_quantity >= 0),
  notes text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique(tenant_id, medicine_reference_id),
  unique(tenant_id, local_code)
);
create index tenant_medicines_tenant_enabled_idx on public.tenant_medicines(tenant_id, enabled);

create table public.medicine_barcodes (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete restrict,
  tenant_medicine_id uuid not null references public.tenant_medicines(id) on delete restrict,
  barcode text not null,
  normalized_barcode text not null,
  barcode_type text not null default 'OTHER' check (barcode_type in ('GTIN','INTERNAL','OTHER')),
  is_primary boolean not null default false,
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  unique(tenant_id, normalized_barcode)
);
create index medicine_barcodes_medicine_idx on public.medicine_barcodes(tenant_medicine_id);

create table public.stock_locations (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete restrict,
  location_code text not null,
  name text not null,
  is_default boolean not null default false,
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique(tenant_id, location_code)
);
create unique index stock_locations_one_default_idx on public.stock_locations(tenant_id) where is_default and is_active;

create table public.audit_events (
  id bigint generated always as identity primary key,
  tenant_id uuid references public.tenants(id) on delete restrict,
  actor_user_id uuid references public.user_profiles(id) on delete restrict,
  actor_kind text not null default 'USER' check (actor_kind in ('USER','SYSTEM','PLATFORM')),
  action_code text not null,
  entity_type text not null,
  entity_id text,
  before_data jsonb,
  after_data jsonb,
  request_id uuid,
  source text not null default 'WEB',
  created_at timestamptz not null default now()
);
create index audit_events_tenant_created_idx on public.audit_events(tenant_id, created_at desc);

create table public.auth_security_events (
  id bigint generated always as identity primary key,
  tenant_id uuid references public.tenants(id) on delete restrict,
  normalized_username text,
  event_code text not null,
  source_fingerprint text,
  created_at timestamptz not null default now()
);
create index auth_security_events_created_idx on public.auth_security_events(created_at desc);
create index auth_security_events_account_idx on public.auth_security_events(tenant_id, normalized_username, created_at desc);

create or replace function public.login_source_is_limited(
  p_tenant_id uuid, p_normalized_username text, p_source_fingerprint text
) returns boolean
language sql stable security definer set search_path = public, pg_temp
as $fn$
  select
    (select count(*) from public.auth_security_events e
      where e.event_code = 'LOGIN_FAILED'
        and e.tenant_id is not distinct from p_tenant_id
        and e.normalized_username = p_normalized_username
        and e.source_fingerprint = p_source_fingerprint
        and e.created_at > now() - interval '15 minutes') >= 8
    or
    (select count(*) from public.auth_security_events e
      where e.event_code = 'LOGIN_FAILED'
        and e.source_fingerprint = p_source_fingerprint
        and e.created_at > now() - interval '15 minutes') >= 60
$fn$;

create or replace function public.record_login_failure(
  p_tenant_id uuid, p_normalized_username text, p_source_fingerprint text
) returns void
language sql security definer set search_path = public, pg_temp
as $fn$
  insert into public.auth_security_events(tenant_id, normalized_username, event_code, source_fingerprint)
  values (p_tenant_id, p_normalized_username, 'LOGIN_FAILED', p_source_fingerprint)
$fn$;

revoke all on function public.login_source_is_limited(uuid,text,text) from public, anon, authenticated;
revoke all on function public.record_login_failure(uuid,text,text) from public, anon, authenticated;
grant execute on function public.login_source_is_limited(uuid,text,text) to service_role;
grant execute on function public.record_login_failure(uuid,text,text) to service_role;

create or replace function public.set_updated_at()
returns trigger language plpgsql set search_path = public, pg_temp
as $fn$$ begin new.updated_at = now(); return new; end $fn$;

create trigger tenants_updated_at before update on public.tenants for each row execute function public.set_updated_at();
create trigger user_profiles_updated_at before update on public.user_profiles for each row execute function public.set_updated_at();
create trigger tenant_memberships_updated_at before update on public.tenant_memberships for each row execute function public.set_updated_at();
create trigger medicine_references_updated_at before update on public.medicine_references for each row execute function public.set_updated_at();
create trigger tenant_medicines_updated_at before update on public.tenant_medicines for each row execute function public.set_updated_at();
create trigger stock_locations_updated_at before update on public.stock_locations for each row execute function public.set_updated_at();

create or replace function public.is_tenant_member(target_tenant uuid)
returns boolean language sql stable security definer set search_path = public, pg_temp
as $fn$$ select exists (
  select 1 from public.tenant_memberships m
  join public.tenants t on t.id = m.tenant_id
  where m.tenant_id = target_tenant and m.user_id = auth.uid()
    and m.status = 'ACTIVE' and t.status = 'ACTIVE'
) $fn$;

create or replace function public.has_tenant_role(target_tenant uuid, allowed_roles text[])
returns boolean language sql stable security definer set search_path = public, pg_temp
as $fn$$ select exists (
  select 1 from public.tenant_memberships m
  join public.tenants t on t.id = m.tenant_id
  where m.tenant_id = target_tenant and m.user_id = auth.uid()
    and m.status = 'ACTIVE' and t.status = 'ACTIVE' and m.role = any(allowed_roles)
) $fn$;

create or replace function public.has_platform_grant(required_grant text)
returns boolean language sql stable security definer set search_path = public, pg_temp
as $fn$$ select exists (
  select 1 from public.platform_grants g
  where g.user_id = auth.uid() and g.grant_code = required_grant
) $fn$;

revoke all on function public.is_tenant_member(uuid) from public;
revoke all on function public.has_tenant_role(uuid,text[]) from public;
revoke all on function public.has_platform_grant(text) from public;
grant execute on function public.is_tenant_member(uuid) to authenticated;
grant execute on function public.has_tenant_role(uuid,text[]) to authenticated;
grant execute on function public.has_platform_grant(text) to authenticated;

alter table public.tenants enable row level security;
alter table public.user_profiles enable row level security;
alter table public.tenant_memberships enable row level security;
alter table public.platform_grants enable row level security;
alter table public.medicine_references enable row level security;
alter table public.tenant_medicines enable row level security;
alter table public.medicine_barcodes enable row level security;
alter table public.stock_locations enable row level security;
alter table public.audit_events enable row level security;
alter table public.auth_security_events enable row level security;

create policy tenants_read_member on public.tenants for select to authenticated using (public.is_tenant_member(id));
create policy profiles_read_self on public.user_profiles for select to authenticated using (id = auth.uid());
create policy memberships_read_self_or_admin on public.tenant_memberships for select to authenticated
using (user_id = auth.uid() or public.has_tenant_role(tenant_id, array['UNIT_ADMIN']));
create policy medicine_references_read_active on public.medicine_references for select to authenticated using (is_active);
create policy medicine_references_platform_manage on public.medicine_references for all to authenticated
using (public.has_platform_grant('PLATFORM_ADMIN')) with check (public.has_platform_grant('PLATFORM_ADMIN'));
create policy tenant_medicines_read_member on public.tenant_medicines for select to authenticated using (public.is_tenant_member(tenant_id));
create policy tenant_medicines_admin_manage on public.tenant_medicines for all to authenticated
using (public.has_tenant_role(tenant_id, array['UNIT_ADMIN'])) with check (public.has_tenant_role(tenant_id, array['UNIT_ADMIN']));
create policy medicine_barcodes_read_member on public.medicine_barcodes for select to authenticated using (public.is_tenant_member(tenant_id));
create policy medicine_barcodes_admin_manage on public.medicine_barcodes for all to authenticated
using (public.has_tenant_role(tenant_id, array['UNIT_ADMIN'])) with check (public.has_tenant_role(tenant_id, array['UNIT_ADMIN']));
create policy stock_locations_read_member on public.stock_locations for select to authenticated using (public.is_tenant_member(tenant_id));
create policy stock_locations_admin_manage on public.stock_locations for all to authenticated
using (public.has_tenant_role(tenant_id, array['UNIT_ADMIN'])) with check (public.has_tenant_role(tenant_id, array['UNIT_ADMIN']));
create policy audit_read_admin on public.audit_events for select to authenticated
using (tenant_id is not null and public.has_tenant_role(tenant_id, array['UNIT_ADMIN']));
-- No browser write policies for audit/security events, profiles, memberships or grants.

grant select on public.tenants, public.user_profiles, public.tenant_memberships, public.medicine_references,
  public.tenant_medicines, public.medicine_barcodes, public.stock_locations, public.audit_events to authenticated;
grant insert (tenant_id, medicine_reference_id, local_code, local_name, enabled, min_stock, max_stock, reorder_level, allow_fractional, notes)
  on public.tenant_medicines to authenticated;
grant update (local_code, local_name, enabled, min_stock, max_stock, reorder_level, allow_fractional, notes)
  on public.tenant_medicines to authenticated;
grant insert, update, delete on public.medicine_barcodes, public.stock_locations to authenticated;
grant select, insert, update, delete on public.medicine_references to authenticated;
grant usage, select on sequence public.audit_events_id_seq, public.auth_security_events_id_seq to service_role;

-- One-time owner bootstrap gate. It is inaccessible to browser roles.
create table public.bootstrap_state (
  id smallint primary key check (id = 1),
  status text not null check (status in ('IN_PROGRESS','COMPLETED')),
  updated_at timestamptz not null default now()
);
alter table public.bootstrap_state enable row level security;

create or replace function public.claim_initial_bootstrap()
returns boolean language plpgsql security definer set search_path = public, pg_temp
as $fn$$
declare inserted_id smallint;
begin
  insert into public.bootstrap_state(id, status) values (1, 'IN_PROGRESS')
  on conflict (id) do nothing returning id into inserted_id;
  return inserted_id is not null;
end $fn$;

create or replace function public.release_initial_bootstrap()
returns void language sql security definer set search_path = public, pg_temp
as $fn$$ delete from public.bootstrap_state where id = 1 and status = 'IN_PROGRESS' $fn$;

create or replace function public.complete_initial_bootstrap(
  p_unit_code text, p_tenant_name text, p_user_id uuid, p_username text, p_full_name text
) returns uuid language plpgsql security definer set search_path = public, pg_temp
as $fn$$
declare tenant_id uuid;
begin
  if not exists (select 1 from public.bootstrap_state where id = 1 and status = 'IN_PROGRESS') then
    raise exception 'Bootstrap is not claimed';
  end if;
  insert into public.tenants(unit_code, name, status, activated_at)
    values (upper(btrim(p_unit_code)), btrim(p_tenant_name), 'ACTIVE', now())
    returning id into tenant_id;
  insert into public.user_profiles(id, full_name, status)
    values (p_user_id, btrim(p_full_name), 'ACTIVE');
  insert into public.tenant_memberships(tenant_id, user_id, username, normalized_username, role, status)
    values (tenant_id, p_user_id, btrim(p_username), lower(btrim(p_username)), 'UNIT_ADMIN', 'ACTIVE');
  insert into public.stock_locations(tenant_id, location_code, name, is_default, is_active)
    values (tenant_id, 'MAIN', 'คลังหลัก', true, true);
  update public.bootstrap_state set status = 'COMPLETED', updated_at = now() where id = 1;
  return tenant_id;
end $fn$;

revoke all on function public.claim_initial_bootstrap() from public, anon, authenticated;
revoke all on function public.release_initial_bootstrap() from public, anon, authenticated;
revoke all on function public.complete_initial_bootstrap(text,text,uuid,text,text) from public, anon, authenticated;
grant execute on function public.claim_initial_bootstrap() to service_role;
grant execute on function public.release_initial_bootstrap() to service_role;
grant execute on function public.complete_initial_bootstrap(text,text,uuid,text,text) to service_role;
