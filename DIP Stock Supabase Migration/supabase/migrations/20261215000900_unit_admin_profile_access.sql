drop policy profiles_read_self on public.user_profiles;
create policy profiles_read_self_or_unit_admin on public.user_profiles for select to authenticated
using (
  id=(select auth.uid())
  or exists (
    select 1 from public.tenant_memberships m
    where m.user_id=public.user_profiles.id
      and private.has_tenant_role(m.tenant_id,array['UNIT_ADMIN'])
  )
);

create policy tenants_update_unit_admin on public.tenants for update to authenticated
using(private.has_tenant_role(id,array['UNIT_ADMIN']))
with check(private.has_tenant_role(id,array['UNIT_ADMIN']));
grant update(name,address) on public.tenants to authenticated;
