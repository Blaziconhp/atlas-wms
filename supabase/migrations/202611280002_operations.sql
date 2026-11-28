begin;
-- All physical writes use the operation gateway. Caller identity always comes from Auth.
create table public.operation_requests(tenant_id uuid not null references public.tenants(id),request_id uuid not null,action text not null,payload jsonb not null,result jsonb not null,created_at timestamptz not null default now(),primary key(tenant_id,request_id));
create table public.purchase_orders(id uuid primary key default gen_random_uuid(),tenant_id uuid not null,reference text not null,supplier_id uuid not null,warehouse_id uuid not null,status text not null default 'open' check(status in ('open','received','cancelled')),created_at timestamptz not null default now(),unique(tenant_id,id),unique(tenant_id,reference),foreign key(tenant_id,supplier_id) references public.suppliers(tenant_id,id),foreign key(tenant_id,warehouse_id) references public.warehouses(tenant_id,id));
create table public.purchase_order_lines(id uuid primary key default gen_random_uuid(),tenant_id uuid not null,purchase_order_id uuid not null,product_id uuid not null,quantity numeric(18,3) not null check(quantity>0),unit_price numeric(14,2) not null default 0 check(unit_price>=0 and unit_price<>'NaN'::numeric),unique(tenant_id,id),unique(purchase_order_id,product_id),foreign key(tenant_id,purchase_order_id) references public.purchase_orders(tenant_id,id),foreign key(tenant_id,product_id) references public.products(tenant_id,id));
create table public.adjustment_requests(id uuid primary key default gen_random_uuid(),tenant_id uuid not null,lot_id uuid not null,quantity numeric(18,3) not null check(quantity<>0),reason text not null,status text not null default 'pending' check(status in ('pending','approved','rejected')),requested_by uuid not null references auth.users(id),approved_by uuid references auth.users(id),created_at timestamptz not null default now(),unique(tenant_id,id),foreign key(tenant_id,lot_id) references public.stock_lots(tenant_id,id));
create table public.receipts(id uuid primary key default gen_random_uuid(),tenant_id uuid not null,reference text not null,supplier_id uuid,product_id uuid not null,warehouse_id uuid not null,quantity numeric(18,3) not null check(quantity>0),accepted numeric(18,3),batch text not null default '',expires_on date,manufactured_on date,mrp numeric(14,2),serials text[] not null default '{}',package_quantities jsonb not null default '{}',status text not null default 'received' check(status in ('received','qc_passed','putaway','rejected')),reason text,lot_id uuid,purchase_order_id uuid,created_at timestamptz not null default now(),created_by uuid not null references auth.users(id),unique(tenant_id,id),unique(tenant_id,reference),foreign key(tenant_id,supplier_id) references public.suppliers(tenant_id,id),foreign key(tenant_id,product_id) references public.products(tenant_id,id),foreign key(tenant_id,warehouse_id) references public.warehouses(tenant_id,id),foreign key(tenant_id,lot_id) references public.stock_lots(tenant_id,id),foreign key(tenant_id,purchase_order_id) references public.purchase_orders(tenant_id,id),check(accepted between 0 and quantity),check(expires_on is null or manufactured_on is null or expires_on>=manufactured_on));
create table public.orders(id uuid primary key default gen_random_uuid(),tenant_id uuid not null references public.tenants(id),reference text not null,channel text not null default 'manual' check(channel in ('manual','excel','api','webhook','shopify','marketplace','b2b','offline','custom')),customer_name text not null,address jsonb not null default '{}',warehouse_id uuid,status text not null default 'open' check(status in ('open','allocated','picked','packed','shipped','cancelled')),created_by uuid not null references auth.users(id),created_at timestamptz not null default now(),unique(tenant_id,id),unique(tenant_id,channel,reference),foreign key(tenant_id,warehouse_id) references public.warehouses(tenant_id,id));
create table public.order_lines(id uuid primary key default gen_random_uuid(),tenant_id uuid not null,order_id uuid not null,product_id uuid not null,quantity numeric(18,3) not null check(quantity>0),unit_price numeric(14,2) not null default 0 check(unit_price>=0 and unit_price<>'NaN'::numeric),unique(tenant_id,id),unique(order_id,product_id),foreign key(tenant_id,order_id) references public.orders(tenant_id,id),foreign key(tenant_id,product_id) references public.products(tenant_id,id));
create table public.allocations(id uuid primary key default gen_random_uuid(),tenant_id uuid not null,order_id uuid not null,line_id uuid not null,lot_id uuid not null,quantity numeric(18,3) not null check(quantity>0),status text not null default 'reserved' check(status in ('reserved','picked','shipped','released')),unique(tenant_id,id),foreign key(tenant_id,order_id) references public.orders(tenant_id,id),foreign key(tenant_id,line_id) references public.order_lines(tenant_id,id),foreign key(tenant_id,lot_id) references public.stock_lots(tenant_id,id));
alter table public.products add constraint serial_tracking_configuration check(not(tracking in ('serial','batch_serial') and serialization in ('carton','pallet')));
alter table public.handling_units add column status text not null default 'available' check(status in ('available','reserved','picked','shipped','damaged','unpacked'));
alter table public.handling_units add column quantity numeric(18,3) not null default 1 check(quantity>0);
alter table public.handling_units add column allocation_id uuid;
alter table public.handling_units add constraint handling_allocation_tenant foreign key(tenant_id,allocation_id) references public.allocations(tenant_id,id);
create table public.shipments(id uuid primary key default gen_random_uuid(),tenant_id uuid not null,order_id uuid not null,carrier text not null,awb text not null,packages integer not null check(packages>0),created_at timestamptz not null default now(),unique(tenant_id,id),unique(tenant_id,order_id),unique(tenant_id,carrier,awb),foreign key(tenant_id,order_id) references public.orders(tenant_id,id));
create table public.returns(id uuid primary key default gen_random_uuid(),tenant_id uuid not null,allocation_id uuid not null,quantity numeric(18,3) not null check(quantity>0),reason text not null,return_type text not null default 'customer' check(return_type in ('customer','rto')),disposition text not null check(disposition in ('restock','damaged')),serials text[] not null default '{}',created_at timestamptz not null default now(),unique(tenant_id,id),foreign key(tenant_id,allocation_id) references public.allocations(tenant_id,id));
create table public.transfers(id uuid primary key default gen_random_uuid(),tenant_id uuid not null,from_lot uuid not null,to_bin uuid not null,quantity numeric(18,3) not null check(quantity>0),status text not null default 'in_transit' check(status in ('in_transit','received')),serials text[] not null default '{}',destination_lot uuid,created_at timestamptz not null default now(),unique(tenant_id,id),foreign key(tenant_id,from_lot) references public.stock_lots(tenant_id,id),foreign key(tenant_id,to_bin) references public.bins(tenant_id,id),foreign key(tenant_id,destination_lot) references public.stock_lots(tenant_id,id));
create table public.count_exceptions(id uuid primary key default gen_random_uuid(),tenant_id uuid not null,session_id uuid not null,counter_id uuid not null references auth.users(id),sku text,serial text,note text not null,status text not null default 'open' check(status in ('open','resolved')),resolution text,resolved_by uuid references auth.users(id),created_at timestamptz not null default now(),unique(tenant_id,id),foreign key(tenant_id,session_id) references public.count_sessions(tenant_id,id));
create table public.count_schedules(id uuid primary key default gen_random_uuid(),tenant_id uuid not null,bin_id uuid not null,counter_id uuid not null,recounter_id uuid not null,interval_days integer not null check(interval_days between 1 and 366),next_due date not null,priority integer not null default 50 check(priority between 0 and 100),purpose text not null,status text not null default 'active' check(status in ('active','paused')),created_at timestamptz not null default now(),unique(tenant_id,id),foreign key(tenant_id,bin_id) references public.bins(tenant_id,id),foreign key(tenant_id,counter_id) references public.memberships(tenant_id,user_id),foreign key(tenant_id,recounter_id) references public.memberships(tenant_id,user_id),check(counter_id<>recounter_id));
alter table public.count_snapshots add column expected_serials text[] not null default '{}';
alter table public.count_sessions add column reason text;
alter table public.count_sessions add column approved_by uuid references auth.users(id);
alter table public.count_sessions add column approved_at timestamptz;
create or replace function public.start_blind_count(p_tenant uuid,p_bin uuid,p_counter uuid,p_recounter uuid) returns uuid language plpgsql security definer set search_path='' as $$
declare v_id uuid;
begin
 if not public.has_role(p_tenant,array['owner','admin','manager']::public.wms_role[]) then raise exception 'Forbidden' using errcode='42501'; end if;
 if p_counter=p_recounter or p_counter=auth.uid() or p_recounter=auth.uid() then raise exception 'Independent counters required'; end if;
 if not exists(select 1 from public.memberships where tenant_id=p_tenant and user_id=p_counter and role='counter') or not exists(select 1 from public.memberships where tenant_id=p_tenant and user_id=p_recounter and role='counter') then raise exception 'Invalid counter assignment'; end if;
 perform 1 from public.bins where tenant_id=p_tenant and id=p_bin for update;
 if not found then raise exception 'Bin not found'; end if;
 insert into public.count_sessions(tenant_id,bin_id) values(p_tenant,p_bin) returning id into v_id;
 insert into public.count_snapshots(session_id,tenant_id,lot_id,expected) select v_id,p_tenant,id,on_hand from public.stock_lots where tenant_id=p_tenant and bin_id=p_bin;
 update public.count_snapshots s set expected_serials=coalesce((select array_agg(h.serial order by h.serial) from public.handling_units h where h.tenant_id=p_tenant and h.lot_id=s.lot_id and h.status in ('available','reserved','picked') and not exists(select 1 from public.handling_units ch where ch.tenant_id=h.tenant_id and ch.parent_id=h.id and ch.status<>'unpacked')),'{}') where s.session_id=v_id and s.tenant_id=p_tenant;
 insert into public.count_assignments values(v_id,p_tenant,1,p_counter),(v_id,p_tenant,2,p_recounter);
 insert into public.audit_events(tenant_id,actor,action,entity_id) values(p_tenant,auth.uid(),'count.started',v_id);
 return v_id;
end $$;

-- Keep failed/replayed operations atomic and stop duplicate API transactions.
create function public.wms_operation(p_tenant uuid,p_action text,p_data jsonb,p_request uuid) returns jsonb language plpgsql security definer set search_path='' as $function$
declare
 v_result jsonb; v_request public.operation_requests; v_id uuid; v_other uuid; v_bin uuid; v_warehouse uuid;
 v_product public.products; v_receipt public.receipts; v_order public.orders; v_line record; v_lot public.stock_lots; v_allocation public.allocations; v_transfer public.transfers; v_count public.count_sessions;
 v_row record; v_item jsonb; v_qty numeric; v_remaining numeric; v_take numeric; v_round integer; v_role public.wms_role;
 v_serials text[]; v_expected text[]; v_scanned text[]; v_serial text; v_num integer; v_payload jsonb; v_found boolean;
begin
 if p_request is null or p_data is null or jsonb_typeof(p_data)<>'object' then raise exception 'A request ID and object payload are required'; end if;
 select role into v_role from public.memberships where tenant_id=p_tenant and user_id=auth.uid();
 if v_role is null then raise exception 'Workspace access denied' using errcode='42501'; end if;
 if p_action in ('count_submit','count_exception') then
  if v_role <> 'counter' then raise exception 'Only assigned counters can submit counts' using errcode='42501'; end if;
 elsif p_action in ('receive','putaway','pick','pack','ship','transfer_receive','return_receive') then
  if v_role not in ('owner','admin','manager','operator') then raise exception 'Operational access denied' using errcode='42501'; end if;
 elsif v_role not in ('owner','admin','manager') then raise exception 'Management access required' using errcode='42501'; end if;
 -- One transaction at a time per tenant initially; bin locks also coordinate with existing RPCs.
 perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(p_tenant::text,1));
 select * into v_request from public.operation_requests where tenant_id=p_tenant and request_id=p_request;
 if found then
  if v_request.action<>p_action or v_request.payload<>p_data then raise exception 'Request ID reused with different data'; end if;
  return v_request.result;
 end if;
 perform 1 from public.bins where tenant_id=p_tenant order by id for update;
 v_serials:=array(select jsonb_array_elements_text(coalesce(p_data->'serials','[]'::jsonb)));
 if cardinality(v_serials)<>(select count(distinct x) from unnest(v_serials) x) or exists(select 1 from unnest(v_serials) x where length(trim(x)) not between 1 and 200) then raise exception 'Duplicate or empty serial scan'; end if;
 if p_data ? 'quantity' then
  v_qty:=(p_data->>'quantity')::numeric;
  if v_qty is null or v_qty<=0 or v_qty<>round(v_qty,3) or v_qty::text in ('NaN','Infinity','-Infinity') then raise exception 'Quantity must be positive with at most 3 decimals'; end if;
 end if;
 case p_action
 when 'purchase_order_create' then
  if jsonb_typeof(p_data->'lines')<>'array' or jsonb_array_length(p_data->'lines') not between 1 and 500 then raise exception 'Purchase order requires 1 to 500 lines'; end if;
  insert into public.purchase_orders(tenant_id,reference,supplier_id,warehouse_id) values(p_tenant,public.wms_text(p_data,'reference'),(p_data->>'supplier_id')::uuid,(p_data->>'warehouse_id')::uuid) returning id into v_id;
  for v_item in select * from jsonb_array_elements(p_data->'lines') loop
   v_qty:=(v_item->>'quantity')::numeric;
   if v_qty is null or v_qty<=0 or v_qty<>round(v_qty,3) or v_qty::text in ('NaN','Infinity','-Infinity') then raise exception 'Invalid purchase quantity'; end if;
   insert into public.purchase_order_lines(tenant_id,purchase_order_id,product_id,quantity,unit_price) values(p_tenant,v_id,(v_item->>'product_id')::uuid,v_qty,coalesce((v_item->>'unit_price')::numeric,0));
  end loop;
 when 'purchase_order_cancel' then
  select id into strict v_id from public.purchase_orders where tenant_id=p_tenant and id=(p_data->>'purchase_order_id')::uuid and status='open' for update;
  if exists(select 1 from public.receipts where tenant_id=p_tenant and purchase_order_id=v_id and status<>'rejected') then raise exception 'Resolve received stock before cancelling the purchase order'; end if;
  update public.purchase_orders set status='cancelled' where id=v_id;
 when 'adjustment_request' then
  v_qty:=(p_data->>'delta')::numeric;
  if v_qty is null or v_qty=0 or v_qty<>round(v_qty,3) or v_qty::text in ('NaN','Infinity','-Infinity') then raise exception 'A nonzero signed adjustment is required'; end if;
  select * into strict v_lot from public.stock_lots where tenant_id=p_tenant and id=(p_data->>'lot_id')::uuid;
  select * into strict v_product from public.products where tenant_id=p_tenant and id=v_lot.product_id;
  if v_product.tracking in ('serial','batch_serial') or v_product.serialization<>'none' then raise exception 'Use serial identity investigation for serialized stock'; end if;
  insert into public.adjustment_requests(tenant_id,lot_id,quantity,reason,requested_by) values(p_tenant,v_lot.id,v_qty,public.wms_text(p_data,'reason'),auth.uid()) returning id into v_id;
 when 'adjustment_approve' then
  select * into strict v_row from public.adjustment_requests where tenant_id=p_tenant and id=(p_data->>'adjustment_id')::uuid for update;
  if v_row.status<>'pending' or v_row.requested_by=auth.uid() then raise exception 'A different supervisor must approve a pending adjustment'; end if;
  perform public.wms_move(p_tenant,v_row.lot_id,v_row.quantity,'Approved adjustment: '||v_row.reason);
  update public.adjustment_requests set status='approved',approved_by=auth.uid() where id=v_row.id;v_id:=v_row.id;
 when 'adjustment_reject' then
  update public.adjustment_requests set status='rejected',approved_by=auth.uid() where tenant_id=p_tenant and id=(p_data->>'adjustment_id')::uuid and status='pending' returning id into v_id;
  if not found then raise exception 'Pending adjustment not found'; end if;
 when 'receive' then
  select * into strict v_product from public.products where tenant_id=p_tenant and id=(p_data->>'product_id')::uuid and not archived;
  if v_qty is null then raise exception 'Quantity required'; end if;
  if not exists(select 1 from public.warehouses where tenant_id=p_tenant and id=(p_data->>'warehouse_id')::uuid and not archived) then raise exception 'Choose an active warehouse'; end if;
  if nullif(p_data->>'supplier_id','') is not null and not exists(select 1 from public.suppliers where tenant_id=p_tenant and id=(p_data->>'supplier_id')::uuid and not archived) then raise exception 'Choose an active supplier'; end if;
  if nullif(p_data->>'mrp','') is not null and ((p_data->>'mrp')::numeric<0 or (p_data->>'mrp')::numeric::text in ('NaN','Infinity','-Infinity')) then raise exception 'Invalid MRP'; end if;
  if nullif(p_data->>'manufactured_on','')::date>current_date then raise exception 'Manufacturing date cannot be in the future'; end if;
  if v_product.tracking in ('batch','expiry','batch_serial') and coalesce(trim(p_data->>'batch'),'')='' then raise exception 'Batch is required for this product'; end if;
  if v_product.tracking='expiry' and (nullif(p_data->>'expires_on','') is null or (p_data->>'expires_on')::date<=current_date) then raise exception 'A future expiry date is required'; end if;
  if v_product.tracking in ('serial','batch_serial') or v_product.serialization='unit' then
   if v_qty<>trunc(v_qty) or cardinality(v_serials)<>v_qty then raise exception 'Scan one unique serial per unit'; end if;
  elsif v_product.serialization in ('carton','pallet') then
   if cardinality(v_serials)=0 then raise exception 'Scan handling-unit serials'; end if;
   v_remaining:=0;
   foreach v_serial in array v_serials loop
    v_take:=(p_data->'handling_quantities'->>v_serial)::numeric;
    if v_take is null or v_take<=0 or v_take<>trunc(v_take) or v_take::text in ('NaN','Infinity','-Infinity') then raise exception 'Enter the unit quantity in every carton/pallet'; end if;
    v_remaining:=v_remaining+v_take;
   end loop;
   if v_remaining<>v_qty then raise exception 'Handling-unit contents must equal received quantity'; end if;
  elsif cardinality(v_serials)>0 then raise exception 'This product does not use serialisation'; end if;
  if exists(select 1 from public.handling_units where tenant_id=p_tenant and serial=any(v_serials)) then raise exception 'A serial already exists'; end if;
  if exists(select 1 from public.receipts where tenant_id=p_tenant and status not in ('putaway','rejected') and serials && v_serials) then raise exception 'A serial is already on an open receipt'; end if;
  if nullif(p_data->>'purchase_order_id','') is not null then
   select id into strict v_other from public.purchase_orders where tenant_id=p_tenant and id=(p_data->>'purchase_order_id')::uuid and supplier_id=nullif(p_data->>'supplier_id','')::uuid and warehouse_id=(p_data->>'warehouse_id')::uuid and status='open' for update;
   select quantity into strict v_remaining from public.purchase_order_lines where tenant_id=p_tenant and purchase_order_id=v_other and product_id=v_product.id;
   if v_qty+coalesce((select sum(coalesce(accepted,quantity)) from public.receipts where tenant_id=p_tenant and purchase_order_id=v_other and product_id=v_product.id and status<>'rejected'),0)>v_remaining then raise exception 'Receipt exceeds the open purchase quantity'; end if;
  else v_other:=null; end if;
  insert into public.receipts(tenant_id,purchase_order_id,reference,supplier_id,product_id,warehouse_id,quantity,batch,expires_on,manufactured_on,mrp,serials,package_quantities,created_by)
  values(p_tenant,v_other,public.wms_text(p_data,'reference'),nullif(p_data->>'supplier_id','')::uuid,v_product.id,(p_data->>'warehouse_id')::uuid,v_qty,coalesce(p_data->>'batch',''),nullif(p_data->>'expires_on','')::date,nullif(p_data->>'manufactured_on','')::date,nullif(p_data->>'mrp','')::numeric,v_serials,coalesce(p_data->'handling_quantities','{}'::jsonb),auth.uid()) returning id into v_id;
 when 'receipt_qc' then
  select * into strict v_receipt from public.receipts where tenant_id=p_tenant and id=(p_data->>'receipt_id')::uuid for update;
  if v_receipt.status<>'received' then raise exception 'Receipt is not awaiting QC'; end if;
  v_qty:=(p_data->>'accepted')::numeric;
  if v_qty is null or v_qty<0 or v_qty>v_receipt.quantity or v_qty<>round(v_qty,3) or v_qty::text in ('NaN','Infinity','-Infinity') then raise exception 'Invalid accepted quantity'; end if;
  if cardinality(v_receipt.serials)>0 and v_qty not in (0,v_receipt.quantity) then raise exception 'Serialized receipts require separate accepted and rejected receipt lines'; end if;
  update public.receipts set accepted=v_qty,reason=public.wms_text(p_data,'reason'),status=case when v_qty=0 then 'rejected' else 'qc_passed' end where id=v_receipt.id;
  v_id:=v_receipt.id;
 when 'putaway' then
  select * into strict v_receipt from public.receipts where tenant_id=p_tenant and id=(p_data->>'receipt_id')::uuid for update;
  if v_receipt.status<>'qc_passed' then raise exception 'Receipt must pass QC before putaway'; end if;
  select id into strict v_bin from public.bins where tenant_id=p_tenant and id=(p_data->>'bin_id')::uuid and warehouse_id=v_receipt.warehouse_id;
  perform public.wms_assert_bin(p_tenant,v_bin);
  select * into strict v_product from public.products where tenant_id=p_tenant and id=v_receipt.product_id;
  if v_receipt.expires_on<=current_date then raise exception 'Expired stock cannot be made available'; end if;
  v_id:=public.wms_lot(p_tenant,v_product.id,v_bin,v_receipt.batch,v_receipt.expires_on,v_receipt.manufactured_on,v_receipt.mrp);
  perform public.wms_move(p_tenant,v_id,v_receipt.accepted,'GRN '||v_receipt.reference);
  foreach v_serial in array v_receipt.serials loop
   insert into public.handling_units(tenant_id,serial,level,lot_id,quantity) values(p_tenant,v_serial,case when v_product.serialization in ('carton','pallet') then v_product.serialization else 'unit' end,v_id,case when v_product.serialization in ('carton','pallet') then (v_receipt.package_quantities->>v_serial)::numeric else 1 end);
  end loop;
  update public.receipts set status='putaway',lot_id=v_id where id=v_receipt.id;
  if v_receipt.purchase_order_id is not null and not exists(select 1 from public.purchase_order_lines l where l.tenant_id=p_tenant and l.purchase_order_id=v_receipt.purchase_order_id and l.quantity>coalesce((select sum(r.accepted) from public.receipts r where r.tenant_id=p_tenant and r.purchase_order_id=l.purchase_order_id and r.product_id=l.product_id and r.status='putaway'),0)) then update public.purchase_orders set status='received' where id=v_receipt.purchase_order_id and tenant_id=p_tenant; end if;
  v_id:=v_receipt.id;
 when 'order_create' then
  if jsonb_typeof(p_data->'lines')<>'array' or jsonb_array_length(p_data->'lines') not between 1 and 500 then raise exception 'Order requires 1 to 500 lines'; end if;
  insert into public.orders(tenant_id,reference,channel,customer_name,address,warehouse_id,created_by) values(p_tenant,public.wms_text(p_data,'reference'),coalesce(p_data->>'channel','manual'),public.wms_text(p_data,'customer_name'),coalesce(p_data->'address','{}'::jsonb),nullif(p_data->>'warehouse_id','')::uuid,auth.uid()) returning id into v_id;
  for v_item in select * from jsonb_array_elements(p_data->'lines') loop
   v_qty:=(v_item->>'quantity')::numeric;
   if v_qty is null or v_qty<=0 or v_qty<>round(v_qty,3) or v_qty::text in ('NaN','Infinity','-Infinity') then raise exception 'Invalid order quantity'; end if;
   select * into strict v_product from public.products where tenant_id=p_tenant and id=(v_item->>'product_id')::uuid and not archived;
   if (v_product.tracking in ('serial','batch_serial') or v_product.serialization='unit') and v_qty<>trunc(v_qty) then raise exception 'Serialized orders require whole units'; end if;
   insert into public.order_lines(tenant_id,order_id,product_id,quantity,unit_price) values(p_tenant,v_id,v_product.id,v_qty,coalesce((v_item->>'unit_price')::numeric,0));
  end loop;
 when 'allocate' then
  select * into strict v_order from public.orders where tenant_id=p_tenant and id=(p_data->>'order_id')::uuid for update;
  if v_order.status<>'open' then raise exception 'Only open orders can be allocated'; end if;
  -- A single eligible warehouse must cover every line; FEFO is applied inside that warehouse.
  v_warehouse:=null;
  for v_row in select id from public.warehouses where tenant_id=p_tenant and not archived and (v_order.warehouse_id is null or id=v_order.warehouse_id) order by code,id loop
   v_found:=true;
   for v_line in select * from public.order_lines where tenant_id=p_tenant and order_id=v_order.id order by product_id loop
    select coalesce(sum(s.on_hand-s.reserved),0) into v_qty from public.stock_lots s join public.bins b on b.id=s.bin_id and b.tenant_id=s.tenant_id where s.tenant_id=p_tenant and s.product_id=v_line.product_id and b.warehouse_id=v_row.id and (s.expires_on is null or s.expires_on>current_date) and not exists(select 1 from public.count_sessions c where c.tenant_id=p_tenant and c.bin_id=s.bin_id and c.status not in ('closed','cancelled'));
    if v_qty<v_line.quantity then v_found:=false; exit; end if;
   end loop;
   if v_found then v_warehouse:=v_row.id; exit; end if;
  end loop;
  if v_warehouse is null then raise exception 'No eligible warehouse can fulfil the complete order'; end if;
  for v_line in select * from public.order_lines where tenant_id=p_tenant and order_id=v_order.id order by product_id loop
   select * into strict v_product from public.products where tenant_id=p_tenant and id=v_line.product_id;

   v_remaining:=v_line.quantity;
   for v_lot in select s.* from public.stock_lots s join public.bins b on b.id=s.bin_id and b.tenant_id=s.tenant_id where s.tenant_id=p_tenant and s.product_id=v_line.product_id and b.warehouse_id=v_warehouse and s.on_hand>s.reserved and (s.expires_on is null or s.expires_on>current_date) and not exists(select 1 from public.count_sessions c where c.tenant_id=p_tenant and c.bin_id=s.bin_id and c.status not in ('closed','cancelled')) order by s.expires_on nulls last,s.manufactured_on nulls last,s.id for update of s loop
    v_take:=least(v_remaining,v_lot.on_hand-v_lot.reserved);
    insert into public.allocations(tenant_id,order_id,line_id,lot_id,quantity) values(p_tenant,v_order.id,v_line.id,v_lot.id,v_take) returning id into v_id;
    update public.stock_lots set reserved=reserved+v_take where id=v_lot.id;
    if v_product.tracking in ('serial','batch_serial') or v_product.serialization<>'none' then
     v_qty:=v_take;
     for v_row in select h.* from public.handling_units h where h.tenant_id=p_tenant and h.lot_id=v_lot.id and h.status='available' and not exists(select 1 from public.handling_units ch where ch.tenant_id=p_tenant and ch.parent_id=h.id and ch.status<>'unpacked') order by h.quantity desc,h.serial for update of h loop
      if v_row.quantity<=v_qty then
       update public.handling_units set status='reserved',allocation_id=v_id where id=v_row.id;
       v_qty:=v_qty-v_row.quantity;
      end if;
      exit when v_qty=0;
     end loop;
     if v_qty<>0 then raise exception 'Available serial/container contents cannot fulfil this quantity exactly. Unpack a container before allocation'; end if;
    end if;
    v_remaining:=v_remaining-v_take; exit when v_remaining=0;
   end loop;
   if v_remaining<>0 then raise exception 'Stock changed; allocation rolled back'; end if;
  end loop;
  update public.orders set status='allocated',warehouse_id=v_warehouse where id=v_order.id; v_id:=v_order.id;
 when 'order_cancel' then
  select * into strict v_order from public.orders where tenant_id=p_tenant and id=(p_data->>'order_id')::uuid for update;
  if v_order.status not in ('open','allocated') then raise exception 'Only open or allocated orders can be cancelled'; end if;
  if exists(select 1 from public.allocations where tenant_id=p_tenant and order_id=v_order.id and status='picked') then raise exception 'Unpick all picked allocations before cancelling this order'; end if;
  for v_allocation in select * from public.allocations where tenant_id=p_tenant and order_id=v_order.id and status='reserved' order by lot_id loop
   select * into strict v_lot from public.stock_lots where id=v_allocation.lot_id and tenant_id=p_tenant for update;
   perform public.wms_assert_bin(p_tenant,v_lot.bin_id);
   update public.stock_lots set reserved=reserved-v_allocation.quantity where id=v_lot.id;
   update public.allocations set status='released' where id=v_allocation.id;
   update public.handling_units set status='available',allocation_id=null where tenant_id=p_tenant and allocation_id=v_allocation.id;
  end loop;
  update public.orders set status='cancelled' where id=v_order.id; v_id:=v_order.id;
 when 'pick' then
  select * into strict v_allocation from public.allocations where tenant_id=p_tenant and id=(p_data->>'allocation_id')::uuid for update;
  select * into strict v_order from public.orders where tenant_id=p_tenant and id=v_allocation.order_id for update;
  select * into strict v_lot from public.stock_lots where tenant_id=p_tenant and id=v_allocation.lot_id for update;
  if v_allocation.status<>'reserved' or v_order.status<>'allocated' then raise exception 'Allocation is not awaiting picking'; end if;
  perform public.wms_assert_bin(p_tenant,v_lot.bin_id);
  if v_lot.expires_on<=current_date then raise exception 'Allocated stock has expired; supervisor must release the order'; end if;
  if not exists(select 1 from public.bins where tenant_id=p_tenant and id=v_lot.bin_id and code=p_data->>'bin_code') then raise exception 'Scan the correct source bin'; end if;
  if not exists(select 1 from public.products where tenant_id=p_tenant and id=v_lot.product_id and (sku=p_data->>'sku' or ean=p_data->>'sku')) then raise exception 'Product scan does not match'; end if;
  select coalesce(array_agg(serial order by serial),'{}') into v_expected from public.handling_units where tenant_id=p_tenant and allocation_id=v_allocation.id;
  if cardinality(v_expected)>0 and (select array_agg(x order by x) from unnest(v_serials) x) is distinct from v_expected then raise exception 'Scan exactly the allocated serial identities'; end if;
  if cardinality(v_expected)=0 and cardinality(v_serials)>0 then raise exception 'Unexpected serial scans'; end if;
  update public.allocations set status='picked' where id=v_allocation.id;
  update public.handling_units set status='picked' where tenant_id=p_tenant and allocation_id=v_allocation.id;
  if not exists(select 1 from public.allocations where tenant_id=p_tenant and order_id=v_order.id and status='reserved') then update public.orders set status='picked' where id=v_order.id; end if;
  v_id:=v_allocation.id;
 when 'unpack_order' then
  update public.orders set status='picked' where tenant_id=p_tenant and id=(p_data->>'order_id')::uuid and status='packed' returning id into v_id;
  if not found then raise exception 'Only packed, unshipped orders can be unpacked'; end if;
 when 'unpick' then
  select * into strict v_allocation from public.allocations where tenant_id=p_tenant and id=(p_data->>'allocation_id')::uuid and status='picked' for update;
  select * into strict v_order from public.orders where tenant_id=p_tenant and id=v_allocation.order_id and status in ('allocated','picked') for update;
  select * into strict v_lot from public.stock_lots where tenant_id=p_tenant and id=v_allocation.lot_id for update;
  perform public.wms_assert_bin(p_tenant,v_lot.bin_id);
  if not exists(select 1 from public.bins where tenant_id=p_tenant and id=v_lot.bin_id and code=p_data->>'bin_code') then raise exception 'Scan the source bin after returning the picked stock'; end if;
  select coalesce(array_agg(serial order by serial),'{}') into v_expected from public.handling_units where tenant_id=p_tenant and allocation_id=v_allocation.id;
  if (select array_agg(x order by x) from unnest(v_serials) x) is distinct from (select array_agg(x order by x) from unnest(v_expected) x) then raise exception 'Return exactly the picked serial identities'; end if;
  update public.allocations set status='reserved' where id=v_allocation.id;
  update public.handling_units set status='reserved' where tenant_id=p_tenant and allocation_id=v_allocation.id;
  update public.orders set status='allocated' where id=v_order.id;v_id:=v_allocation.id;
 when 'pack' then
  select * into strict v_order from public.orders where tenant_id=p_tenant and id=(p_data->>'order_id')::uuid for update;
  if v_order.status<>'picked' then raise exception 'All allocations must be picked before packing'; end if;
  -- A pack verification list must cover every SKU and its exact order quantity.
  if jsonb_typeof(p_data->'checks')<>'array' or jsonb_array_length(p_data->'checks')<>(select count(*) from public.order_lines where tenant_id=p_tenant and order_id=v_order.id) then raise exception 'Verify every order line at packing'; end if;
  for v_line in select l.*,p.sku from public.order_lines l join public.products p on p.id=l.product_id and p.tenant_id=l.tenant_id where l.tenant_id=p_tenant and l.order_id=v_order.id loop
   if (select count(*) from jsonb_array_elements(p_data->'checks') x where x->>'sku'=v_line.sku and (x->>'quantity')::numeric=v_line.quantity)<>1 then raise exception 'Packing quantity or SKU mismatch'; end if;
  end loop;
  update public.orders set status='packed' where id=v_order.id; v_id:=v_order.id;
 when 'ship' then
  select * into strict v_order from public.orders where tenant_id=p_tenant and id=(p_data->>'order_id')::uuid for update;
  if v_order.status<>'packed' then raise exception 'Order must be packed before dispatch'; end if;
  for v_allocation in select * from public.allocations where tenant_id=p_tenant and order_id=v_order.id order by lot_id loop
   select * into strict v_lot from public.stock_lots where tenant_id=p_tenant and id=v_allocation.lot_id for update;
   perform public.wms_assert_bin(p_tenant,v_lot.bin_id);
   if v_lot.expires_on<=current_date then raise exception 'Expired stock cannot be dispatched'; end if;
   update public.stock_lots set reserved=reserved-v_allocation.quantity where id=v_lot.id;
   perform public.wms_move(p_tenant,v_lot.id,-v_allocation.quantity,'Dispatch '||v_order.reference);
   update public.allocations set status='shipped' where id=v_allocation.id;
   update public.handling_units set status='shipped' where tenant_id=p_tenant and allocation_id=v_allocation.id;
  end loop;
  insert into public.shipments(tenant_id,order_id,carrier,awb,packages) values(p_tenant,v_order.id,public.wms_text(p_data,'carrier'),public.wms_text(p_data,'awb'),(p_data->>'packages')::integer) returning id into v_id;
  update public.orders set status='shipped' where id=v_order.id;
 when 'return_receive' then
  select * into strict v_allocation from public.allocations where tenant_id=p_tenant and id=(p_data->>'allocation_id')::uuid for update;
  if v_allocation.status<>'shipped' then raise exception 'Return requires a shipped allocation'; end if;
  if v_qty is null or v_qty+coalesce((select sum(quantity) from public.returns where tenant_id=p_tenant and allocation_id=v_allocation.id),0)>v_allocation.quantity then raise exception 'Return exceeds dispatched quantity'; end if;
  select * into strict v_lot from public.stock_lots where tenant_id=p_tenant and id=v_allocation.lot_id for update;
  select * into strict v_product from public.products where tenant_id=p_tenant and id=v_lot.product_id;
  if v_product.tracking in ('serial','batch_serial') or v_product.serialization<>'none' then
   if coalesce((select sum(quantity) from public.handling_units where tenant_id=p_tenant and serial=any(v_serials) and allocation_id=v_allocation.id),0)<>v_qty or exists(select 1 from unnest(v_serials) x where not exists(select 1 from public.handling_units h where h.tenant_id=p_tenant and h.serial=x and h.allocation_id=v_allocation.id and h.status='shipped')) then raise exception 'Return serials must match dispatched identities'; end if;
  elsif cardinality(v_serials)>0 then raise exception 'Unexpected serials'; end if;
  if p_data->>'disposition'='restock' then
   if v_lot.expires_on<=current_date then raise exception 'Expired returns cannot be restocked'; end if;
   perform public.wms_move(p_tenant,v_lot.id,v_qty,'Customer return');
   update public.handling_units set status='available',allocation_id=null where tenant_id=p_tenant and allocation_id=v_allocation.id and serial=any(v_serials);
  elsif p_data->>'disposition'='damaged' then
   update public.handling_units set status='damaged' where tenant_id=p_tenant and allocation_id=v_allocation.id and serial=any(v_serials);
  else raise exception 'Choose restock or damaged after return QC'; end if;
  insert into public.returns(tenant_id,allocation_id,quantity,reason,disposition,serials,return_type) values(p_tenant,v_allocation.id,v_qty,public.wms_text(p_data,'reason'),p_data->>'disposition',v_serials,coalesce(p_data->>'return_type','customer')) returning id into v_id;
 when 'transfer_send' then
  select * into strict v_lot from public.stock_lots where tenant_id=p_tenant and id=(p_data->>'lot_id')::uuid for update;
  select id into strict v_bin from public.bins where tenant_id=p_tenant and id=(p_data->>'to_bin')::uuid and id<>v_lot.bin_id;
  perform public.wms_assert_bin(p_tenant,v_bin);
  select * into strict v_product from public.products where tenant_id=p_tenant and id=v_lot.product_id;
  if v_qty is null or v_qty>v_lot.on_hand-v_lot.reserved then raise exception 'Insufficient available stock for transfer'; end if;
  if v_product.tracking in ('serial','batch_serial') or v_product.serialization<>'none' then
   if coalesce((select sum(quantity) from public.handling_units where tenant_id=p_tenant and serial=any(v_serials) and lot_id=v_lot.id and status='available'),0)<>v_qty or exists(select 1 from unnest(v_serials) x where not exists(select 1 from public.handling_units h where h.tenant_id=p_tenant and h.serial=x and h.lot_id=v_lot.id and h.status='available' and not exists(select 1 from public.handling_units ch where ch.parent_id=h.id and ch.tenant_id=p_tenant and ch.status<>'unpacked'))) then raise exception 'Transfer serial identity mismatch'; end if;
  elsif cardinality(v_serials)>0 then raise exception 'Unexpected serials'; end if;
  perform public.wms_move(p_tenant,v_lot.id,-v_qty,'Transfer sent');
  with recursive ancestors as(select parent_id id from public.handling_units where tenant_id=p_tenant and serial=any(v_serials) union select h.parent_id from public.handling_units h join ancestors a on h.id=a.id where h.tenant_id=p_tenant) update public.handling_units set status='unpacked' where tenant_id=p_tenant and id in(select id from ancestors);
  update public.handling_units set lot_id=null,parent_id=null where tenant_id=p_tenant and serial=any(v_serials);
  insert into public.transfers(tenant_id,from_lot,to_bin,quantity,serials) values(p_tenant,v_lot.id,v_bin,v_qty,v_serials) returning id into v_id;
 when 'transfer_receive' then
  select * into strict v_transfer from public.transfers where tenant_id=p_tenant and id=(p_data->>'transfer_id')::uuid for update;
  if v_transfer.status<>'in_transit' then raise exception 'Transfer already received'; end if;
  if (select array_agg(x order by x) from unnest(v_serials) x) is distinct from (select array_agg(x order by x) from unnest(v_transfer.serials) x) then raise exception 'Confirm every in-transit serial'; end if;
  select * into strict v_lot from public.stock_lots where tenant_id=p_tenant and id=v_transfer.from_lot;
  perform public.wms_assert_bin(p_tenant,v_transfer.to_bin);
  v_id:=public.wms_lot(p_tenant,v_lot.product_id,v_transfer.to_bin,v_lot.batch,v_lot.expires_on,v_lot.manufactured_on,v_lot.mrp);
  perform public.wms_move(p_tenant,v_id,v_transfer.quantity,'Transfer received');
  update public.handling_units set lot_id=v_id where tenant_id=p_tenant and serial=any(v_transfer.serials);
  update public.transfers set status='received',destination_lot=v_id where id=v_transfer.id; v_id:=v_transfer.id;
 when 'handling_pack' then
  select * into strict v_lot from public.stock_lots where tenant_id=p_tenant and id=(p_data->>'lot_id')::uuid for update;
  perform public.wms_assert_bin(p_tenant,v_lot.bin_id);
  if p_data->>'level' not in ('carton','pallet') or cardinality(v_serials)=0 then raise exception 'Choose a carton/pallet and scan its contents'; end if;
  v_qty:=0;
  foreach v_serial in array v_serials loop
   select * into strict v_row from public.handling_units where tenant_id=p_tenant and serial=v_serial and lot_id=v_lot.id and parent_id is null and status='available' for update;
   if p_data->>'level'='carton' and v_row.level<>'unit' then raise exception 'Cartons contain units; pallets contain cartons or units'; end if;
   v_qty:=v_qty+v_row.quantity;
  end loop;
  insert into public.handling_units(tenant_id,serial,level,lot_id,quantity) values(p_tenant,public.wms_text(p_data,'container_serial'),p_data->>'level',v_lot.id,v_qty) returning id into v_id;
  update public.handling_units set parent_id=v_id where tenant_id=p_tenant and serial=any(v_serials);
 when 'handling_unpack' then
  select * into strict v_row from public.handling_units where tenant_id=p_tenant and id=(p_data->>'handling_id')::uuid and status='available' and level in ('carton','pallet') for update;
  select * into strict v_lot from public.stock_lots where tenant_id=p_tenant and id=v_row.lot_id for update;
  perform public.wms_assert_bin(p_tenant,v_lot.bin_id);
  if exists(select 1 from public.handling_units where tenant_id=p_tenant and parent_id=v_row.id) then
   if exists(with recursive contents as(select * from public.handling_units where tenant_id=p_tenant and parent_id=v_row.id union all select h.* from public.handling_units h join contents c on h.parent_id=c.id where h.tenant_id=p_tenant) select 1 from contents where status not in ('available','unpacked')) then raise exception 'Container contents are already allocated or moved'; end if;
   update public.handling_units set parent_id=null where tenant_id=p_tenant and parent_id=v_row.id;
  else
   if cardinality(v_serials)<>v_row.quantity then raise exception 'Assign a unique serial to each unpacked unit'; end if;
   foreach v_serial in array v_serials loop insert into public.handling_units(tenant_id,serial,level,lot_id,quantity,parent_id) values(p_tenant,v_serial,'unit',v_lot.id,1,v_row.id); end loop;
  end if;
  with recursive ancestors as(select parent_id id from public.handling_units where tenant_id=p_tenant and id=v_row.id union select h.parent_id from public.handling_units h join ancestors a on h.id=a.id where h.tenant_id=p_tenant) update public.handling_units set status='unpacked' where tenant_id=p_tenant and id in(select id from ancestors);
  update public.handling_units set status='unpacked' where id=v_row.id;v_id:=v_row.id;
 when 'count_start' then
  v_id:=public.start_blind_count(p_tenant,(p_data->>'bin_id')::uuid,(p_data->>'counter_id')::uuid,(p_data->>'recounter_id')::uuid);
  update public.count_snapshots s set expected_serials=coalesce((select array_agg(h.serial order by h.serial) from public.handling_units h where h.tenant_id=p_tenant and h.lot_id=s.lot_id and h.status in ('available','reserved','picked') and not exists(select 1 from public.handling_units ch where ch.tenant_id=h.tenant_id and ch.parent_id=h.id and ch.status<>'unpacked')),'{}') where s.session_id=v_id and s.tenant_id=p_tenant;
 when 'count_schedule_create' then
  if not exists(select 1 from public.memberships where tenant_id=p_tenant and user_id=(p_data->>'counter_id')::uuid and role='counter') or not exists(select 1 from public.memberships where tenant_id=p_tenant and user_id=(p_data->>'recounter_id')::uuid and role='counter') then raise exception 'Assign two dedicated counter accounts'; end if;
  insert into public.count_schedules(tenant_id,bin_id,counter_id,recounter_id,interval_days,next_due,priority,purpose) values(p_tenant,(p_data->>'bin_id')::uuid,(p_data->>'counter_id')::uuid,(p_data->>'recounter_id')::uuid,(p_data->>'interval_days')::integer,(p_data->>'next_due')::date,(p_data->>'priority')::integer,public.wms_text(p_data,'purpose')) returning id into v_id;
 when 'count_schedule_run' then
  v_num:=0;
  for v_row in select * from public.count_schedules where tenant_id=p_tenant and status='active' and next_due<=current_date order by priority desc,next_due,id for update loop
   if not exists(select 1 from public.count_sessions where tenant_id=p_tenant and bin_id=v_row.bin_id and status not in ('closed','cancelled')) then
    v_id:=public.start_blind_count(p_tenant,v_row.bin_id,v_row.counter_id,v_row.recounter_id);
    update public.count_schedules set next_due=current_date+interval_days where id=v_row.id;v_num:=v_num+1;
   end if;
  end loop;
 when 'count_exception' then
  select * into strict v_count from public.count_sessions where tenant_id=p_tenant and id=(p_data->>'session_id')::uuid and status not in ('closed','cancelled');
  if not exists(select 1 from public.count_assignments where tenant_id=p_tenant and session_id=v_count.id and counter_id=auth.uid()) then raise exception 'Only an assigned counter can report an exception'; end if;
  insert into public.count_exceptions(tenant_id,session_id,counter_id,sku,serial,note) values(p_tenant,v_count.id,auth.uid(),nullif(p_data->>'sku',''),nullif(p_data->>'serial',''),public.wms_text(p_data,'note')) returning id into v_id;
 when 'count_exception_resolve' then
  update public.count_exceptions set status='resolved',resolution=public.wms_text(p_data,'reason'),resolved_by=auth.uid() where tenant_id=p_tenant and id=(p_data->>'exception_id')::uuid and status='open' returning id into v_id;
  if not found then raise exception 'Open count exception not found'; end if;
 when 'count_submit' then
  select * into strict v_count from public.count_sessions where tenant_id=p_tenant and id=(p_data->>'session_id')::uuid for update;
  select round into strict v_round from public.count_assignments where tenant_id=p_tenant and session_id=v_count.id and counter_id=auth.uid();
  if (v_round=1 and v_count.status<>'open') or (v_round=2 and v_count.status<>'recount') then raise exception 'This count round is not open'; end if;
  if not exists(select 1 from public.bins where tenant_id=p_tenant and id=v_count.bin_id and code=p_data->>'bin_code') then raise exception 'Scan assigned bin'; end if;
  if jsonb_typeof(p_data->'observations')<>'array' then raise exception 'Submit count observations'; end if;
  -- Counter sends identities, never expected quantities or internal snapshot rows.
  if jsonb_array_length(p_data->'observations')<>(select count(*) from public.count_snapshots where tenant_id=p_tenant and session_id=v_count.id) then raise exception 'Count every assigned stock identity, including zero observations'; end if;
  for v_item in select * from jsonb_array_elements(p_data->'observations') loop
   select s.* into strict v_lot from public.stock_lots s join public.products p on p.id=s.product_id and p.tenant_id=s.tenant_id where s.tenant_id=p_tenant and s.bin_id=v_count.bin_id and p.sku=v_item->>'sku' and s.batch=coalesce(v_item->>'batch','') and s.expires_on is not distinct from nullif(v_item->>'expires_on','')::date;
   if not exists(select 1 from public.count_snapshots where tenant_id=p_tenant and session_id=v_count.id and lot_id=v_lot.id) then raise exception 'Unexpected stock identity; supervisor review required'; end if;
   v_qty:=(v_item->>'quantity')::numeric; v_scanned:=array(select jsonb_array_elements_text(coalesce(v_item->'serials','[]'::jsonb)));
   if v_qty is null or v_qty<0 or v_qty<>round(v_qty,3) or v_qty::text in ('NaN','Infinity','-Infinity') or cardinality(v_scanned)<>(select count(distinct x) from unnest(v_scanned) x) then raise exception 'Invalid count or duplicate serial'; end if;
   select * into strict v_product from public.products where id=v_lot.product_id and tenant_id=p_tenant;

   if (v_product.tracking in ('serial','batch_serial') or v_product.serialization='unit') and cardinality(v_scanned)<>v_qty then raise exception 'Scan each counted unit'; end if;
   if v_product.tracking not in ('serial','batch_serial') and v_product.serialization='none' and cardinality(v_scanned)>0 then raise exception 'Unexpected serial scans'; end if;
   insert into public.count_observations(tenant_id,session_id,round,lot_id,quantity,counter_id,serials) values(p_tenant,v_count.id,v_round,v_lot.id,v_qty,auth.uid(),v_scanned);
  end loop;
  update public.count_sessions set status=case when v_round=1 then 'recount' else 'review' end where id=v_count.id; v_id:=v_count.id;
 when 'count_approve' then
  select * into strict v_count from public.count_sessions where tenant_id=p_tenant and id=(p_data->>'session_id')::uuid for update;
  if v_count.status<>'review' then raise exception 'Two independent rounds must be completed'; end if;
  if exists(select 1 from public.count_assignments where tenant_id=p_tenant and session_id=v_count.id and counter_id=auth.uid()) then raise exception 'Counters cannot approve their own variance'; end if;
  if exists(select 1 from public.count_exceptions where tenant_id=p_tenant and session_id=v_count.id and status='open') then raise exception 'Resolve all unexpected identity exceptions before approval'; end if;
  -- Never auto-create/remove serialized identities on a quantity-only adjustment.
  for v_row in select s.*,a.quantity as first_qty,b.quantity as second_qty,a.serials as first_serials,b.serials as second_serials from public.count_snapshots s join public.count_observations a on a.session_id=s.session_id and a.lot_id=s.lot_id and a.round=1 join public.count_observations b on b.session_id=s.session_id and b.lot_id=s.lot_id and b.round=2 where s.tenant_id=p_tenant and s.session_id=v_count.id loop
   if v_row.first_qty<>v_row.second_qty or (select array_agg(x order by x) from unnest(v_row.first_serials) x) is distinct from (select array_agg(x order by x) from unnest(v_row.second_serials) x) then raise exception 'Independent counts disagree; cancel and schedule a fresh count'; end if;
   if exists(select 1 from public.stock_lots l join public.products p on p.id=l.product_id and p.tenant_id=l.tenant_id where l.id=v_row.lot_id and l.tenant_id=p_tenant and (p.tracking in ('serial','batch_serial') or p.serialization<>'none')) and (v_row.second_qty<>v_row.expected or (select array_agg(x order by x) from unnest(v_row.second_serials) x) is distinct from (select array_agg(x order by x) from unnest(v_row.expected_serials) x)) then raise exception 'Serial identity variance requires investigation; stock was not adjusted'; end if;
   select * into strict v_lot from public.stock_lots where tenant_id=p_tenant and id=v_row.lot_id for update;
   if v_lot.on_hand<>v_row.expected then raise exception 'Stock moved after snapshot'; end if;
   if v_row.second_qty<v_lot.reserved then raise exception 'Variance would invalidate reservations'; end if;
  end loop;
  update public.count_sessions set status='closed',reason=public.wms_text(p_data,'reason'),approved_by=auth.uid(),approved_at=now() where id=v_count.id;
  for v_row in select s.lot_id,s.expected,b.quantity from public.count_snapshots s join public.count_observations b on b.session_id=s.session_id and b.lot_id=s.lot_id and b.round=2 where s.tenant_id=p_tenant and s.session_id=v_count.id loop
   if v_row.quantity<>v_row.expected then perform public.wms_move(p_tenant,v_row.lot_id,v_row.quantity-v_row.expected,'Approved cycle count: '||public.wms_text(p_data,'reason')); end if;
  end loop; v_id:=v_count.id;
 when 'count_cancel' then
  select * into strict v_count from public.count_sessions where tenant_id=p_tenant and id=(p_data->>'session_id')::uuid for update;
  if v_count.status in ('closed','cancelled') then raise exception 'Count already closed'; end if;
  update public.count_sessions set status='cancelled',reason=public.wms_text(p_data,'reason') where id=v_count.id; v_id:=v_count.id;
 else raise exception 'Unknown operation';
 end case;
 v_result:=jsonb_build_object('id',v_id,'action',p_action);
 insert into public.audit_events(tenant_id,actor,action,entity_id,details) values(p_tenant,auth.uid(),p_action,v_id,jsonb_build_object('request_id',p_request));
 insert into public.operation_requests values(p_tenant,p_request,p_action,p_data,v_result,now());
 return v_result;
end $function$;
-- Helpers are deliberately inaccessible to API roles. They run only from trusted transactions.
create function public.wms_text(d jsonb,k text) returns text language plpgsql immutable set search_path='' as $$ declare v text:=trim(d->>k); begin if v is null or length(v) not between 1 and 500 then raise exception 'Missing or invalid %',k; end if; return v; end $$;
create function public.wms_assert_bin(t uuid,b uuid) returns void language plpgsql set search_path='' as $$ begin if exists(select 1 from public.count_sessions where tenant_id=t and bin_id=b and status not in ('closed','cancelled')) then raise exception 'Bin locked for blind count'; end if; end $$;
create function public.wms_lot(t uuid,p uuid,b uuid,batch_no text,exp date,mfg date,price numeric) returns uuid language plpgsql set search_path='' as $$ declare v uuid; begin
 insert into public.stock_lots(tenant_id,product_id,bin_id,batch,expires_on,manufactured_on,mrp) values(t,p,b,batch_no,exp,mfg,price) on conflict(tenant_id,product_id,bin_id,batch,expires_on) do nothing;
 select id into strict v from public.stock_lots where tenant_id=t and product_id=p and bin_id=b and batch=batch_no and expires_on is not distinct from exp;
 if exists(select 1 from public.stock_lots where id=v and (manufactured_on is distinct from mfg or mrp is distinct from price)) then raise exception 'Batch metadata conflicts with existing stock'; end if; return v;
end $$;
create function public.wms_move(t uuid,l uuid,q numeric,why text) returns void language plpgsql set search_path='' as $$ declare v public.stock_lots; begin
 select * into strict v from public.stock_lots where tenant_id=t and id=l for update;
 perform public.wms_assert_bin(t,v.bin_id);
 if q is null or q=0 or q<>round(q,3) or q::text in ('NaN','Infinity','-Infinity') or v.on_hand+q<v.reserved then raise exception 'Stock movement would invalidate available inventory'; end if;
 update public.stock_lots set on_hand=on_hand+q where tenant_id=t and id=l;
 insert into public.inventory_ledger(tenant_id,lot_id,quantity,reason,request_key,actor) values(t,l,q,why,gen_random_uuid(),auth.uid());
end $$;
revoke all on function public.wms_text(jsonb,text),public.wms_assert_bin(uuid,uuid),public.wms_lot(uuid,uuid,uuid,text,date,date,numeric),public.wms_move(uuid,uuid,numeric,text) from public,anon,authenticated;
revoke all on function public.wms_operation(uuid,text,jsonb,uuid) from public,anon;
grant execute on function public.wms_operation(uuid,text,jsonb,uuid) to authenticated;
do $$ declare t text; begin
 foreach t in array array['operation_requests','count_schedules','purchase_orders','purchase_order_lines','adjustment_requests','receipts','orders','order_lines','allocations','shipments','returns','transfers'] loop
 execute format('alter table public.%I enable row level security',t);
 execute format('alter table public.%I force row level security',t);
 execute format('revoke all on public.%I from anon,authenticated',t);
 if t<>'operation_requests' then
 execute format('grant select on public.%I to authenticated',t);
 execute format('create policy read_scope on public.%I for select to authenticated using(public.has_role(tenant_id,array[''owner'',''admin'',''manager'',''operator'',''viewer'']::public.wms_role[]))',t);
 end if;
 execute format('create index on public.%I(tenant_id)',t);
 end loop;
end $$;
-- Operators need stock identities for scanning, while dedicated counters remain blind.
drop policy read_scope on public.stock_lots;
create policy read_scope on public.stock_lots for select to authenticated using(public.has_role(tenant_id,array['owner','admin','manager','operator','viewer']::public.wms_role[]));
drop policy read_scope on public.handling_units;
create policy read_scope on public.handling_units for select to authenticated using(public.has_role(tenant_id,array['owner','admin','manager','operator','viewer']::public.wms_role[]));
alter table public.count_exceptions enable row level security;
alter table public.count_exceptions force row level security;
revoke all on public.count_exceptions from anon,authenticated;
grant select on public.count_exceptions to authenticated;
create policy exception_read on public.count_exceptions for select to authenticated using(public.has_role(tenant_id,array['owner','admin','manager']::public.wms_role[]) or (counter_id=auth.uid() and public.has_role(tenant_id,array['counter']::public.wms_role[])));
-- Blind task discovery exposes identities only, never quantities or previous observations.
create function public.wms_count_tasks(p_tenant uuid) returns jsonb language sql stable security definer set search_path='' as $$
 select coalesce(jsonb_agg(jsonb_build_object('session_id',c.id,'bin_code',b.code,'status',c.status,'round',a.round,'identities',(select coalesce(jsonb_agg(jsonb_build_object('sku',p.sku,'batch',l.batch,'expires_on',l.expires_on)),'[]'::jsonb) from public.count_snapshots s join public.stock_lots l on l.id=s.lot_id and l.tenant_id=s.tenant_id join public.products p on p.id=l.product_id and p.tenant_id=l.tenant_id where s.session_id=c.id and s.tenant_id=p_tenant))),'[]'::jsonb) from public.count_assignments a join public.count_sessions c on c.id=a.session_id and c.tenant_id=a.tenant_id join public.bins b on b.id=c.bin_id and b.tenant_id=c.tenant_id where a.tenant_id=p_tenant and a.counter_id=auth.uid() and c.status not in ('closed','cancelled') and public.has_role(p_tenant,array['counter']::public.wms_role[])
$$;
revoke all on function public.wms_count_tasks(uuid) from public,anon;
grant execute on function public.wms_count_tasks(uuid) to authenticated;
create function public.wms_team(p_tenant uuid) returns jsonb language plpgsql stable security definer set search_path='' as $$ begin
 if not public.has_role(p_tenant,array['owner','admin','manager']::public.wms_role[]) then raise exception 'Management access required' using errcode='42501'; end if;
 return (select coalesce(jsonb_agg(jsonb_build_object('user_id',m.user_id,'role',m.role,'email',u.email)),'[]'::jsonb) from public.memberships m join auth.users u on u.id=m.user_id where m.tenant_id=p_tenant);
end $$;
revoke all on function public.wms_team(uuid) from public,anon;
grant execute on function public.wms_team(uuid) to authenticated;
alter table public.products add column archived boolean not null default false;
alter table public.warehouses add column archived boolean not null default false;
alter table public.suppliers add column archived boolean not null default false;
create function public.wms_master_save(p_tenant uuid,p_kind text,p_id uuid,p_data jsonb) returns void language plpgsql security definer set search_path='' as $$ declare v_product public.products; v_archived boolean:=coalesce((p_data->>'archived')::boolean,false); begin
 if not public.has_role(p_tenant,array['owner','admin','manager']::public.wms_role[]) then raise exception 'Management access required' using errcode='42501'; end if;
 perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(p_tenant::text,1));
 if p_kind='products' then
  select * into strict v_product from public.products where tenant_id=p_tenant and id=p_id for update;
  if (v_product.tracking<>p_data->>'tracking' or v_product.serialization<>p_data->>'serialization' or v_archived) and (exists(select 1 from public.stock_lots where tenant_id=p_tenant and product_id=p_id and (on_hand>0 or reserved>0)) or exists(select 1 from public.receipts where tenant_id=p_tenant and product_id=p_id and status in ('received','qc_passed')) or exists(select 1 from public.order_lines l join public.orders o on o.id=l.order_id and o.tenant_id=l.tenant_id where l.tenant_id=p_tenant and l.product_id=p_id and o.status not in ('shipped','cancelled'))) then raise exception 'Resolve stock, receipts and open orders before changing tracking or archiving'; end if;
  update public.products set name=public.wms_text(p_data,'name'),sku=public.wms_text(p_data,'sku'),ean=nullif(p_data->>'ean',''),hsn=nullif(p_data->>'hsn',''),gst=nullif(p_data->>'gst','')::numeric,uom=public.wms_text(p_data,'uom'),tracking=p_data->>'tracking',serialization=p_data->>'serialization',archived=v_archived where tenant_id=p_tenant and id=p_id;
 elsif p_kind='warehouses' then
  if v_archived and (exists(select 1 from public.bins b join public.stock_lots l on l.bin_id=b.id and l.tenant_id=b.tenant_id where b.tenant_id=p_tenant and b.warehouse_id=p_id and l.on_hand>0) or exists(select 1 from public.receipts where tenant_id=p_tenant and warehouse_id=p_id and status in ('received','qc_passed'))) then raise exception 'Resolve warehouse stock and receipts before archiving'; end if;
  update public.warehouses set code=public.wms_text(p_data,'code'),name=public.wms_text(p_data,'name'),archived=v_archived where tenant_id=p_tenant and id=p_id;
 elsif p_kind='suppliers' then update public.suppliers set code=public.wms_text(p_data,'code'),name=public.wms_text(p_data,'name'),archived=v_archived where tenant_id=p_tenant and id=p_id;
 else raise exception 'Unknown master'; end if;
 if not found then raise exception 'Master record not found'; end if;
 insert into public.audit_events(tenant_id,actor,action,entity_id,details) values(p_tenant,auth.uid(),'master.updated',p_id,jsonb_build_object('kind',p_kind,'archived',v_archived));
end $$;
revoke all on function public.wms_master_save(uuid,text,uuid,jsonb) from public,anon;
grant execute on function public.wms_master_save(uuid,text,uuid,jsonb) to authenticated;
create function public.wms_assign_member(p_tenant uuid,p_email text,p_role public.wms_role) returns uuid language plpgsql security definer set search_path='' as $$ declare v_actor public.wms_role; v_old public.wms_role; v_user uuid; begin
 select role into v_actor from public.memberships where tenant_id=p_tenant and user_id=auth.uid();
 if v_actor is null or v_actor not in ('owner','admin') then raise exception 'Owner or administrator required' using errcode='42501'; end if;
 perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(p_tenant::text,1));
 select id into strict v_user from auth.users where lower(email)=lower(trim(p_email));
 select role into v_old from public.memberships where tenant_id=p_tenant and user_id=v_user;
 if v_actor<>'owner' and (p_role in ('owner','admin') or v_old in ('owner','admin')) then raise exception 'Only an owner can manage owner/admin access'; end if;
 if v_old='owner' and p_role<>'owner' and (select count(*) from public.memberships where tenant_id=p_tenant and role='owner')<=1 then raise exception 'Keep at least one workspace owner'; end if;
 if exists(select 1 from public.count_assignments a join public.count_sessions c on c.id=a.session_id and c.tenant_id=a.tenant_id where a.tenant_id=p_tenant and a.counter_id=v_user and c.status not in ('closed','cancelled')) then raise exception 'Complete or cancel active assigned counts before changing this role'; end if;
 insert into public.memberships(tenant_id,user_id,role) values(p_tenant,v_user,p_role) on conflict(tenant_id,user_id) do update set role=excluded.role;
 insert into public.audit_events(tenant_id,actor,action,entity_id,details) values(p_tenant,auth.uid(),'member.role_changed',v_user,jsonb_build_object('role',p_role));return v_user;
end $$;
revoke all on function public.wms_assign_member(uuid,text,public.wms_role) from public,anon;
grant execute on function public.wms_assign_member(uuid,text,public.wms_role) to authenticated;
commit;

