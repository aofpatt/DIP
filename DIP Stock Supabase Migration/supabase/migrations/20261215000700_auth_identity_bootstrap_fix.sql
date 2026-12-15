-- Persist the internal Supabase Auth email so the tenant-code/username login
-- always signs in against the exact identity created during bootstrap.
alter table public.user_profiles add column auth_email text;
create unique index user_profiles_auth_email_uidx on public.user_profiles(auth_email) where auth_email is not null;

create or replace function public.complete_initial_bootstrap(
  p_unit_code text, p_tenant_name text, p_user_id uuid, p_username text, p_full_name text, p_auth_email text
) returns uuid language plpgsql security definer set search_path=public,pg_temp
as $fn$
declare v_tenant_id uuid;
begin
  if not exists (select 1 from public.bootstrap_state where id=1 and status='IN_PROGRESS') then
    raise exception 'BOOTSTRAP_NOT_CLAIMED';
  end if;
  if p_auth_email is null or p_auth_email !~ '@login\.dipstock\.invalid$' then
    raise exception 'INVALID_INTERNAL_AUTH_ID';
  end if;
  insert into public.tenants(unit_code,name,status,activated_at)
  values(upper(btrim(p_unit_code)),btrim(p_tenant_name),'ACTIVE',now())
  returning id into v_tenant_id;
  insert into public.user_profiles(id,full_name,status,auth_email)
  values(p_user_id,btrim(p_full_name),'ACTIVE',p_auth_email);
  insert into public.tenant_memberships(tenant_id,user_id,username,normalized_username,role,status)
  values(v_tenant_id,p_user_id,btrim(p_username),lower(btrim(p_username)),'UNIT_ADMIN','ACTIVE');
  insert into public.stock_locations(tenant_id,location_code,name,is_default,is_active)
  values(v_tenant_id,'MAIN','คลังหลัก',true,true);
  insert into public.tenant_settings(tenant_id) values(v_tenant_id);
  update public.bootstrap_state set status='COMPLETED',updated_at=now() where id=1;
  return v_tenant_id;
end $fn$;

revoke all on function public.complete_initial_bootstrap(text,text,uuid,text,text,text) from public,anon,authenticated;
grant execute on function public.complete_initial_bootstrap(text,text,uuid,text,text,text) to service_role;
