-- DIP Stock operational domain v1
-- Immutable document/lot/ledger model; all posting is performed through SECURITY DEFINER RPCs.

create table public.tenant_settings (
  tenant_id uuid primary key references public.tenants(id) on delete restrict,
  near_expiry_days integer not null default 90 check (near_expiry_days between 1 and 365),
  notify_low_stock boolean not null default true,
  notify_near_expiry boolean not null default true,
  notify_expired boolean not null default true,
  head_name text,
  head_position text,
  officer_name text,
  officer_position text,
  document_prefix text not null default 'ST',
  updated_at timestamptz not null default now()
);

create table public.external_sources (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete restrict,
  name text not null,
  source_type text not null default 'HOSPITAL' check (source_type in ('HOSPITAL','DISTRICT_STORE','OTHER')),
  contact_name text,
  phone text,
  address text,
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  unique(tenant_id, name)
);

create table public.stock_lots (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete restrict,
  tenant_medicine_id uuid not null references public.tenant_medicines(id) on delete restrict,
  location_id uuid not null references public.stock_locations(id) on delete restrict,
  lot_number text not null,
  expiry_date date,
  received_date date not null,
  received_quantity numeric(14,3) not null check (received_quantity > 0),
  on_hand_quantity numeric(14,3) not null check (on_hand_quantity >= 0),
  actual_unit_cost numeric(16,4) not null default 0 check (actual_unit_cost >= 0),
  source_name text,
  status text not null default 'ACTIVE' check (status in ('ACTIVE','QUARANTINED','CLOSED')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique(tenant_id, tenant_medicine_id, location_id, lot_number, expiry_date)
);
create index stock_lots_fefo_idx on public.stock_lots(tenant_id, tenant_medicine_id, location_id, expiry_date, created_at)
  where on_hand_quantity > 0 and status = 'ACTIVE';
create index stock_lots_expiry_idx on public.stock_lots(tenant_id, expiry_date) where on_hand_quantity > 0;

create table public.stock_documents (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete restrict,
  document_type text not null check (document_type in ('RECEIVE','ISSUE','OPENING','ADJUSTMENT','EXPIRE','HOSPITAL_REQUEST')),
  document_no text not null,
  document_date date not null,
  source_name text,
  destination_name text,
  requester_name text,
  receiver_name text,
  department text,
  purpose text,
  notes text,
  status text not null default 'POSTED' check (status in ('DRAFT','SUBMITTED','APPROVED','POSTED','REJECTED','CANCELLED')),
  created_by uuid not null references public.user_profiles(id) on delete restrict,
  approved_by uuid references public.user_profiles(id) on delete restrict,
  posted_at timestamptz,
  request_id uuid not null,
  created_at timestamptz not null default now(),
  unique(tenant_id, document_type, document_no),
  unique(tenant_id, request_id)
);
create index stock_documents_tenant_date_idx on public.stock_documents(tenant_id, document_date desc);

create table public.stock_document_lines (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete restrict,
  document_id uuid not null references public.stock_documents(id) on delete restrict,
  tenant_medicine_id uuid not null references public.tenant_medicines(id) on delete restrict,
  lot_id uuid references public.stock_lots(id) on delete restrict,
  quantity numeric(14,3) not null check (quantity > 0),
  unit_code text not null,
  unit_cost numeric(16,4) not null default 0 check (unit_cost >= 0),
  line_value numeric(18,4) not null default 0 check (line_value >= 0),
  notes text,
  created_at timestamptz not null default now()
);
create index stock_document_lines_document_idx on public.stock_document_lines(document_id);

create table public.stock_movements (
  id bigint generated always as identity primary key,
  tenant_id uuid not null references public.tenants(id) on delete restrict,
  tenant_medicine_id uuid not null references public.tenant_medicines(id) on delete restrict,
  lot_id uuid references public.stock_lots(id) on delete restrict,
  document_id uuid not null references public.stock_documents(id) on delete restrict,
  document_line_id uuid references public.stock_document_lines(id) on delete restrict,
  movement_type text not null check (movement_type in ('OPENING','RECEIVE','ISSUE','ADJUST_IN','ADJUST_OUT','EXPIRE')),
  quantity_in numeric(14,3) not null default 0 check (quantity_in >= 0),
  quantity_out numeric(14,3) not null default 0 check (quantity_out >= 0),
  unit_cost numeric(16,4) not null default 0 check (unit_cost >= 0),
  movement_value numeric(18,4) not null default 0 check (movement_value >= 0),
  balance_after numeric(14,3) not null check (balance_after >= 0),
  actor_user_id uuid not null references public.user_profiles(id) on delete restrict,
  request_id uuid not null,
  created_at timestamptz not null default now(),
  constraint movement_one_direction check ((quantity_in > 0 and quantity_out = 0) or (quantity_out > 0 and quantity_in = 0))
);
create index stock_movements_tenant_created_idx on public.stock_movements(tenant_id, created_at desc);
create index stock_movements_medicine_created_idx on public.stock_movements(tenant_medicine_id, created_at desc);
create index stock_movements_document_idx on public.stock_movements(document_id);

create table public.stock_approval_requests (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete restrict,
  request_type text not null check (request_type in ('ADJUSTMENT','EXPIRE','OPENING')),
  request_no text not null,
  request_date date not null,
  reason text not null,
  status text not null default 'PENDING' check (status in ('PENDING','APPROVED','REJECTED','CANCELLED','POSTED')),
  requested_by uuid not null references public.user_profiles(id) on delete restrict,
  decided_by uuid references public.user_profiles(id) on delete restrict,
  decision_note text,
  document_id uuid references public.stock_documents(id) on delete restrict,
  request_id uuid not null,
  created_at timestamptz not null default now(),
  decided_at timestamptz,
  unique(tenant_id, request_no),
  unique(tenant_id, request_id)
);
create table public.stock_approval_lines (
  id uuid primary key default gen_random_uuid(),
  request_id uuid not null references public.stock_approval_requests(id) on delete restrict,
  tenant_id uuid not null references public.tenants(id) on delete restrict,
  tenant_medicine_id uuid not null references public.tenant_medicines(id) on delete restrict,
  lot_id uuid references public.stock_lots(id) on delete restrict,
  counted_quantity numeric(14,3) not null check (counted_quantity >= 0),
  system_quantity numeric(14,3) not null check (system_quantity >= 0),
  delta_quantity numeric(14,3) not null,
  unit_code text not null
);

create table public.stock_count_sessions (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete restrict,
  count_no text not null,
  count_date date not null,
  status text not null default 'DRAFT' check (status in ('DRAFT','IN_PROGRESS','SUBMITTED','APPROVED','REJECTED','POSTED')),
  scope jsonb not null default '{}'::jsonb,
  created_by uuid not null references public.user_profiles(id) on delete restrict,
  submitted_at timestamptz,
  approved_by uuid references public.user_profiles(id) on delete restrict,
  created_at timestamptz not null default now(),
  unique(tenant_id, count_no)
);
create table public.stock_count_lines (
  id uuid primary key default gen_random_uuid(),
  session_id uuid not null references public.stock_count_sessions(id) on delete restrict,
  tenant_id uuid not null references public.tenants(id) on delete restrict,
  tenant_medicine_id uuid not null references public.tenant_medicines(id) on delete restrict,
  lot_id uuid references public.stock_lots(id) on delete restrict,
  system_quantity numeric(14,3) not null check (system_quantity >= 0),
  counted_quantity numeric(14,3) check (counted_quantity is null or counted_quantity >= 0),
  variance numeric(14,3),
  note text
);

create table public.procurement_plans (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete restrict,
  fiscal_year integer not null check (fiscal_year between 2500 and 2700),
  tenant_medicine_id uuid not null references public.tenant_medicines(id) on delete restrict,
  average_monthly_consumption numeric(14,3) not null default 0,
  current_stock numeric(14,3) not null default 0,
  safety_stock numeric(14,3) not null default 0,
  suggested_quantity numeric(14,3) not null default 0,
  planned_quantity numeric(14,3) not null default 0,
  unit_cost numeric(16,4) not null default 0,
  notes text,
  status text not null default 'DRAFT' check (status in ('DRAFT','REVIEWED','APPROVED','EXPORTED')),
  updated_by uuid references public.user_profiles(id) on delete restrict,
  updated_at timestamptz not null default now(),
  unique(tenant_id, fiscal_year, tenant_medicine_id)
);

create table public.hospital_requisitions (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete restrict,
  request_no text not null,
  request_date date not null,
  fiscal_year integer not null,
  source_name text not null,
  requester_name text,
  approver_name text,
  category text,
  notes text,
  status text not null default 'DRAFT' check (status in ('DRAFT','SUBMITTED','APPROVED','PARTIALLY_RECEIVED','RECEIVED','REJECTED','CANCELLED')),
  created_by uuid not null references public.user_profiles(id) on delete restrict,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique(tenant_id, request_no)
);
create table public.hospital_requisition_lines (
  id uuid primary key default gen_random_uuid(),
  requisition_id uuid not null references public.hospital_requisitions(id) on delete restrict,
  tenant_id uuid not null references public.tenants(id) on delete restrict,
  tenant_medicine_id uuid not null references public.tenant_medicines(id) on delete restrict,
  requested_quantity numeric(14,3) not null check (requested_quantity > 0),
  approved_quantity numeric(14,3),
  received_quantity numeric(14,3) not null default 0 check (received_quantity >= 0),
  unit_code text not null,
  catalog_unit_cost numeric(16,4) not null default 0,
  hospital_unit_cost numeric(16,4) not null default 0,
  notes text,
  check (approved_quantity is null or approved_quantity >= 0),
  check (received_quantity <= coalesce(approved_quantity, requested_quantity))
);

create table public.tenant_notifications (
  id bigint generated always as identity primary key,
  tenant_id uuid not null references public.tenants(id) on delete restrict,
  level text not null check (level in ('INFO','WARNING','CRITICAL')),
  title text not null,
  message text not null,
  module text not null,
  link_page text,
  dedupe_key text,
  is_read boolean not null default false,
  created_at timestamptz not null default now(),
  read_at timestamptz
);
create unique index tenant_notifications_dedupe_idx on public.tenant_notifications(tenant_id, dedupe_key) where dedupe_key is not null;

create table public.document_files (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete restrict,
  document_id uuid references public.stock_documents(id) on delete restrict,
  storage_path text not null,
  original_name text not null,
  mime_type text not null,
  byte_size bigint not null check (byte_size between 1 and 20971520),
  uploaded_by uuid not null references public.user_profiles(id) on delete restrict,
  created_at timestamptz not null default now()
);

-- Shared helpers for document numbering and tenant authorization.
create or replace function private.next_stock_document_no(p_tenant_id uuid, p_type text, p_date date)
returns text language plpgsql security definer set search_path=public,private,pg_temp
as $fn$
declare v_prefix text; v_count bigint; v_code text;
begin
  select coalesce(document_prefix,'ST') into v_prefix from public.tenant_settings where tenant_id=p_tenant_id;
  if v_prefix is null then v_prefix := 'ST'; end if;
  v_code := case p_type when 'RECEIVE' then 'RC' when 'ISSUE' then 'IS' when 'OPENING' then 'OP'
    when 'ADJUSTMENT' then 'AD' when 'EXPIRE' then 'EX' else 'DC' end;
  perform pg_advisory_xact_lock(hashtextextended(p_tenant_id::text || ':' || p_type || ':' || to_char(p_date,'YYYYMM'),0));
  select count(*)+1 into v_count from public.stock_documents
    where tenant_id=p_tenant_id and document_type=p_type
      and document_date >= date_trunc('month',p_date)::date
      and document_date < (date_trunc('month',p_date)+interval '1 month')::date;
  return v_prefix || '-' || v_code || '-' || to_char(p_date,'YYMM') || '-' || lpad(v_count::text,4,'0');
end $fn$;

-- Post a receipt/opening document. Each line: medicine_id, lot_number, expiry_date, quantity, unit_code, unit_cost.
create or replace function public.post_stock_receipt(p_payload jsonb, p_request_id uuid, p_opening boolean default false)
returns jsonb language plpgsql security definer set search_path=public,private,pg_temp
as $fn$
declare
  v_tenant uuid := (p_payload->>'tenant_id')::uuid;
  v_actor uuid := auth.uid();
  v_doc uuid; v_doc_no text; v_line jsonb; v_med uuid; v_lot uuid;
  v_qty numeric(14,3); v_cost numeric(16,4); v_old_qty numeric(16,3); v_old_avg numeric(16,4);
  v_new_avg numeric(16,4); v_balance numeric(14,3); v_loc uuid;
  v_date date := coalesce((p_payload->>'document_date')::date,current_date);
  v_type text := case when p_opening then 'OPENING' else 'RECEIVE' end;
  v_source text := nullif(btrim(p_payload->>'source_name'),'');
  v_count integer := 0;
begin
  if v_actor is null or not private.has_tenant_role(v_tenant,array['UNIT_ADMIN','STAFF']) then raise exception 'FORBIDDEN'; end if;
  if jsonb_typeof(p_payload->'lines') <> 'array' or jsonb_array_length(p_payload->'lines')=0 then raise exception 'EMPTY_LINES'; end if;
  if exists(select 1 from public.stock_documents where tenant_id=v_tenant and request_id=p_request_id) then
    return (select jsonb_build_object('document_id',id,'document_no',document_no,'status',status)
      from public.stock_documents where tenant_id=v_tenant and request_id=p_request_id);
  end if;
  select id into v_loc from public.stock_locations where tenant_id=v_tenant and is_default and is_active;
  if v_loc is null then raise exception 'DEFAULT_LOCATION_MISSING'; end if;
  v_doc_no := private.next_stock_document_no(v_tenant,v_type,v_date);
  insert into public.stock_documents(tenant_id,document_type,document_no,document_date,source_name,receiver_name,
    notes,status,created_by,posted_at,request_id)
  values(v_tenant,v_type,v_doc_no,v_date,v_source,nullif(btrim(p_payload->>'receiver_name'),''),
    nullif(btrim(p_payload->>'notes'),''),'POSTED',v_actor,now(),p_request_id) returning id into v_doc;

  for v_line in select value from jsonb_array_elements(p_payload->'lines') loop
    v_med := (v_line->>'medicine_id')::uuid;
    v_qty := (v_line->>'quantity')::numeric;
    v_cost := coalesce((v_line->>'unit_cost')::numeric,0);
    if v_qty <= 0 or v_cost < 0 then raise exception 'INVALID_LINE'; end if;
    perform 1 from public.tenant_medicines where id=v_med and tenant_id=v_tenant and enabled for update;
    if not found then raise exception 'MEDICINE_NOT_FOUND'; end if;
    select valuation_quantity,current_average_cost into v_old_qty,v_old_avg
      from public.tenant_medicines where id=v_med and tenant_id=v_tenant for update;
    v_new_avg := case when v_old_qty+v_qty=0 then 0 else ((v_old_qty*v_old_avg)+(v_qty*v_cost))/(v_old_qty+v_qty) end;
    update public.tenant_medicines set valuation_quantity=v_old_qty+v_qty,current_average_cost=v_new_avg
      where id=v_med and tenant_id=v_tenant;

    insert into public.stock_lots(tenant_id,tenant_medicine_id,location_id,lot_number,expiry_date,received_date,
      received_quantity,on_hand_quantity,actual_unit_cost,source_name)
    values(v_tenant,v_med,v_loc,coalesce(nullif(btrim(v_line->>'lot_number'),''),'NO-LOT'),
      nullif(v_line->>'expiry_date','')::date,v_date,v_qty,v_qty,v_cost,v_source)
    on conflict (tenant_id,tenant_medicine_id,location_id,lot_number,expiry_date)
    do update set received_quantity=stock_lots.received_quantity+excluded.received_quantity,
      on_hand_quantity=stock_lots.on_hand_quantity+excluded.on_hand_quantity,actual_unit_cost=excluded.actual_unit_cost,updated_at=now()
    returning id,on_hand_quantity into v_lot,v_balance;

    insert into public.stock_document_lines(tenant_id,document_id,tenant_medicine_id,lot_id,quantity,unit_code,unit_cost,line_value)
    values(v_tenant,v_doc,v_med,v_lot,v_qty,coalesce(nullif(v_line->>'unit_code',''), 'UNIT'),v_cost,v_qty*v_cost);
    insert into public.stock_movements(tenant_id,tenant_medicine_id,lot_id,document_id,movement_type,quantity_in,
      unit_cost,movement_value,balance_after,actor_user_id,request_id)
    values(v_tenant,v_med,v_lot,v_doc,v_type,v_qty,v_cost,v_qty*v_cost,v_balance,v_actor,p_request_id);
    v_count := v_count+1;
  end loop;
  insert into public.audit_events(tenant_id,actor_user_id,action_code,entity_type,entity_id,after_data,request_id)
  values(v_tenant,v_actor,case when p_opening then 'STOCK_OPENING_POSTED' else 'STOCK_RECEIPT_POSTED' end,
    'stock_document',v_doc::text,jsonb_build_object('document_no',v_doc_no,'lines',v_count),p_request_id);
  return jsonb_build_object('document_id',v_doc,'document_no',v_doc_no,'status','POSTED','line_count',v_count);
end $fn$;

-- Post an issue document; allocation is server-side FEFO, with row locks preventing concurrent overdraw.
create or replace function public.post_stock_issue(p_payload jsonb, p_request_id uuid)
returns jsonb language plpgsql security definer set search_path=public,private,pg_temp
as $fn$
declare
  v_tenant uuid := (p_payload->>'tenant_id')::uuid; v_actor uuid := auth.uid();
  v_doc uuid; v_doc_no text; v_line jsonb; v_med uuid; v_need numeric(14,3);
  v_take numeric(14,3); v_lot record; v_loc uuid; v_balance numeric(14,3); v_avg numeric(16,4);
  v_valqty numeric(16,3); v_line_id uuid; v_count integer:=0; v_date date:=coalesce((p_payload->>'document_date')::date,current_date);
begin
  if v_actor is null or not private.has_tenant_role(v_tenant,array['UNIT_ADMIN','STAFF']) then raise exception 'FORBIDDEN'; end if;
  if jsonb_typeof(p_payload->'lines') <> 'array' or jsonb_array_length(p_payload->'lines')=0 then raise exception 'EMPTY_LINES'; end if;
  if exists(select 1 from public.stock_documents where tenant_id=v_tenant and request_id=p_request_id) then
    return (select jsonb_build_object('document_id',id,'document_no',document_no,'status',status)
      from public.stock_documents where tenant_id=v_tenant and request_id=p_request_id);
  end if;
  select id into v_loc from public.stock_locations where tenant_id=v_tenant and is_default and is_active;
  v_doc_no:=private.next_stock_document_no(v_tenant,'ISSUE',v_date);
  insert into public.stock_documents(tenant_id,document_type,document_no,document_date,destination_name,requester_name,
    department,purpose,notes,status,created_by,posted_at,request_id)
  values(v_tenant,'ISSUE',v_doc_no,v_date,nullif(btrim(p_payload->>'destination_name'),''),nullif(btrim(p_payload->>'requester_name'),''),
    nullif(btrim(p_payload->>'department'),''),nullif(btrim(p_payload->>'purpose'),''),nullif(btrim(p_payload->>'notes'),''),'POSTED',v_actor,now(),p_request_id)
  returning id into v_doc;

  for v_line in select value from jsonb_array_elements(p_payload->'lines') loop
    v_med:=(v_line->>'medicine_id')::uuid; v_need:=(v_line->>'quantity')::numeric;
    if v_need<=0 then raise exception 'INVALID_LINE'; end if;
    select valuation_quantity,current_average_cost into v_valqty,v_avg
      from public.tenant_medicines where id=v_med and tenant_id=v_tenant and enabled for update;
    if not found then raise exception 'MEDICINE_NOT_FOUND'; end if;
    if v_valqty < v_need then raise exception 'INSUFFICIENT_STOCK'; end if;
    insert into public.stock_document_lines(tenant_id,document_id,tenant_medicine_id,quantity,unit_code,unit_cost,line_value)
    values(v_tenant,v_doc,v_med,v_need,coalesce(nullif(v_line->>'unit_code',''),'UNIT'),v_avg,v_need*v_avg)
    returning id into v_line_id;

    for v_lot in select id,on_hand_quantity,expiry_date,lot_number from public.stock_lots
      where tenant_id=v_tenant and tenant_medicine_id=v_med and location_id=v_loc
        and status='ACTIVE' and on_hand_quantity>0 and (expiry_date is null or expiry_date>=v_date)
      order by expiry_date nulls last,received_date,id for update
    loop
      exit when v_need<=0;
      v_take:=least(v_need,v_lot.on_hand_quantity);
      update public.stock_lots set on_hand_quantity=on_hand_quantity-v_take,updated_at=now() where id=v_lot.id
      returning on_hand_quantity into v_balance;
      insert into public.stock_movements(tenant_id,tenant_medicine_id,lot_id,document_id,document_line_id,movement_type,
        quantity_out,unit_cost,movement_value,balance_after,actor_user_id,request_id)
      values(v_tenant,v_med,v_lot.id,v_doc,v_line_id,'ISSUE',v_take,v_avg,v_take*v_avg,v_balance,v_actor,p_request_id);
      update public.stock_document_lines set lot_id=v_lot.id where id=v_line_id and lot_id is null;
      v_need:=v_need-v_take;
    end loop;
    if v_need>0 then raise exception 'LOT_BALANCE_MISMATCH'; end if;
    update public.tenant_medicines set valuation_quantity=valuation_quantity-(v_line->>'quantity')::numeric,
      current_average_cost=case when valuation_quantity-(v_line->>'quantity')::numeric=0 then 0 else current_average_cost end
      where id=v_med and tenant_id=v_tenant;
    v_count:=v_count+1;
  end loop;
  insert into public.audit_events(tenant_id,actor_user_id,action_code,entity_type,entity_id,after_data,request_id)
  values(v_tenant,v_actor,'STOCK_ISSUE_POSTED','stock_document',v_doc::text,
    jsonb_build_object('document_no',v_doc_no,'lines',v_count),p_request_id);
  return jsonb_build_object('document_id',v_doc,'document_no',v_doc_no,'status','POSTED','line_count',v_count);
end $fn$;

-- Staff submit proposed counted balances. Only a different UNIT_ADMIN may approve/post.
create or replace function public.submit_stock_adjustment(p_payload jsonb,p_request_id uuid)
returns jsonb language plpgsql security definer set search_path=public,private,pg_temp
as $fn$
declare v_tenant uuid:=(p_payload->>'tenant_id')::uuid; v_actor uuid:=auth.uid();
  v_req uuid; v_line jsonb; v_med uuid; v_lot uuid; v_counted numeric(14,3); v_system numeric(14,3);
  v_unit text; v_no text;
begin
  if v_actor is null or not private.has_tenant_role(v_tenant,array['UNIT_ADMIN','STAFF']) then raise exception 'FORBIDDEN'; end if;
  if jsonb_typeof(p_payload->'lines') <> 'array' or jsonb_array_length(p_payload->'lines')=0 then raise exception 'EMPTY_LINES'; end if;
  if nullif(btrim(p_payload->>'reason'),'') is null then raise exception 'REASON_REQUIRED'; end if;
  if exists(select 1 from public.stock_approval_requests where tenant_id=v_tenant and request_id=p_request_id) then
    return (select jsonb_build_object('request_id',id,'request_no',request_no,'status',status)
      from public.stock_approval_requests where tenant_id=v_tenant and request_id=p_request_id);
  end if;
  v_no:=private.next_stock_document_no(v_tenant,'ADJUSTMENT',coalesce((p_payload->>'request_date')::date,current_date));
  insert into public.stock_approval_requests(tenant_id,request_type,request_no,request_date,reason,requested_by,request_id)
  values(v_tenant,'ADJUSTMENT',v_no,coalesce((p_payload->>'request_date')::date,current_date),btrim(p_payload->>'reason'),v_actor,p_request_id)
  returning id into v_req;
  for v_line in select value from jsonb_array_elements(p_payload->'lines') loop
    v_med:=(v_line->>'medicine_id')::uuid; v_lot:=nullif(v_line->>'lot_id','')::uuid;
    v_counted:=(v_line->>'counted_quantity')::numeric; v_unit:=coalesce(nullif(v_line->>'unit_code',''),'UNIT');
    if v_counted<0 then raise exception 'INVALID_COUNT'; end if;
    if v_lot is not null then
      select on_hand_quantity into v_system from public.stock_lots where id=v_lot and tenant_id=v_tenant and tenant_medicine_id=v_med for update;
      if not found then raise exception 'LOT_NOT_FOUND'; end if;
    else
      select valuation_quantity into v_system from public.tenant_medicines where id=v_med and tenant_id=v_tenant for update;
    end if;
    insert into public.stock_approval_lines(request_id,tenant_id,tenant_medicine_id,lot_id,counted_quantity,system_quantity,delta_quantity,unit_code)
    values(v_req,v_tenant,v_med,v_lot,v_counted,v_system,v_counted-v_system,v_unit);
  end loop;
  insert into public.audit_events(tenant_id,actor_user_id,action_code,entity_type,entity_id,after_data,request_id)
  values(v_tenant,v_actor,'STOCK_ADJUSTMENT_SUBMITTED','stock_approval_request',v_req::text,jsonb_build_object('request_no',v_no),p_request_id);
  return jsonb_build_object('request_id',v_req,'request_no',v_no,'status','PENDING');
end $fn$;

create or replace function public.approve_stock_adjustment(p_request_id uuid,p_approve boolean,p_note text default null)
returns jsonb language plpgsql security definer set search_path=public,private,pg_temp
as $fn$
declare v_req public.stock_approval_requests%rowtype; v_actor uuid:=auth.uid(); v_line record;
  v_doc uuid; v_doc_no text; v_avg numeric(16,4); v_qty numeric(16,3); v_balance numeric(14,3); v_type text;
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
    if v_line.delta_quantity=0 then continue; end if;
    select current_average_cost,valuation_quantity into v_avg,v_qty from public.tenant_medicines
      where id=v_line.tenant_medicine_id and tenant_id=v_req.tenant_id for update;
    if v_line.lot_id is not null then
      select on_hand_quantity into v_balance from public.stock_lots where id=v_line.lot_id and tenant_id=v_req.tenant_id for update;
      if v_line.counted_quantity<v_balance then
        update public.stock_lots set on_hand_quantity=v_line.counted_quantity,updated_at=now() where id=v_line.lot_id;
        insert into public.stock_movements(tenant_id,tenant_medicine_id,lot_id,document_id,movement_type,quantity_out,unit_cost,movement_value,balance_after,actor_user_id,request_id)
        values(v_req.tenant_id,v_line.tenant_medicine_id,v_line.lot_id,v_doc,'ADJUST_OUT',v_balance-v_line.counted_quantity,v_avg,(v_balance-v_line.counted_quantity)*v_avg,v_line.counted_quantity,v_actor,gen_random_uuid());
      else
        update public.stock_lots set on_hand_quantity=v_line.counted_quantity,updated_at=now() where id=v_line.lot_id;
        insert into public.stock_movements(tenant_id,tenant_medicine_id,lot_id,document_id,movement_type,quantity_in,unit_cost,movement_value,balance_after,actor_user_id,request_id)
        values(v_req.tenant_id,v_line.tenant_medicine_id,v_line.lot_id,v_doc,'ADJUST_IN',v_line.counted_quantity-v_balance,v_avg,(v_line.counted_quantity-v_balance)*v_avg,v_line.counted_quantity,v_actor,gen_random_uuid());
      end if;
    else
      if v_line.delta_quantity>0 then
        update public.tenant_medicines set valuation_quantity=valuation_quantity+v_line.delta_quantity where id=v_line.tenant_medicine_id;
        insert into public.stock_movements(tenant_id,tenant_medicine_id,document_id,movement_type,quantity_in,unit_cost,movement_value,balance_after,actor_user_id,request_id)
        values(v_req.tenant_id,v_line.tenant_medicine_id,v_doc,'ADJUST_IN',v_line.delta_quantity,v_avg,v_line.delta_quantity*v_avg,v_qty+v_line.delta_quantity,v_actor,gen_random_uuid());
      else
        if v_qty < abs(v_line.delta_quantity) then raise exception 'ADJUSTMENT_EXCEEDS_STOCK'; end if;
        update public.tenant_medicines set valuation_quantity=valuation_quantity-abs(v_line.delta_quantity) where id=v_line.tenant_medicine_id;
        insert into public.stock_movements(tenant_id,tenant_medicine_id,document_id,movement_type,quantity_out,unit_cost,movement_value,balance_after,actor_user_id,request_id)
        values(v_req.tenant_id,v_line.tenant_medicine_id,v_doc,'ADJUST_OUT',abs(v_line.delta_quantity),v_avg,abs(v_line.delta_quantity)*v_avg,v_qty-abs(v_line.delta_quantity),v_actor,gen_random_uuid());
      end if;
    end if;
  end loop;
  update public.stock_approval_requests set status='POSTED',decided_by=v_actor,decided_at=now(),decision_note=p_note,document_id=v_doc where id=p_request_id;
  insert into public.audit_events(tenant_id,actor_user_id,action_code,entity_type,entity_id,after_data)
    values(v_req.tenant_id,v_actor,'STOCK_ADJUSTMENT_POSTED','stock_document',v_doc::text,jsonb_build_object('request_no',v_req.request_no));
  return jsonb_build_object('request_id',p_request_id,'document_id',v_doc,'document_no',v_doc_no,'status','POSTED');
end $fn$;

-- Read-only reporting view. Tenant RLS is applied through base tables.
create view public.v_stock_on_hand with (security_invoker=true) as
select tm.tenant_id,tm.id as medicine_id,tm.local_code,coalesce(tm.local_name,mr.display_name) as medicine_name,
  mr.base_unit_code,tm.min_stock,tm.max_stock,tm.reorder_level,tm.valuation_quantity as on_hand_quantity,
  tm.current_average_cost,tm.valuation_quantity*tm.current_average_cost as stock_value,
  count(distinct sl.id) filter(where sl.on_hand_quantity>0) as active_lots,
  min(sl.expiry_date) filter(where sl.on_hand_quantity>0 and sl.expiry_date is not null) as nearest_expiry
from public.tenant_medicines tm join public.medicine_references mr on mr.id=tm.medicine_reference_id
left join public.stock_lots sl on sl.tenant_medicine_id=tm.id and sl.tenant_id=tm.tenant_id
group by tm.tenant_id,tm.id,mr.display_name,mr.base_unit_code;

-- Tenant isolation RLS and browser grants.
do $policies$
declare t text;
begin
  foreach t in array array['tenant_settings','external_sources','stock_lots','stock_documents','stock_document_lines',
    'stock_movements','stock_approval_requests','stock_approval_lines','stock_count_sessions','stock_count_lines',
    'procurement_plans','hospital_requisitions','hospital_requisition_lines','tenant_notifications','document_files']
  loop
    execute format('alter table public.%I enable row level security',t);
    execute format('create policy %I on public.%I for select to authenticated using (private.is_tenant_member(tenant_id))',t||'_read_member',t);
  end loop;
end $policies$;

create policy tenant_settings_admin_write on public.tenant_settings for all to authenticated
using(private.has_tenant_role(tenant_id,array['UNIT_ADMIN'])) with check(private.has_tenant_role(tenant_id,array['UNIT_ADMIN']));
create policy external_sources_admin_write on public.external_sources for all to authenticated
using(private.has_tenant_role(tenant_id,array['UNIT_ADMIN'])) with check(private.has_tenant_role(tenant_id,array['UNIT_ADMIN']));
create policy stock_lots_admin_read_only on public.stock_lots for all to authenticated
using(private.has_tenant_role(tenant_id,array['UNIT_ADMIN'])) with check(false);
create policy stock_documents_read_only on public.stock_documents for all to authenticated
using(private.has_tenant_role(tenant_id,array['UNIT_ADMIN'])) with check(false);
create policy stock_document_lines_read_only on public.stock_document_lines for all to authenticated
using(private.has_tenant_role(tenant_id,array['UNIT_ADMIN'])) with check(false);
create policy stock_movements_read_only on public.stock_movements for all to authenticated
using(private.has_tenant_role(tenant_id,array['UNIT_ADMIN'])) with check(false);
create policy stock_approval_requests_staff_submit_read on public.stock_approval_requests for insert to authenticated
with check(private.has_tenant_role(tenant_id,array['UNIT_ADMIN','STAFF']));
create policy stock_approval_requests_admin_update on public.stock_approval_requests for update to authenticated
using(private.has_tenant_role(tenant_id,array['UNIT_ADMIN'])) with check(private.has_tenant_role(tenant_id,array['UNIT_ADMIN']));
create policy stock_approval_lines_read_member on public.stock_approval_lines for select to authenticated
using(private.is_tenant_member(tenant_id));
create policy stock_count_sessions_admin_write on public.stock_count_sessions for all to authenticated
using(private.has_tenant_role(tenant_id,array['UNIT_ADMIN'])) with check(private.has_tenant_role(tenant_id,array['UNIT_ADMIN']));
create policy stock_count_lines_admin_write on public.stock_count_lines for all to authenticated
using(private.has_tenant_role(tenant_id,array['UNIT_ADMIN'])) with check(private.has_tenant_role(tenant_id,array['UNIT_ADMIN']));
create policy procurement_plans_admin_write on public.procurement_plans for all to authenticated
using(private.has_tenant_role(tenant_id,array['UNIT_ADMIN'])) with check(private.has_tenant_role(tenant_id,array['UNIT_ADMIN']));
create policy hospital_requisitions_staff_write on public.hospital_requisitions for all to authenticated
using(private.has_tenant_role(tenant_id,array['UNIT_ADMIN','STAFF'])) with check(private.has_tenant_role(tenant_id,array['UNIT_ADMIN','STAFF']));
create policy hospital_requisition_lines_staff_write on public.hospital_requisition_lines for all to authenticated
using(private.has_tenant_role(tenant_id,array['UNIT_ADMIN','STAFF'])) with check(private.has_tenant_role(tenant_id,array['UNIT_ADMIN','STAFF']));
create policy tenant_notifications_update_read on public.tenant_notifications for update to authenticated
using(private.is_tenant_member(tenant_id)) with check(private.is_tenant_member(tenant_id));
create policy document_files_admin_insert on public.document_files for insert to authenticated
with check(private.has_tenant_role(tenant_id,array['UNIT_ADMIN']));

grant select on public.tenant_settings,public.external_sources,public.stock_lots,public.stock_documents,public.stock_document_lines,
  public.stock_movements,public.stock_approval_requests,public.stock_approval_lines,public.stock_count_sessions,
  public.stock_count_lines,public.procurement_plans,public.hospital_requisitions,public.hospital_requisition_lines,
  public.tenant_notifications,public.document_files,public.v_stock_on_hand to authenticated;
grant insert,update,delete on public.tenant_settings,public.external_sources,public.stock_count_sessions,public.stock_count_lines,
  public.procurement_plans,public.hospital_requisitions,public.hospital_requisition_lines,public.tenant_notifications to authenticated;
grant execute on function public.post_stock_receipt(jsonb,uuid,boolean) to authenticated;
grant execute on function public.post_stock_issue(jsonb,uuid) to authenticated;
grant execute on function public.submit_stock_adjustment(jsonb,uuid) to authenticated;
grant execute on function public.approve_stock_adjustment(uuid,boolean,text) to authenticated;

-- Immutable history: browser roles cannot mutate posted documents, lots or ledger rows.
revoke insert,update,delete on public.stock_lots,public.stock_documents,public.stock_document_lines,public.stock_movements from authenticated;
revoke insert,update,delete on public.stock_approval_requests,public.stock_approval_lines from authenticated;
