-- Finalize first-owner role and tighten stock posting invariants.
create or replace function public.complete_initial_bootstrap(
 p_unit_code text,p_tenant_name text,p_user_id uuid,p_username text,p_full_name text,p_auth_email text
) returns uuid language plpgsql security definer set search_path=public,pg_temp
as $fn$
declare v_tenant_id uuid;
begin
 if not exists(select 1 from public.bootstrap_state where id=1 and status='IN_PROGRESS') then raise exception 'BOOTSTRAP_NOT_CLAIMED';end if;
 if p_auth_email is null or p_auth_email !~ '@login\.dipstock\.invalid$' then raise exception 'INVALID_INTERNAL_AUTH_ID';end if;
 insert into public.tenants(unit_code,name,status,activated_at) values(upper(btrim(p_unit_code)),btrim(p_tenant_name),'ACTIVE',now()) returning id into v_tenant_id;
 insert into public.user_profiles(id,full_name,status,auth_email) values(p_user_id,btrim(p_full_name),'ACTIVE',p_auth_email);
 insert into public.tenant_memberships(tenant_id,user_id,username,normalized_username,role,status)
 values(v_tenant_id,p_user_id,btrim(p_username),lower(btrim(p_username)),'UNIT_ADMIN','ACTIVE');
 insert into public.platform_grants(user_id,grant_code,granted_by) values(p_user_id,'PLATFORM_ADMIN',p_user_id);
 insert into public.stock_locations(tenant_id,location_code,name,is_default,is_active) values(v_tenant_id,'MAIN','คลังหลัก',true,true);
 insert into public.tenant_settings(tenant_id) values(v_tenant_id);
 update public.bootstrap_state set status='COMPLETED',updated_at=now() where id=1;
 return v_tenant_id;
end $fn$;
revoke all on function public.complete_initial_bootstrap(text,text,uuid,text,text,text) from public,anon,authenticated;
grant execute on function public.complete_initial_bootstrap(text,text,uuid,text,text,text) to service_role;

create or replace function public.post_stock_receipt(p_payload jsonb,p_request_id uuid,p_opening boolean default false)
returns jsonb language plpgsql security definer set search_path=public,private,pg_temp
as $fn$
declare
 v_tenant uuid:=(p_payload->>'tenant_id')::uuid;v_actor uuid:=auth.uid();v_doc uuid;v_doc_no text;v_line jsonb;
 v_med uuid;v_lot uuid;v_qty numeric(14,3);v_cost numeric(16,4);v_old_qty numeric(16,3);v_old_avg numeric(16,4);
 v_new_avg numeric(16,4);v_balance numeric(14,3);v_loc uuid;v_allow_fractional boolean;
 v_date date:=coalesce((p_payload->>'document_date')::date,current_date);
 v_type text:=case when p_opening then 'OPENING' else 'RECEIVE' end;
 v_source text:=nullif(btrim(p_payload->>'source_name'),'');v_count integer:=0;v_expiry date;
begin
 if v_actor is null or not private.has_tenant_role(v_tenant,array['UNIT_ADMIN','STAFF']) then raise exception 'FORBIDDEN';end if;
 if p_opening and not private.has_tenant_role(v_tenant,array['UNIT_ADMIN']) then raise exception 'OPENING_ADMIN_ONLY';end if;
 if jsonb_typeof(p_payload->'lines')<>'array' or jsonb_array_length(p_payload->'lines')=0 then raise exception 'EMPTY_LINES';end if;
 perform pg_advisory_xact_lock(hashtextextended(v_tenant::text||':'||p_request_id::text,0));
 if exists(select 1 from public.stock_documents where tenant_id=v_tenant and request_id=p_request_id) then
  return (select jsonb_build_object('document_id',id,'document_no',document_no,'status',status) from public.stock_documents where tenant_id=v_tenant and request_id=p_request_id);
 end if;
 select id into v_loc from public.stock_locations where tenant_id=v_tenant and is_default and is_active;
 if v_loc is null then raise exception 'DEFAULT_LOCATION_MISSING';end if;
 v_doc_no:=private.next_stock_document_no(v_tenant,v_type,v_date);
 insert into public.stock_documents(tenant_id,document_type,document_no,document_date,source_name,receiver_name,notes,status,created_by,posted_at,request_id)
 values(v_tenant,v_type,v_doc_no,v_date,v_source,nullif(btrim(p_payload->>'receiver_name'),''),nullif(btrim(p_payload->>'notes'),''),'POSTED',v_actor,now(),p_request_id) returning id into v_doc;
 for v_line in select value from jsonb_array_elements(p_payload->'lines') loop
  v_med:=(v_line->>'medicine_id')::uuid;v_qty:=(v_line->>'quantity')::numeric;v_cost:=coalesce((v_line->>'unit_cost')::numeric,0);
  v_expiry:=nullif(v_line->>'expiry_date','')::date;
  if v_qty<=0 or v_cost<0 then raise exception 'INVALID_LINE';end if;
  if v_expiry is not null and v_expiry<v_date then raise exception 'CANNOT_RECEIVE_EXPIRED_LOT';end if;
  select allow_fractional,valuation_quantity,current_average_cost into v_allow_fractional,v_old_qty,v_old_avg
   from public.tenant_medicines where id=v_med and tenant_id=v_tenant and enabled for update;
  if not found then raise exception 'MEDICINE_NOT_FOUND';end if;
  if not v_allow_fractional and v_qty<>trunc(v_qty) then raise exception 'FRACTIONAL_QUANTITY_NOT_ALLOWED';end if;
  v_new_avg:=case when v_old_qty+v_qty=0 then 0 else ((v_old_qty*v_old_avg)+(v_qty*v_cost))/(v_old_qty+v_qty) end;
  update public.tenant_medicines set valuation_quantity=v_old_qty+v_qty,current_average_cost=v_new_avg where id=v_med;
  insert into public.stock_lots(tenant_id,tenant_medicine_id,location_id,lot_number,expiry_date,received_date,received_quantity,on_hand_quantity,actual_unit_cost,source_name)
  values(v_tenant,v_med,v_loc,coalesce(nullif(btrim(v_line->>'lot_number'),''),'NO-LOT'),v_expiry,v_date,v_qty,v_qty,v_cost,v_source)
  on conflict(tenant_id,tenant_medicine_id,location_id,lot_number,(coalesce(expiry_date,'infinity'::date)))
  do update set received_quantity=stock_lots.received_quantity+excluded.received_quantity,on_hand_quantity=stock_lots.on_hand_quantity+excluded.on_hand_quantity,
   actual_unit_cost=case when stock_lots.received_quantity+excluded.received_quantity=0 then 0 else
    ((stock_lots.received_quantity*stock_lots.actual_unit_cost)+(excluded.received_quantity*excluded.actual_unit_cost))/(stock_lots.received_quantity+excluded.received_quantity) end,updated_at=now()
  returning id,on_hand_quantity into v_lot,v_balance;
  insert into public.stock_document_lines(tenant_id,document_id,tenant_medicine_id,lot_id,quantity,unit_code,unit_cost,line_value)
  values(v_tenant,v_doc,v_med,v_lot,v_qty,coalesce(nullif(v_line->>'unit_code',''),'UNIT'),v_cost,v_qty*v_cost);
  insert into public.stock_movements(tenant_id,tenant_medicine_id,lot_id,document_id,movement_type,quantity_in,unit_cost,movement_value,balance_after,actor_user_id,request_id)
  values(v_tenant,v_med,v_lot,v_doc,v_type,v_qty,v_cost,v_qty*v_cost,v_balance,v_actor,p_request_id);
  v_count:=v_count+1;
 end loop;
 insert into public.audit_events(tenant_id,actor_user_id,action_code,entity_type,entity_id,after_data,request_id)
 values(v_tenant,v_actor,case when p_opening then 'STOCK_OPENING_POSTED' else 'STOCK_RECEIPT_POSTED' end,'stock_document',v_doc::text,jsonb_build_object('document_no',v_doc_no,'lines',v_count),p_request_id);
 return jsonb_build_object('document_id',v_doc,'document_no',v_doc_no,'status','POSTED','line_count',v_count);
end $fn$;

create or replace function public.post_stock_issue(p_payload jsonb,p_request_id uuid)
returns jsonb language plpgsql security definer set search_path=public,private,pg_temp
as $fn$
declare
 v_tenant uuid:=(p_payload->>'tenant_id')::uuid;v_actor uuid:=auth.uid();v_doc uuid;v_doc_no text;v_line jsonb;
 v_med uuid;v_need numeric(14,3);v_take numeric(14,3);v_lot record;v_loc uuid;v_balance numeric(14,3);
 v_avg numeric(16,4);v_valqty numeric(16,3);v_line_id uuid;v_count integer:=0;v_date date:=coalesce((p_payload->>'document_date')::date,current_date);
 v_allow_fractional boolean;
begin
 if v_actor is null or not private.has_tenant_role(v_tenant,array['UNIT_ADMIN','STAFF']) then raise exception 'FORBIDDEN';end if;
 if jsonb_typeof(p_payload->'lines')<>'array' or jsonb_array_length(p_payload->'lines')=0 then raise exception 'EMPTY_LINES';end if;
 perform pg_advisory_xact_lock(hashtextextended(v_tenant::text||':'||p_request_id::text,0));
 if exists(select 1 from public.stock_documents where tenant_id=v_tenant and request_id=p_request_id) then
  return (select jsonb_build_object('document_id',id,'document_no',document_no,'status',status) from public.stock_documents where tenant_id=v_tenant and request_id=p_request_id);
 end if;
 select id into v_loc from public.stock_locations where tenant_id=v_tenant and is_default and is_active;
 if v_loc is null then raise exception 'DEFAULT_LOCATION_MISSING';end if;
 v_doc_no:=private.next_stock_document_no(v_tenant,'ISSUE',v_date);
 insert into public.stock_documents(tenant_id,document_type,document_no,document_date,destination_name,requester_name,department,purpose,notes,status,created_by,posted_at,request_id)
 values(v_tenant,'ISSUE',v_doc_no,v_date,nullif(btrim(p_payload->>'destination_name'),''),nullif(btrim(p_payload->>'requester_name'),''),nullif(btrim(p_payload->>'department'),''),nullif(btrim(p_payload->>'purpose'),''),nullif(btrim(p_payload->>'notes'),''),'POSTED',v_actor,now(),p_request_id) returning id into v_doc;
 for v_line in select value from jsonb_array_elements(p_payload->'lines') loop
  v_med:=(v_line->>'medicine_id')::uuid;v_need:=(v_line->>'quantity')::numeric;
  select allow_fractional,valuation_quantity,current_average_cost into v_allow_fractional,v_valqty,v_avg
   from public.tenant_medicines where id=v_med and tenant_id=v_tenant and enabled for update;
  if not found then raise exception 'MEDICINE_NOT_FOUND';end if;
  if v_need<=0 then raise exception 'INVALID_LINE';end if;
  if not v_allow_fractional and v_need<>trunc(v_need) then raise exception 'FRACTIONAL_QUANTITY_NOT_ALLOWED';end if;
  if v_valqty<v_need then raise exception 'INSUFFICIENT_STOCK';end if;
  for v_lot in select id,on_hand_quantity,expiry_date,lot_number from public.stock_lots
   where tenant_id=v_tenant and tenant_medicine_id=v_med and location_id=v_loc and status='ACTIVE' and on_hand_quantity>0
    and (expiry_date is null or expiry_date>=v_date)
   order by expiry_date nulls last,received_date,id for update
  loop
   exit when v_need<=0;v_take:=least(v_need,v_lot.on_hand_quantity);
   update public.stock_lots set on_hand_quantity=on_hand_quantity-v_take,updated_at=now() where id=v_lot.id returning on_hand_quantity into v_balance;
   insert into public.stock_document_lines(tenant_id,document_id,tenant_medicine_id,lot_id,quantity,unit_code,unit_cost,line_value)
   values(v_tenant,v_doc,v_med,v_lot.id,v_take,coalesce(nullif(v_line->>'unit_code',''),'UNIT'),v_avg,v_take*v_avg) returning id into v_line_id;
   insert into public.stock_movements(tenant_id,tenant_medicine_id,lot_id,document_id,document_line_id,movement_type,quantity_out,unit_cost,movement_value,balance_after,actor_user_id,request_id)
   values(v_tenant,v_med,v_lot.id,v_doc,v_line_id,'ISSUE',v_take,v_avg,v_take*v_avg,v_balance,v_actor,p_request_id);
   v_need:=v_need-v_take;
  end loop;
  if v_need>0 then raise exception 'LOT_BALANCE_MISMATCH';end if;
  update public.tenant_medicines set valuation_quantity=valuation_quantity-(v_line->>'quantity')::numeric,
   current_average_cost=case when valuation_quantity-(v_line->>'quantity')::numeric=0 then 0 else current_average_cost end
   where id=v_med and tenant_id=v_tenant;
  v_count:=v_count+1;
 end loop;
 insert into public.audit_events(tenant_id,actor_user_id,action_code,entity_type,entity_id,after_data,request_id)
 values(v_tenant,v_actor,'STOCK_ISSUE_POSTED','stock_document',v_doc::text,jsonb_build_object('document_no',v_doc_no,'lines',v_count),p_request_id);
 return jsonb_build_object('document_id',v_doc,'document_no',v_doc_no,'status','POSTED','line_count',v_count);
end $fn$;
revoke all on function public.post_stock_receipt(jsonb,uuid,boolean) from public,anon;
revoke all on function public.post_stock_issue(jsonb,uuid) from public,anon;
grant execute on function public.post_stock_receipt(jsonb,uuid,boolean) to authenticated;
grant execute on function public.post_stock_issue(jsonb,uuid) to authenticated;
