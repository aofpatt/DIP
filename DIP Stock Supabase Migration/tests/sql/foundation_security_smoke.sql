-- Run after migration as an administrator. These are structural/security smoke checks.
do $$
begin
  if not exists (select 1 from pg_tables where schemaname='public' and tablename='tenants' and rowsecurity) then
    raise exception 'tenants RLS is not enabled';
  end if;
  if not exists (select 1 from pg_tables where schemaname='public' and tablename='tenant_memberships' and rowsecurity) then
    raise exception 'tenant_memberships RLS is not enabled';
  end if;
  if not exists (select 1 from pg_tables where schemaname='public' and tablename='audit_events' and rowsecurity) then
    raise exception 'audit_events RLS is not enabled';
  end if;
  if exists (
    select 1 from pg_policies
    where schemaname='public'
      and tablename in ('tenants','tenant_memberships','tenant_medicines','medicine_barcodes','stock_locations','audit_events')
      and (qual = 'true' or with_check = 'true')
  ) then
    raise exception 'Unsafe blanket RLS policy detected';
  end if;
end $$;

select tablename, rowsecurity
from pg_tables
where schemaname='public'
order by tablename;

select tablename, policyname, cmd, roles, qual, with_check
from pg_policies
where schemaname='public'
order by tablename, policyname;
