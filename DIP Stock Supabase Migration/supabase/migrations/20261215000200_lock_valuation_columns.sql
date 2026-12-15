-- Tighten tenant medicine column privileges. Valuation is server-owned.
revoke all privileges on table public.tenant_medicines from authenticated;
grant select on public.tenant_medicines to authenticated;
grant insert (tenant_id, medicine_reference_id, local_code, local_name, enabled, min_stock, max_stock, reorder_level, allow_fractional, notes)
  on public.tenant_medicines to authenticated;
grant update (local_code, local_name, enabled, min_stock, max_stock, reorder_level, allow_fractional, notes)
  on public.tenant_medicines to authenticated;
