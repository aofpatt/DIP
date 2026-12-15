-- Move SECURITY DEFINER RLS helpers outside exposed public API schema.
create schema if not exists private;
revoke all on schema private from public, anon;
grant usage on schema private to authenticated;

create or replace function private.is_tenant_member(target_tenant uuid)
returns boolean language sql stable security definer set search_path = public, pg_temp
as $fn$
  select exists (
    select 1 from public.tenant_memberships m
    join public.tenants t on t.id = m.tenant_id
    where m.tenant_id = target_tenant and m.user_id = (select auth.uid())
      and m.status = 'ACTIVE' and t.status = 'ACTIVE'
  )
$fn$;

create or replace function private.has_tenant_role(target_tenant uuid, allowed_roles text[])
returns boolean language sql stable security definer set search_path = public, pg_temp
as $fn$
  select exists (
    select 1 from public.tenant_memberships m
    join public.tenants t on t.id = m.tenant_id
    where m.tenant_id = target_tenant and m.user_id = (select auth.uid())
      and m.status = 'ACTIVE' and t.status = 'ACTIVE' and m.role = any(allowed_roles)
  )
$fn$;

create or replace function private.has_platform_grant(required_grant text)
returns boolean language sql stable security definer set search_path = public, pg_temp
as $fn$
  select exists (
    select 1 from public.platform_grants g
    where g.user_id = (select auth.uid()) and g.grant_code = required_grant
  )
$fn$;

revoke all on function private.is_tenant_member(uuid) from public, anon;
revoke all on function private.has_tenant_role(uuid,text[]) from public, anon;
revoke all on function private.has_platform_grant(text) from public, anon;
grant execute on function private.is_tenant_member(uuid) to authenticated;
grant execute on function private.has_tenant_role(uuid,text[]) to authenticated;
grant execute on function private.has_platform_grant(text) to authenticated;

drop policy tenants_read_member on public.tenants;
create policy tenants_read_member on public.tenants for select to authenticated using (private.is_tenant_member(id));

drop policy profiles_read_self on public.user_profiles;
create policy profiles_read_self on public.user_profiles for select to authenticated using (id = (select auth.uid()));

drop policy memberships_read_self_or_admin on public.tenant_memberships;
create policy memberships_read_self_or_admin on public.tenant_memberships for select to authenticated
using (user_id = (select auth.uid()) or private.has_tenant_role(tenant_id, array['UNIT_ADMIN']));

drop policy medicine_references_read_active on public.medicine_references;
drop policy medicine_references_platform_manage on public.medicine_references;
create policy medicine_references_read on public.medicine_references for select to authenticated
using (is_active or private.has_platform_grant('PLATFORM_ADMIN'));
create policy medicine_references_platform_insert on public.medicine_references for insert to authenticated
with check (private.has_platform_grant('PLATFORM_ADMIN'));
create policy medicine_references_platform_update on public.medicine_references for update to authenticated
using (private.has_platform_grant('PLATFORM_ADMIN')) with check (private.has_platform_grant('PLATFORM_ADMIN'));
create policy medicine_references_platform_delete on public.medicine_references for delete to authenticated
using (private.has_platform_grant('PLATFORM_ADMIN'));

drop policy tenant_medicines_read_member on public.tenant_medicines;
drop policy tenant_medicines_admin_manage on public.tenant_medicines;
create policy tenant_medicines_read_member on public.tenant_medicines for select to authenticated using (private.is_tenant_member(tenant_id));
create policy tenant_medicines_admin_insert on public.tenant_medicines for insert to authenticated
with check (private.has_tenant_role(tenant_id, array['UNIT_ADMIN']));
create policy tenant_medicines_admin_update on public.tenant_medicines for update to authenticated
using (private.has_tenant_role(tenant_id, array['UNIT_ADMIN'])) with check (private.has_tenant_role(tenant_id, array['UNIT_ADMIN']));
create policy tenant_medicines_admin_delete on public.tenant_medicines for delete to authenticated
using (private.has_tenant_role(tenant_id, array['UNIT_ADMIN']));

drop policy medicine_barcodes_read_member on public.medicine_barcodes;
drop policy medicine_barcodes_admin_manage on public.medicine_barcodes;
create policy medicine_barcodes_read_member on public.medicine_barcodes for select to authenticated using (private.is_tenant_member(tenant_id));
create policy medicine_barcodes_admin_insert on public.medicine_barcodes for insert to authenticated
with check (private.has_tenant_role(tenant_id, array['UNIT_ADMIN']));
create policy medicine_barcodes_admin_update on public.medicine_barcodes for update to authenticated
using (private.has_tenant_role(tenant_id, array['UNIT_ADMIN'])) with check (private.has_tenant_role(tenant_id, array['UNIT_ADMIN']));
create policy medicine_barcodes_admin_delete on public.medicine_barcodes for delete to authenticated
using (private.has_tenant_role(tenant_id, array['UNIT_ADMIN']));

drop policy stock_locations_read_member on public.stock_locations;
drop policy stock_locations_admin_manage on public.stock_locations;
create policy stock_locations_read_member on public.stock_locations for select to authenticated using (private.is_tenant_member(tenant_id));
create policy stock_locations_admin_insert on public.stock_locations for insert to authenticated
with check (private.has_tenant_role(tenant_id, array['UNIT_ADMIN']));
create policy stock_locations_admin_update on public.stock_locations for update to authenticated
using (private.has_tenant_role(tenant_id, array['UNIT_ADMIN'])) with check (private.has_tenant_role(tenant_id, array['UNIT_ADMIN']));
create policy stock_locations_admin_delete on public.stock_locations for delete to authenticated
using (private.has_tenant_role(tenant_id, array['UNIT_ADMIN']));

drop policy audit_read_admin on public.audit_events;
create policy audit_read_admin on public.audit_events for select to authenticated
using (tenant_id is not null and private.has_tenant_role(tenant_id, array['UNIT_ADMIN']));

drop function public.is_tenant_member(uuid);
drop function public.has_tenant_role(uuid,text[]);
drop function public.has_platform_grant(text);
