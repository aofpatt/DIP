create policy platform_grants_read_self on public.platform_grants for select to authenticated using(user_id=(select auth.uid()));
grant select on public.platform_grants to authenticated;
