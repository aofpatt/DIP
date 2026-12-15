alter table public.hospital_requisitions add column if not exists request_id uuid;
create unique index if not exists hospital_requisitions_request_id_uidx on public.hospital_requisitions(tenant_id,request_id) where request_id is not null;

create or replace function public.create_hospital_requisition(p_payload jsonb,p_request_id uuid)
returns jsonb language plpgsql security definer set search_path=public,private,pg_temp
as $fn$
declare v_tenant uuid:=(p_payload->>'tenant_id')::uuid;v_actor uuid:=auth.uid();
 v_req uuid;v_no text;v_line jsonb;v_med uuid;v_qty numeric(14,3);v_unit text;v_count integer:=0;
 v_date date:=coalesce((p_payload->>'request_date')::date,current_date);v_fy integer;
begin
 if v_actor is null or not private.has_tenant_role(v_tenant,array['UNIT_ADMIN','STAFF']) then raise exception 'FORBIDDEN';end if;
 if nullif(btrim(p_payload->>'source_name'),'') is null then raise exception 'SOURCE_REQUIRED';end if;
 if jsonb_typeof(p_payload->'lines')<>'array' or jsonb_array_length(p_payload->'lines')=0 then raise exception 'EMPTY_LINES';end if;
 perform pg_advisory_xact_lock(hashtextextended(v_tenant::text||':'||p_request_id::text,0));
 if exists(select 1 from public.hospital_requisitions where tenant_id=v_tenant and request_id=p_request_id) then
  return (select jsonb_build_object('id',id,'request_no',request_no,'status',status) from public.hospital_requisitions where tenant_id=v_tenant and request_id=p_request_id);
 end if;
 v_fy:=extract(year from v_date)::integer+case when extract(month from v_date)>=10 then 544 else 543 end;
 v_no:=private.next_stock_document_no(v_tenant,'HOSPITAL_REQUEST',v_date);
 insert into public.hospital_requisitions(tenant_id,request_no,request_date,fiscal_year,source_name,requester_name,approver_name,category,notes,status,created_by,request_id)
 values(v_tenant,v_no,v_date,v_fy,btrim(p_payload->>'source_name'),nullif(btrim(p_payload->>'requester_name'),''),nullif(btrim(p_payload->>'approver_name'),''),nullif(btrim(p_payload->>'category'),''),nullif(btrim(p_payload->>'notes'),''),'SUBMITTED',v_actor,p_request_id)
 returning id into v_req;
 for v_line in select value from jsonb_array_elements(p_payload->'lines') loop
  v_med:=(v_line->>'medicine_id')::uuid;v_qty:=(v_line->>'requested_quantity')::numeric;
  if v_qty<=0 then raise exception 'INVALID_QUANTITY';end if;
  select mr.base_unit_code into v_unit from public.tenant_medicines tm join public.medicine_references mr on mr.id=tm.medicine_reference_id
   where tm.id=v_med and tm.tenant_id=v_tenant and tm.enabled;
  if not found then raise exception 'MEDICINE_NOT_FOUND';end if;
  insert into public.hospital_requisition_lines(requisition_id,tenant_id,tenant_medicine_id,requested_quantity,unit_code,catalog_unit_cost,hospital_unit_cost,notes)
  values(v_req,v_tenant,v_med,v_qty,v_unit,coalesce((v_line->>'catalog_unit_cost')::numeric,0),coalesce((v_line->>'hospital_unit_cost')::numeric,0),nullif(btrim(v_line->>'notes'),''));v_count:=v_count+1;
 end loop;
 insert into public.audit_events(tenant_id,actor_user_id,action_code,entity_type,entity_id,after_data,request_id)
 values(v_tenant,v_actor,'HOSPITAL_REQUISITION_SUBMITTED','hospital_requisition',v_req::text,jsonb_build_object('request_no',v_no,'lines',v_count),p_request_id);
 return jsonb_build_object('id',v_req,'request_no',v_no,'status','SUBMITTED','line_count',v_count);
end $fn$;
revoke all on function public.create_hospital_requisition(jsonb,uuid) from public,anon;
grant execute on function public.create_hospital_requisition(jsonb,uuid) to authenticated;
