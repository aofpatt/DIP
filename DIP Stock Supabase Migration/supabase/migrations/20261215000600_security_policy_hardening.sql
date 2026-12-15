-- Security and policy consolidation for operational RPCs.
revoke all on function public.post_stock_receipt(jsonb,uuid,boolean) from public, anon;
revoke all on function public.post_stock_issue(jsonb,uuid) from public, anon;
revoke all on function public.submit_stock_adjustment(jsonb,uuid) from public, anon;
revoke all on function public.approve_stock_adjustment(uuid,boolean,text) from public, anon;
grant execute on function public.post_stock_receipt(jsonb,uuid,boolean) to authenticated;
grant execute on function public.post_stock_issue(jsonb,uuid) to authenticated;
grant execute on function public.submit_stock_adjustment(jsonb,uuid) to authenticated;
grant execute on function public.approve_stock_adjustment(uuid,boolean,text) to authenticated;

-- Keep one member SELECT policy per table; mutation policies never grant SELECT.
drop policy external_sources_admin_write on public.external_sources;
create policy external_sources_admin_insert on public.external_sources for insert to authenticated
with check(private.has_tenant_role(tenant_id,array['UNIT_ADMIN']));
create policy external_sources_admin_update on public.external_sources for update to authenticated
using(private.has_tenant_role(tenant_id,array['UNIT_ADMIN'])) with check(private.has_tenant_role(tenant_id,array['UNIT_ADMIN']));
create policy external_sources_admin_delete on public.external_sources for delete to authenticated
using(private.has_tenant_role(tenant_id,array['UNIT_ADMIN']));

drop policy stock_lots_admin_read_only on public.stock_lots;
drop policy stock_documents_read_only on public.stock_documents;
drop policy stock_document_lines_read_only on public.stock_document_lines;
drop policy stock_movements_read_only on public.stock_movements;

drop policy stock_count_sessions_admin_write on public.stock_count_sessions;
create policy stock_count_sessions_admin_insert on public.stock_count_sessions for insert to authenticated
with check(private.has_tenant_role(tenant_id,array['UNIT_ADMIN']));
create policy stock_count_sessions_admin_update on public.stock_count_sessions for update to authenticated
using(private.has_tenant_role(tenant_id,array['UNIT_ADMIN'])) with check(private.has_tenant_role(tenant_id,array['UNIT_ADMIN']));
create policy stock_count_sessions_admin_delete on public.stock_count_sessions for delete to authenticated
using(private.has_tenant_role(tenant_id,array['UNIT_ADMIN']));

drop policy stock_count_lines_admin_write on public.stock_count_lines;
create policy stock_count_lines_admin_insert on public.stock_count_lines for insert to authenticated
with check(private.has_tenant_role(tenant_id,array['UNIT_ADMIN']));
create policy stock_count_lines_admin_update on public.stock_count_lines for update to authenticated
using(private.has_tenant_role(tenant_id,array['UNIT_ADMIN'])) with check(private.has_tenant_role(tenant_id,array['UNIT_ADMIN']));
create policy stock_count_lines_admin_delete on public.stock_count_lines for delete to authenticated
using(private.has_tenant_role(tenant_id,array['UNIT_ADMIN']));

drop policy procurement_plans_admin_write on public.procurement_plans;
create policy procurement_plans_admin_insert on public.procurement_plans for insert to authenticated
with check(private.has_tenant_role(tenant_id,array['UNIT_ADMIN']));
create policy procurement_plans_admin_update on public.procurement_plans for update to authenticated
using(private.has_tenant_role(tenant_id,array['UNIT_ADMIN'])) with check(private.has_tenant_role(tenant_id,array['UNIT_ADMIN']));
create policy procurement_plans_admin_delete on public.procurement_plans for delete to authenticated
using(private.has_tenant_role(tenant_id,array['UNIT_ADMIN']));

drop policy hospital_requisitions_staff_write on public.hospital_requisitions;
create policy hospital_requisitions_staff_insert on public.hospital_requisitions for insert to authenticated
with check(private.has_tenant_role(tenant_id,array['UNIT_ADMIN','STAFF']));
create policy hospital_requisitions_staff_update on public.hospital_requisitions for update to authenticated
using(private.has_tenant_role(tenant_id,array['UNIT_ADMIN','STAFF'])) with check(private.has_tenant_role(tenant_id,array['UNIT_ADMIN','STAFF']));
create policy hospital_requisitions_staff_delete on public.hospital_requisitions for delete to authenticated
using(private.has_tenant_role(tenant_id,array['UNIT_ADMIN','STAFF']));

drop policy hospital_requisition_lines_staff_write on public.hospital_requisition_lines;
create policy hospital_requisition_lines_staff_insert on public.hospital_requisition_lines for insert to authenticated
with check(private.has_tenant_role(tenant_id,array['UNIT_ADMIN','STAFF']));
create policy hospital_requisition_lines_staff_update on public.hospital_requisition_lines for update to authenticated
using(private.has_tenant_role(tenant_id,array['UNIT_ADMIN','STAFF'])) with check(private.has_tenant_role(tenant_id,array['UNIT_ADMIN','STAFF']));
create policy hospital_requisition_lines_staff_delete on public.hospital_requisition_lines for delete to authenticated
using(private.has_tenant_role(tenant_id,array['UNIT_ADMIN','STAFF']));

drop policy tenant_settings_admin_write on public.tenant_settings;
create policy tenant_settings_admin_insert on public.tenant_settings for insert to authenticated
with check(private.has_tenant_role(tenant_id,array['UNIT_ADMIN']));
create policy tenant_settings_admin_update on public.tenant_settings for update to authenticated
using(private.has_tenant_role(tenant_id,array['UNIT_ADMIN'])) with check(private.has_tenant_role(tenant_id,array['UNIT_ADMIN']));
create policy tenant_settings_admin_delete on public.tenant_settings for delete to authenticated
using(private.has_tenant_role(tenant_id,array['UNIT_ADMIN']));
