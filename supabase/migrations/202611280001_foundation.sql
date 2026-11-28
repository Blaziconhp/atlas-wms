begin;
create extension if not exists pgcrypto;
create type public.wms_role as enum ('owner','admin','manager','operator','counter','viewer');
create table public.tenants(id uuid primary key default gen_random_uuid(),name text not null check(length(trim(name)) between 1 and 200),created_at timestamptz not null default now());
create table public.memberships(tenant_id uuid not null references public.tenants(id),user_id uuid not null references auth.users(id),role public.wms_role not null,primary key(tenant_id,user_id));
create function public.has_role(t uuid, allowed public.wms_role[] default enum_range(null::public.wms_role)) returns boolean language sql stable security definer set search_path='' as $$ select exists(select 1 from public.memberships where tenant_id=t and user_id=auth.uid() and role=any(allowed)) $$;
revoke all on function public.has_role(uuid,public.wms_role[]) from public;
grant execute on function public.has_role(uuid,public.wms_role[]) to authenticated;
create table public.warehouses(id uuid primary key default gen_random_uuid(),tenant_id uuid not null references public.tenants(id),code text not null check(length(trim(code)) between 1 and 40),name text not null check(length(trim(name)) between 1 and 200),created_at timestamptz not null default now(),unique(tenant_id,code),unique(tenant_id,id));
create table public.suppliers(id uuid primary key default gen_random_uuid(),tenant_id uuid not null references public.tenants(id),code text not null check(length(trim(code)) between 1 and 40),name text not null check(length(trim(name)) between 1 and 200),created_at timestamptz not null default now(),unique(tenant_id,code),unique(tenant_id,id));
create table public.products(id uuid primary key default gen_random_uuid(),tenant_id uuid not null references public.tenants(id),sku text not null check(length(trim(sku)) between 1 and 80),name text not null check(length(trim(name)) between 1 and 200),tracking text not null default 'quantity' check(tracking in ('quantity','batch','expiry','serial','batch_serial')),serialization text not null default 'none' check(serialization in ('none','unit','carton','pallet')),ean text,hsn text,gst numeric(5,2) check(gst between 0 and 100),uom text not null default 'each',created_at timestamptz not null default now(),unique(tenant_id,sku),unique(tenant_id,id));
create table public.bins(id uuid primary key default gen_random_uuid(),tenant_id uuid not null,warehouse_id uuid not null,code text not null,zone text,rack text,unique(tenant_id,id),unique(tenant_id,warehouse_id,code),foreign key(tenant_id,warehouse_id) references public.warehouses(tenant_id,id));
create table public.stock_lots(id uuid primary key default gen_random_uuid(),tenant_id uuid not null,product_id uuid not null,bin_id uuid not null,batch text not null default '',expires_on date,manufactured_on date,mrp numeric(14,2) check(mrp>=0),on_hand numeric(18,3) not null default 0 check(on_hand>=0),reserved numeric(18,3) not null default 0 check(reserved>=0 and reserved<=on_hand),unique(tenant_id,id),foreign key(tenant_id,product_id) references public.products(tenant_id,id),foreign key(tenant_id,bin_id) references public.bins(tenant_id,id),check(expires_on is null or manufactured_on is null or expires_on>=manufactured_on),unique nulls not distinct(tenant_id,product_id,bin_id,batch,expires_on));
create table public.handling_units(id uuid primary key default gen_random_uuid(),tenant_id uuid not null references public.tenants(id),serial text not null,level text not null check(level in ('unit','carton','pallet')),parent_id uuid,lot_id uuid,unique(tenant_id,serial),unique(tenant_id,id),foreign key(tenant_id,parent_id) references public.handling_units(tenant_id,id),foreign key(tenant_id,lot_id) references public.stock_lots(tenant_id,id),check(parent_id is distinct from id));
create table public.inventory_ledger(id uuid primary key default gen_random_uuid(),tenant_id uuid not null,lot_id uuid not null,quantity numeric(18,3) not null check(quantity<>0),reason text not null,request_key uuid not null,actor uuid not null references auth.users(id),created_at timestamptz not null default now(),unique(tenant_id,request_key),foreign key(tenant_id,lot_id) references public.stock_lots(tenant_id,id));
create table public.audit_events(id uuid primary key default gen_random_uuid(),tenant_id uuid not null references public.tenants(id),actor uuid,action text not null,entity_id uuid,details jsonb not null default '{}',created_at timestamptz not null default now());
create table public.count_sessions(id uuid primary key default gen_random_uuid(),tenant_id uuid not null,bin_id uuid not null,status text not null default 'open' check(status in ('open','recount','review','closed','cancelled')),created_at timestamptz not null default now(),unique(tenant_id,id),foreign key(tenant_id,bin_id) references public.bins(tenant_id,id));
create unique index one_active_count_per_bin on public.count_sessions(tenant_id,bin_id) where status not in ('closed','cancelled');
-- Expected quantities are in a separate supervisor-only relation. Never return these to counters.
create table public.count_snapshots(session_id uuid not null,tenant_id uuid not null,lot_id uuid not null,expected numeric(18,3) not null,primary key(session_id,lot_id),foreign key(tenant_id,session_id) references public.count_sessions(tenant_id,id),foreign key(tenant_id,lot_id) references public.stock_lots(tenant_id,id));
create table public.count_assignments(session_id uuid not null,tenant_id uuid not null,round integer not null check(round in (1,2)),counter_id uuid not null references auth.users(id),primary key(session_id,round),unique(session_id,counter_id),foreign key(tenant_id,session_id) references public.count_sessions(tenant_id,id),foreign key(tenant_id,counter_id) references public.memberships(tenant_id,user_id));
create table public.count_observations(id uuid primary key default gen_random_uuid(),tenant_id uuid not null,session_id uuid not null,round integer not null,lot_id uuid not null,quantity numeric(18,3) not null check(quantity>=0),counter_id uuid not null default auth.uid(),serials text[] not null default '{}',created_at timestamptz not null default now(),unique(session_id,round,lot_id),foreign key(tenant_id,lot_id) references public.stock_lots(tenant_id,id),foreign key(session_id,round) references public.count_assignments(session_id,round),foreign key(tenant_id,session_id) references public.count_sessions(tenant_id,id));
-- No direct client writes to counts, stock, ledger or handling units in Phase 1.
create function public.post_inventory(p_tenant uuid,p_lot uuid,p_quantity numeric,p_reason text,p_request uuid) returns uuid language plpgsql security definer set search_path='' as $$
declare v_lot public.stock_lots; v_existing public.inventory_ledger; v_id uuid; v_bin uuid;
begin
 if not public.has_role(p_tenant,array['owner','admin','manager']::public.wms_role[]) then raise exception 'Forbidden' using errcode='42501'; end if;
 if p_quantity is null or p_quantity=0 or p_quantity<>round(p_quantity,3) or p_quantity::text in ('NaN','Infinity','-Infinity') or p_request is null or p_reason is null or length(trim(p_reason)) not between 1 and 500 then raise exception 'Invalid posting'; end if;
 -- Serialize duplicate requests and all stock movements/count activation for this bin.
 perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(p_tenant::text||p_request::text,0));
 select * into v_existing from public.inventory_ledger where tenant_id=p_tenant and request_key=p_request;
 if found then
  if v_existing.lot_id<>p_lot or v_existing.quantity<>p_quantity or v_existing.reason<>p_reason then raise exception 'Idempotency conflict'; end if;
  return v_existing.id;
 end if;
 select bin_id into v_bin from public.stock_lots where tenant_id=p_tenant and id=p_lot;
 if not found then raise exception 'Stock lot not found'; end if;
 perform 1 from public.bins where tenant_id=p_tenant and id=v_bin for update;
 select * into v_lot from public.stock_lots where tenant_id=p_tenant and id=p_lot for update;
 if exists(select 1 from public.count_sessions where tenant_id=p_tenant and bin_id=v_bin and status not in ('closed','cancelled')) then raise exception 'Bin locked for cycle count'; end if;
 if exists(select 1 from public.products where id=v_lot.product_id and tenant_id=p_tenant and (tracking in ('serial','batch_serial') or serialization<>'none')) then raise exception 'Serialized inventory requires serial-aware GRN workflow'; end if;
 if exists(select 1 from public.products where id=v_lot.product_id and tenant_id=p_tenant and ((tracking in ('batch','expiry','batch_serial') and length(trim(v_lot.batch))=0) or (tracking='expiry' and v_lot.expires_on is null))) then raise exception 'Required batch or expiry missing'; end if;
 if v_lot.on_hand+p_quantity<v_lot.reserved then raise exception 'Insufficient available inventory'; end if;
 update public.stock_lots set on_hand=on_hand+p_quantity where id=p_lot and tenant_id=p_tenant;
 insert into public.inventory_ledger(tenant_id,lot_id,quantity,reason,request_key,actor) values(p_tenant,p_lot,p_quantity,p_reason,p_request,auth.uid()) returning id into v_id;
 insert into public.audit_events(tenant_id,actor,action,entity_id,details) values(p_tenant,auth.uid(),'inventory.posted',v_id,jsonb_build_object('lot_id',p_lot,'quantity',p_quantity));
 return v_id;
end $$;
revoke all on function public.post_inventory(uuid,uuid,numeric,text,uuid) from public;
grant execute on function public.post_inventory(uuid,uuid,numeric,text,uuid) to authenticated;
create function public.start_blind_count(p_tenant uuid,p_bin uuid,p_counter uuid,p_recounter uuid) returns uuid language plpgsql security definer set search_path='' as $$
declare v_id uuid;
begin
 if not public.has_role(p_tenant,array['owner','admin','manager']::public.wms_role[]) then raise exception 'Forbidden' using errcode='42501'; end if;
 if p_counter=p_recounter or p_counter=auth.uid() or p_recounter=auth.uid() then raise exception 'Independent counters required'; end if;
 if not exists(select 1 from public.memberships where tenant_id=p_tenant and user_id=p_counter and role in ('operator','counter')) or not exists(select 1 from public.memberships where tenant_id=p_tenant and user_id=p_recounter and role in ('operator','counter')) then raise exception 'Invalid counter assignment'; end if;
 perform 1 from public.bins where tenant_id=p_tenant and id=p_bin for update;
 if not found then raise exception 'Bin not found'; end if;
 insert into public.count_sessions(tenant_id,bin_id) values(p_tenant,p_bin) returning id into v_id;
 insert into public.count_snapshots(session_id,tenant_id,lot_id,expected) select v_id,p_tenant,id,on_hand from public.stock_lots where tenant_id=p_tenant and bin_id=p_bin;
 insert into public.count_assignments values(v_id,p_tenant,1,p_counter),(v_id,p_tenant,2,p_recounter);
 insert into public.audit_events(tenant_id,actor,action,entity_id) values(p_tenant,auth.uid(),'count.started',v_id);
 return v_id;
end $$;
revoke all on function public.start_blind_count(uuid,uuid,uuid,uuid) from public;
grant execute on function public.start_blind_count(uuid,uuid,uuid,uuid) to authenticated;
-- Forced isolation and explicit privilege lists, including composite tenant foreign keys.
alter table public.tenants enable row level security;
alter table public.memberships enable row level security;
create policy tenant_read on public.tenants for select to authenticated using(public.has_role(id));
create policy membership_read on public.memberships for select to authenticated using(user_id=auth.uid());
revoke all on public.tenants,public.memberships from anon,authenticated;
grant select on public.tenants,public.memberships to authenticated;
do $$ declare t text; begin
 foreach t in array array['products','warehouses','suppliers','bins','stock_lots','handling_units','inventory_ledger','audit_events','count_sessions','count_snapshots','count_assignments','count_observations'] loop
 execute format('alter table public.%I enable row level security',t);
 execute format('alter table public.%I force row level security',t);
 if t in ('stock_lots','handling_units','inventory_ledger','count_snapshots','audit_events') then
 execute format('create policy read_scope on public.%I for select to authenticated using(public.has_role(tenant_id,array[''owner'',''admin'',''manager'',''viewer'']::public.wms_role[]))',t);
 elsif t='count_observations' then
 execute format('create policy read_scope on public.%I for select to authenticated using(public.has_role(tenant_id,array[''owner'',''admin'',''manager'']::public.wms_role[]) or (counter_id=auth.uid() and public.has_role(tenant_id)))',t);
 elsif t='count_assignments' then
 execute format('create policy read_scope on public.%I for select to authenticated using(public.has_role(tenant_id,array[''owner'',''admin'',''manager'']::public.wms_role[]) or (counter_id=auth.uid() and public.has_role(tenant_id)))',t);
 else
 execute format('create policy read_scope on public.%I for select to authenticated using(public.has_role(tenant_id))',t);
 end if;
 execute format('revoke all on public.%I from anon,authenticated',t);
 execute format('grant select on public.%I to authenticated',t);
 if t in ('products','warehouses','suppliers','bins') then
 execute format('create policy insert_master on public.%I for insert to authenticated with check(public.has_role(tenant_id,array[''owner'',''admin'',''manager'']::public.wms_role[]))',t);
 execute format('grant insert on public.%I to authenticated',t);
 end if;
 execute format('create index on public.%I(tenant_id)',t);
 end loop;
end $$;
commit;
