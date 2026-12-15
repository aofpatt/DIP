-- Remove default broad grants from sensitive identity/audit tables.
revoke all privileges on table public.user_profiles, public.tenant_memberships, public.platform_grants,
  public.audit_events, public.auth_security_events, public.bootstrap_state from anon, authenticated;
grant select on public.user_profiles, public.tenant_memberships, public.audit_events to authenticated;
