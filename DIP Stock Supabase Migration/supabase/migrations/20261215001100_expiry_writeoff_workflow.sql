-- Expired stock write-off requests use the same dual-control approval workflow.
create or replace function public.submit_stock_expiry(p_payload jsonb,p_request_id uuid)
returns jsonb language plpgsql security definer set search_path=public,private,pg_temp
as $fn$
declare v_tenant uuid:=(p_payload->>'tenant_id')::uuid;v_actor uuid:=auth.uid();
  v_req uuid;v_line jsonb;v_lot uuid;v_med uuid;v_qty numeric(14,3);v_system numeric(14,3);
  v_expiry date;v_no text;v_reason text;
begin
 if v_actor is null or not private.has_tenant_role(v_tenant,array['UNIT_ADMIN','STAFF']) then raise exception 'FORBIDDEN';end if;
 if jsonb_typeof(p_payload->'lines')<>'array' or jsonb_array_length(p_payload->'lines')=0 then raise exception 'EMPTY_LINES';end if;
 v_reason:=nullif(btrim(p_payload->>'reason'),'');if v_reason is null then raise exception 'REASON_REQUIRED';end if;
 if exists(select 1 from public.stock_approval_requests where tenant_id=v_tenant and request_id=p_request_id) then
  return (select jsonb_build_object('request_id',id,'request_no',request_no,'status',status) from public.stock_approval_requests where tenant_id=v_tenant and request_id=p_request_id);
 end if;
 v_no:=private.next_stock_document_no(v_tenant,'EXPIRE',coalesce((p_payload->>'request_date')::date,current_date));
 insert into public.stock_approval_requests(tenant_id,request_type,request_no,request_date,reason,requested_by,request_id)
 values(v_tenant,'EXPIRE',v_no,coalesce((p_payload->>'request_date')::date,current_date),v_reason,v_actor,p_request_id)
 returning id into v_req;
 for v_line in select value from jsonb_array_elements(p_payload->'lines') loop
  v_lot:=(v_line->>'lot_id')::uuid;v_qty:=(v_line->>'quantity')::numeric;
  select tenant_medicine_id,on_hand_quantity,expiry_date into v_med,v_system,v_expiry
    from public.stock_lots where id=v_lot and tenant_id=v_tenant and status='ACTIVE' for update;
  if not found then raise exception 'LOT_NOT_FOUND';end if;
  if v_expiry is null or v_expiry>=current_date then raise exception 'LOT_NOT_EXPIRED';end if;
  if v_qty<=0 or v_qty>v_system then raise exception 'INVALID_WRITE_OFF_QUANTITY';end if;
  insert into public.stock_approval_lines(request_id,tenant_id,tenant_medicine_id,lot_id,counted_quantity,system_quantity,delta_quantity,unit_code)
  values(v_req,v_tenant,v_med,v_lot,v_system-v_qty,v_system,-v_qty,coalesce(nullif(v_line->>'unit_code',''),'UNIT'));
 end loop;
 insert into public.audit_events(tenant_id,actor_user_id,action_code,entity_type,entity_id,after_data,request_id)
 values(v_tenant,v_actor,'STOCK_EXPIRY_SUBMITTED','stock_approval_request',v_req::text,jsonb_build_object('request_no',v_no),p_request_id);
 return jsonb_build_object('request_id',v_req,'request_no',v_no,'status','PENDING');
end $fn$;

create or replace function public.approve_stock_adjustment(p_request_id uuid,p_approve boolean,p_note text default null)
returns jsonb language plpgsql security definer set search_path=public,private,pg_temp
as $fn$
declare v_req public.stock_approval_requests%rowtype;v_actor uuid:=auth.uid();v_line record;
 v_doc uuid;v_doc_no text;v_avg numeric(16,4);v_qty numeric(16,3);v_balance numeric(14,3);v_delta numeric(14,3);
 v_doc_type text;v_move_in text;v_move_out text;
begin
 select * into v_req from public.stock_approval_requests where id=p_request_id for update;
 if not found or not private.has_tenant_role(v_req.tenant_id,array['UNIT_ADMIN']) then raise exception 'FORBIDDEN';end if;
 if v_req.requested_by=v_actor then raise exception 'SELF_APPROVAL_NOT_ALLOWED';end if;
 if v_req.status<>'PENDING' or v_req.request_type not in ('ADJUSTMENT','EXPIRE') then raise exception 'REQUEST_NOT_PENDING';end if;
 if not p_approve then
  update public.stock_approval_requests set status='REJECTED',decided_by=v_actor,decided_at=now(),decision_note=p_note where id=p_request_id;
  insert into public.audit_events(tenant_id,actor_user_id,action_code,entity_type,entity_id,after_data)
  values(v_req.tenant_id,v_actor,case when v_req.request_type='EXPIRE' then 'STOCK_EXPIRY_REJECTED' else 'STOCK_ADJUSTMENT_REJECTED' end,'stock_approval_request',p_request_id::text,jsonb_build_object('note',p_note));
  return jsonb_build_object('request_id',p_request_id,'status','REJECTED');
 end if;
 v_doc_type:=case when v_req.request_type='EXPIRE' then 'EXPIRE' else 'ADJUSTMENT' end;
 v_move_in:='ADJUST_IN';v_move_out:=case when v_req.request_type='EXPIRE' then 'EXPIRE' else 'ADJUST_OUT' end;
 v_doc_no:=private.next_stock_document_no(v_req.tenant_id,v_doc_type,v_req.request_date);
 insert into public.stock_documents(tenant_id,document_type,document_no,document_date,notes,status,created_by,approved_by,posted_at,request_id)
 values(v_req.tenant_id,v_doc_type,v_doc_no,v_req.request_date,v_req.reason,'POSTED',v_req.requested_by,v_actor,now(),gen_random_uuid())
 returning id into v_doc;
 for v_line in select * from public.stock_approval_lines where request_id=p_request_id loop
  select current_average_cost,valuation_quantity into v_avg,v_qty from public.tenant_medicines
    where id=v_line.tenant_medicine_id and tenant_id=v_req.tenant_id for update;
  if v_line.lot_id is null then raise exception 'LOT_REQUIRED';end if;
  select on_hand_quantity into v_balance from public.stock_lots where id=v_line.lot_id and tenant_id=v_req.tenant_id for update;
  if v_balance<>v_line.system_quantity then raise exception 'COUNT_STALE_RECOUNT_REQUIRED';end if;
  v_delta:=v_line.counted_quantity-v_balance;
  if v_req.request_type='EXPIRE' and v_delta>=0 then raise exception 'INVALID_EXPIRY_DELTA';end if;
  if v_delta<>0 then
   update public.stock_lots set on_hand_quantity=v_line.counted_quantity,updated_at=now() where id=v_line.lot_id;
   update public.tenant_medicines set valuation_quantity=valuation_quantity+v_delta,
    current_average_cost=case when valuation_quantity+v_delta=0 then 0 else current_average_cost end
    where id=v_line.tenant_medicine_id;
   insert into public.stock_movements(tenant_id,tenant_medicine_id,lot_id,document_id,movement_type,quantity_in,quantity_out,unit_cost,movement_value,balance_after,actor_user_id,request_id)
   values(v_req.tenant_id,v_line.tenant_medicine_id,v_line.lot_id,v_doc,
    case when v_req.request_type='EXPIRE' then 'EXPIRE' when v_delta>0 then v_move_in else v_move_out end,
    greatest(v_delta,0),greatest(-v_delta,0),v_avg,abs(v_delta)*v_avg,v_line.counted_quantity,v_actor,gen_random_uuid());
  end if;
 end loop;
 update public.stock_approval_requests set status='POSTED',decided_by=v_actor,decided_at=now(),decision_note=p_note,document_id=v_doc where id=p_request_id;
 insert into public.audit_events(tenant_id,actor_user_id,action_code,entity_type,entity_id,after_data)
 values(v_req.tenant_id,v_actor,case when v_req.request_type='EXPIRE' then 'STOCK_EXPIRY_POSTED' else 'STOCK_ADJUSTMENT_POSTED' end,'stock_document',v_doc::text,jsonb_build_object('request_no',v_req.request_no));
 return jsonb_build_object('request_id',p_request_id,'document_id',v_doc,'document_no',v_doc_no,'status','POSTED');
end $fn$;
revoke all on function public.submit_stock_expiry(jsonb,uuid) from public,anon;
grant execute on function public.submit_stock_expiry(jsonb,uuid) to authenticated;
revoke all on function public.approve_stock_adjustment(uuid,boolean,text) from public,anon;
grant execute on function public.approve_stock_adjustment(uuid,boolean,text) to authenticated;
