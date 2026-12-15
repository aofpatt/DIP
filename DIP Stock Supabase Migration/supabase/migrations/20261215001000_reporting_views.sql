-- Reporting views: one source of truth for screen, print and export datasets.
create or replace view public.v_stock_movement_register with (security_invoker=true) as
select m.id,m.tenant_id,m.tenant_medicine_id as medicine_id,m.lot_id,m.document_id,m.document_line_id,
  d.document_no,d.document_type,d.document_date,d.source_name,d.destination_name,d.requester_name,d.receiver_name,
  d.department,d.purpose,d.notes,m.movement_type,m.quantity_in,m.quantity_out,m.unit_cost,m.movement_value,
  m.balance_after,m.actor_user_id,m.created_at,l.lot_number,l.expiry_date,
  coalesce(tm.local_name,mr.display_name,mr.generic_name) as medicine_name,mr.base_unit_code
from public.stock_movements m
join public.stock_documents d on d.id=m.document_id
join public.tenant_medicines tm on tm.id=m.tenant_medicine_id
join public.medicine_references mr on mr.id=tm.medicine_reference_id
left join public.stock_lots l on l.id=m.lot_id;

create or replace view public.v_stock_expiry_register with (security_invoker=true) as
select l.id,l.tenant_id,l.tenant_medicine_id as medicine_id,l.location_id,l.lot_number,l.expiry_date,
  l.received_date,l.received_quantity,l.on_hand_quantity,l.actual_unit_cost,
  l.on_hand_quantity*l.actual_unit_cost as stock_value,
  coalesce(tm.local_name,mr.display_name,mr.generic_name) as medicine_name,mr.base_unit_code,
  loc.name as location_name,
  case when l.expiry_date is null then 'UNKNOWN'
    when l.expiry_date<current_date then 'EXPIRED'
    when l.expiry_date<=current_date+coalesce(ts.near_expiry_days,90) then 'NEAR_EXPIRY'
    else 'VALID' end as expiry_status
from public.stock_lots l
join public.tenant_medicines tm on tm.id=l.tenant_medicine_id
join public.medicine_references mr on mr.id=tm.medicine_reference_id
join public.stock_locations loc on loc.id=l.location_id
left join public.tenant_settings ts on ts.tenant_id=l.tenant_id
where l.on_hand_quantity>0;

create or replace view public.v_stock_consumption_monthly with (security_invoker=true) as
select m.tenant_id,m.tenant_medicine_id as medicine_id,
  date_trunc('month',d.document_date)::date as month_start,
  sum(m.quantity_out) as issued_quantity,
  sum(m.movement_value) as issued_value,
  count(*) as movement_count
from public.stock_movements m
join public.stock_documents d on d.id=m.document_id
where m.movement_type='ISSUE'
group by m.tenant_id,m.tenant_medicine_id,date_trunc('month',d.document_date)::date;

create or replace view public.v_stock_fiscal_summary with (security_invoker=true) as
select m.tenant_id,m.tenant_medicine_id as medicine_id,
  (extract(year from d.document_date)::integer + case when extract(month from d.document_date)>=10 then 544 else 543 end) as fiscal_year,
  sum(m.quantity_in) as total_received,
  sum(m.quantity_out) as total_issued,
  sum(case when m.movement_type in ('ADJUST_IN','ADJUST_OUT') then m.quantity_in-m.quantity_out else 0 end) as net_adjustment,
  sum(m.quantity_in-m.quantity_out) as net_movement,
  sum(m.movement_value) filter(where m.quantity_in>0) as received_value,
  sum(m.movement_value) filter(where m.quantity_out>0) as issued_value,
  count(*) as movement_count
from public.stock_movements m
join public.stock_documents d on d.id=m.document_id
group by m.tenant_id,m.tenant_medicine_id,
  (extract(year from d.document_date)::integer + case when extract(month from d.document_date)>=10 then 544 else 543 end);

create or replace view public.v_stock_procurement_recommendation with (security_invoker=true) as
with usage as (
 select tenant_id,medicine_id,avg(issued_quantity) as avg_monthly
 from public.v_stock_consumption_monthly
 where month_start>=date_trunc('month',current_date)-interval '6 months'
 group by tenant_id,medicine_id
)
select s.tenant_id,s.medicine_id,s.medicine_name,s.base_unit_code,s.on_hand_quantity,
  coalesce(u.avg_monthly,0) as average_monthly_consumption,
  ceil(coalesce(u.avg_monthly,0)*0.5) as safety_stock,
  ceil(coalesce(u.avg_monthly,0)*1.5) as reorder_point,
  greatest(0,ceil(coalesce(u.avg_monthly,0)*3.5-s.on_hand_quantity)) as suggested_order_quantity,
  s.current_average_cost,s.stock_value
from public.v_stock_on_hand s
left join usage u on u.tenant_id=s.tenant_id and u.medicine_id=s.medicine_id;

grant select on public.v_stock_movement_register,public.v_stock_expiry_register,
  public.v_stock_consumption_monthly,public.v_stock_fiscal_summary,public.v_stock_procurement_recommendation to authenticated;
