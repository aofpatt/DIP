-- Correct operational edge cases discovered during review.
alter table public.stock_lots drop constraint if exists stock_lots_tenant_id_tenant_medicine_id_location_id_lot_number_expiry_date_key;
create unique index stock_lots_identity_uidx on public.stock_lots(
  tenant_id,tenant_medicine_id,location_id,lot_number,(coalesce(expiry_date,'infinity'::date))
);

create or replace function public.post_stock_receipt(p_payload jsonb,p_request_id uuid,p_opening boolean default false)
returns jsonb language plpgsql security definer set search_path=public,private,pg_temp
as $fn$
declare
  v_tenant uuid := (p_payload->>'tenant_id')::uuid; v_actor uuid:=auth.uid();
  v_doc uuid; v_doc_no text; v_line jsonb; v_med uuid; v_lot uuid;
  v_qty numeric(14,3); v_cost numeric(16,4); v_old_qty numeric(16,3); v_old_avg numeric(16,4);
  v_new_avg numeric(16,4); v_balance numeric(14,3); v_loc uuid;
  v_date date:=coalesce((p_payload->>'document_date')::date,current_date);
  v_type text:=case when p_opening then 'OPENING' else 'RECEIVE' end;
  v_source text:=nullif(btrim(p_payload->>'source_name'),''); v_count integer:=0;
begin
  if v_actor is null or not private.has_tenant_role(v_tenant,array['UNIT_ADMIN','STAFF']) then raise exception 'FORBIDDEN'; end if;
  if p_opening and not private.has_tenant_role(v_tenant,array['UNIT_ADMIN']) then raise exception 'OPENING_ADMIN_ONLY'; end if;
  if jsonb_typeof(p_payload->'lines')<>'array' or jsonb_array_length(p_payload->'lines')=0 then raise exception 'EMPTY_LINES'; end if;
  if exists(select 1 from public.stock_documents where tenant_id=v_tenant and request_id=p_request_id) then
    return (select jsonb_build_object('document_id',id,'document_no',document_no,'status',status)
      from public.stock_documents where tenant_id=v_tenant and request_id=p_request_id);
  end if;
  select id into v_loc from public.stock_locations where tenant_id=v_tenant and is_default and is_active;
  if v_loc is null then raise exception 'DEFAULT_LOCATION_MISSING'; end if;
  v_doc_no:=private.next_stock_document_no(v_tenant,v_type,v_date);
  insert into public.stock_documents(tenant_id,document_type,document_no,document_date,source_name,receiver_name,notes,status,created_by,posted_at,request_id)
  values(v_tenant,v_type,v_doc_no,v_date,v_source,nullif(btrim(p_payload->>'receiver_name'),''),nullif(btrim(p_payload->>'notes'),''),'POSTED',v_actor,now(),p_request_id)
  returning id into v_doc;
  for v_line in select value from jsonb_array_elements(p_payload->'lines') loop
    v_med:=(v_line->>'medicine_id')::uuid; v_qty:=(v_line->>'quantity')::numeric; v_cost:=coalesce((v_line->>'unit_cost')::numeric,0);
    if v_qty<=0 or v_cost<0 then raise exception 'INVALID_LINE'; end if;
    select valuation_quantity,current_average_cost into v_old_qty,v_old_avg
      from public.tenant_medicines where id=v_med and tenant_id=v_tenant and enabled for update;
    if not found then raise exception 'MEDICINE_NOT_FOUND'; end if;
    v_new_avg:=case when v_old_qty+v_qty=0 then 0 else ((v_old_qty*v_old_avg)+(v_qty*v_cost))/(v_old_qty+v_qty) end;
    update public.tenant_medicines set valuation_quantity=v_old_qty+v_qty,current_average_cost=v_new_avg where id=v_med;
    insert into public.stock_lots(tenant_id,tenant_medicine_id,location_id,lot_number,expiry_date,received_date,received_quantity,on_hand_quantity,actual_unit_cost,source_name)
    values(v_tenant,v_med,v_loc,coalesce(nullif(btrim(v_line->>'lot_number'),''),'NO-LOT'),nullif(v_line->>'expiry_date','')::date,v_date,v_qty,v_qty,v_cost,v_source)
    on conflict (tenant_id,tenant_medicine_id,location_id,lot_number,(coalesce(expiry_date,'infinity'::date)))
    do update set received_quantity=stock_lots.received_quantity+excluded.received_quantity,
      on_hand_quantity=stock_lots.on_hand_quantity+excluded.on_hand_quantity,
      actual_unit_cost=case when stock_lots.received_quantity+excluded.received_quantity=0 then 0
        else ((stock_lots.received_quantity*stock_lots.actual_unit_cost)+(excluded.received_quantity*excluded.actual_unit_cost))/
          (stock_lots.received_quantity+excluded.received_quantity) end,updated_at=now()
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

create or replace function public.approve_stock_adjustment(p_request_id uuid,p_approve boolean,p_note text default null)
returns jsonb language plpgsql security definer set search_path=public,private,pg_temp
as $fn$
declare v_req public.stock_approval_requests%rowtype; v_actor uuid:=auth.uid(); v_line record;
  v_doc uuid; v_doc_no text; v_avg numeric(16,4); v_qty numeric(16,3); v_balance numeric(14,3); v_delta numeric(14,3);
begin
  select * into v_req from public.stock_approval_requests where id=p_request_id for update;
  if not found or not private.has_tenant_role(v_req.tenant_id,array['UNIT_ADMIN']) then raise exception 'FORBIDDEN'; end if;
  if v_req.requested_by=v_actor then raise exception 'SELF_APPROVAL_NOT_ALLOWED'; end if;
  if v_req.status<>'PENDING' then raise exception 'REQUEST_NOT_PENDING'; end if;
  if not p_approve then
    update public.stock_approval_requests set status='REJECTED',decided_by=v_actor,decided_at=now(),decision_note=p_note where id=p_request_id;
    insert into public.audit_events(tenant_id,actor_user_id,action_code,entity_type,entity_id,after_data)
    values(v_req.tenant_id,v_actor,'STOCK_ADJUSTMENT_REJECTED','stock_approval_request',p_request_id::text,jsonb_build_object('note',p_note));
    return jsonb_build_object('request_id',p_request_id,'status','REJECTED');
  end if;
  v_doc_no:=private.next_stock_document_no(v_req.tenant_id,'ADJUSTMENT',v_req.request_date);
  insert into public.stock_documents(tenant_id,document_type,document_no,document_date,notes,status,created_by,approved_by,posted_at,request_id)
  values(v_req.tenant_id,'ADJUSTMENT',v_doc_no,v_req.request_date,v_req.reason,'POSTED',v_req.requested_by,v_actor,now(),gen_random_uuid())
  returning id into v_doc;
  for v_line in select * from public.stock_approval_lines where request_id=p_request_id loop
    select current_average_cost,valuation_quantity into v_avg,v_qty from public.tenant_medicines
      where id=v_line.tenant_medicine_id and tenant_id=v_req.tenant_id for update;
    if v_line.lot_id is not null then
      select on_hand_quantity into v_balance from public.stock_lots where id=v_line.lot_id and tenant_id=v_req.tenant_id for update;
      if v_balance<>v_line.system_quantity then raise exception 'COUNT_STALE_RECOUNT_REQUIRED'; end if;
      v_delta:=v_line.counted_quantity-v_balance;
      if v_delta<>0 then
        update public.stock_lots set on_hand_quantity=v_line.counted_quantity,updated_at=now() where id=v_line.lot_id;
        update public.tenant_medicines set valuation_quantity=valuation_quantity+v_delta,
          current_average_cost=case when valuation_quantity+v_delta=0 then 0 else current_average_cost end
          where id=v_line.tenant_medicine_id;
        insert into public.stock_movements(tenant_id,tenant_medicine_id,lot_id,document_id,movement_type,quantity_in,quantity_out,unit_cost,movement_value,balance_after,actor_user_id,request_id)
        values(v_req.tenant_id,v_line.tenant_medicine_id,v_line.lot_id,v_doc,
          case when v_delta>0 then 'ADJUST_IN' else 'ADJUST_OUT' end,
          greatest(v_delta,0),greatest(-v_delta,0),v_avg,abs(v_delta)*v_avg,v_line.counted_quantity,v_actor,gen_random_uuid());
      end if;
    else
      if v_qty<>v_line.system_quantity then raise exception 'COUNT_STALE_RECOUNT_REQUIRED'; end if;
      v_delta:=v_line.counted_quantity-v_qty;
      if v_delta<>0 then
        if v_delta<0 and v_qty<abs(v_delta) then raise exception 'ADJUSTMENT_EXCEEDS_STOCK'; end if;
        update public.tenant_medicines set valuation_quantity=v_line.counted_quantity,
          current_average_cost=case when v_line.counted_quantity=0 then 0 else current_average_cost end
          where id=v_line.tenant_medicine_id;
        insert into public.stock_movements(tenant_id,tenant_medicine_id,document_id,movement_type,quantity_in,quantity_out,unit_cost,movement_value,balance_after,actor_user_id,request_id)
        values(v_req.tenant_id,v_line.tenant_medicine_id,v_doc,case when v_delta>0 then 'ADJUST_IN' else 'ADJUST_OUT' end,
          greatest(v_delta,0),greatest(-v_delta,0),v_avg,abs(v_delta)*v_avg,v_line.counted_quantity,v_actor,gen_random_uuid());
      end if;
    end if;
  end loop;
  update public.stock_approval_requests set status='POSTED',decided_by=v_actor,decided_at=now(),decision_note=p_note,document_id=v_doc where id=p_request_id;
  insert into public.audit_events(tenant_id,actor_user_id,action_code,entity_type,entity_id,after_data)
  values(v_req.tenant_id,v_actor,'STOCK_ADJUSTMENT_POSTED','stock_document',v_doc::text,jsonb_build_object('request_no',v_req.request_no));
  return jsonb_build_object('request_id',p_request_id,'document_id',v_doc,'document_no',v_doc_no,'status','POSTED');
end $fn$;

revoke all on function public.post_stock_receipt(jsonb,uuid,boolean) from public,anon;
revoke all on function public.approve_stock_adjustment(uuid,boolean,text) from public,anon;
grant execute on function public.post_stock_receipt(jsonb,uuid,boolean) to authenticated;
grant execute on function public.approve_stock_adjustment(uuid,boolean,text) to authenticated;
