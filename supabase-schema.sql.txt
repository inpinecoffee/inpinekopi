-- INPINE INVENTORY: schema + security for one Owner account
create extension if not exists pgcrypto;

create table if not exists public.items (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  category text not null default 'Lainnya',
  unit text not null,
  warehouse numeric(14,3) not null default 0 check (warehouse >= 0),
  cafe numeric(14,3) not null default 0 check (cafe >= 0),
  minimum numeric(14,3) not null default 0 check (minimum >= 0),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.transactions (
  id uuid primary key default gen_random_uuid(),
  created_at timestamptz not null default now(),
  type text not null check (type in ('Transfer','Barang Masuk','Pemakaian','Waste','Penyesuaian')),
  item_id uuid references public.items(id) on delete set null,
  item_name text not null,
  qty numeric(14,3) not null check (qty > 0),
  unit text not null,
  location text not null,
  note text,
  detail text
);

alter table public.items
add column if not exists updated_at
timestamptz not null default now();

-- Kompatibilitas jika tabel transactions pernah dibuat dari panduan awal
-- yang menggunakan kolom `date`.
alter table public.transactions add column if not exists created_at timestamptz not null default now();

alter table public.items enable row level security;
alter table public.transactions enable row level security;

-- Satu akun Owner: buat user secara manual di Authentication > Users.
-- Tidak ada policy untuk anon, sehingga pengunjung tanpa login tidak bisa membaca/menulis data.
drop policy if exists "owner can manage items" on public.items;
create policy "owner can manage items" on public.items
  for all to authenticated
  using ((auth.jwt() ->> 'email') = 'pinekopi.1993@gmail.com')
  with check ((auth.jwt() ->> 'email') = 'pinekopi.1993@gmail.com');

drop policy if exists "owner can manage transactions" on public.transactions;
create policy "owner can manage transactions" on public.transactions
  for all to authenticated
  using ((auth.jwt() ->> 'email') = 'pinekopi.1993@gmail.com')
  with check ((auth.jwt() ->> 'email') = 'pinekopi.1993@gmail.com');

grant select, insert, update, delete on public.items to authenticated;
grant select, insert, update, delete on public.transactions to authenticated;

-- Transfer stok atomik: kedua saldo dan riwayat tersimpan dalam satu transaksi database.
create or replace function public.transfer_stock(p_item_id uuid, p_qty numeric, p_note text default null)
returns void language plpgsql security invoker set search_path = public as $$
declare r public.items%rowtype;
begin
  if auth.uid() is null then raise exception 'Silakan login terlebih dahulu.'; end if;
  if p_qty is null or p_qty <= 0 then raise exception 'Jumlah transfer harus lebih dari nol.'; end if;
  select * into r from public.items where id = p_item_id for update;
  if not found then raise exception 'Bahan baku tidak ditemukan.'; end if;
  if r.warehouse < p_qty then raise exception 'Stok gudang tidak mencukupi.'; end if;
  update public.items set warehouse = warehouse - p_qty, cafe = cafe + p_qty, updated_at = now() where id = p_item_id;
  insert into public.transactions(type,item_id,item_name,qty,unit,location,note,detail)
  values ('Transfer',r.id,r.name,p_qty,r.unit,'Gudang → Cafe',p_note,'Gudang -' || p_qty || ' / Cafe +' || p_qty);
end; $$;

create or replace function public.receive_stock(p_item_id uuid, p_qty numeric, p_location text, p_note text default null)
returns void language plpgsql security invoker set search_path = public as $$
declare r public.items%rowtype;
begin
  if auth.uid() is null then raise exception 'Silakan login terlebih dahulu.'; end if;
  if p_qty is null or p_qty <= 0 then raise exception 'Jumlah barang masuk harus lebih dari nol.'; end if;
  if p_location not in ('gudang','cafe') then raise exception 'Lokasi tidak valid.'; end if;
  select * into r from public.items where id = p_item_id for update;
  if not found then raise exception 'Bahan baku tidak ditemukan.'; end if;
  if p_location = 'gudang' then update public.items set warehouse=warehouse+p_qty, updated_at=now() where id=p_item_id;
  else update public.items set cafe=cafe+p_qty, updated_at=now() where id=p_item_id; end if;
  insert into public.transactions(type,item_id,item_name,qty,unit,location,note)
  values ('Barang Masuk',r.id,r.name,p_qty,r.unit,case when p_location='gudang' then 'Gudang' else 'Cafe' end,p_note);
end; $$;

create or replace function public.consume_stock(p_item_id uuid, p_qty numeric, p_type text, p_note text default null)
returns void language plpgsql security invoker set search_path = public as $$
declare r public.items%rowtype;
begin
  if auth.uid() is null then raise exception 'Silakan login terlebih dahulu.'; end if;
  if p_qty is null or p_qty <= 0 then raise exception 'Jumlah harus lebih dari nol.'; end if;
  if p_type not in ('Pemakaian','Waste') then raise exception 'Jenis transaksi tidak valid.'; end if;
  select * into r from public.items where id = p_item_id for update;
  if not found then raise exception 'Bahan baku tidak ditemukan.'; end if;
  if r.cafe < p_qty then raise exception 'Stok cafe tidak mencukupi.'; end if;
  update public.items set cafe=cafe-p_qty, updated_at=now() where id=p_item_id;
  insert into public.transactions(type,item_id,item_name,qty,unit,location,note)
  values (p_type,r.id,r.name,p_qty,r.unit,'Cafe',p_note);
end; $$;

grant execute on function public.transfer_stock(uuid,numeric,text) to authenticated;
grant execute on function public.receive_stock(uuid,numeric,text,text) to authenticated;
grant execute on function public.consume_stock(uuid,numeric,text,text) to authenticated;
