-- RANDOM POWER BATTLE: initial Supabase schema
-- Run this entire file in Supabase SQL Editor. Uses anonymous Supabase Auth.
create extension if not exists pgcrypto;
create table if not exists public.battle_rooms (
 id uuid primary key default gen_random_uuid(),
 room_code text not null unique,
 host_id uuid not null,
 status text not null default 'lobby' check(status in ('lobby','battle','finished')),
 players jsonb not null default '[]'::jsonb,
 game_state jsonb,
 created_at timestamptz not null default now()
);
alter table public.battle_rooms enable row level security;
drop policy if exists "room participants can read" on public.battle_rooms;
create policy "room participants can read" on public.battle_rooms for select to authenticated
 using (exists(select 1 from jsonb_array_elements(players) p where p->>'id'=auth.uid()::text));
-- Mutations are performed only through the security-definer RPC functions below.
revoke insert,update,delete on public.battle_rooms from anon, authenticated;
grant select on public.battle_rooms to authenticated;
grant usage on schema public to anon,authenticated;

create or replace function public.create_battle_room(p_name text)
returns public.battle_rooms language plpgsql security definer set search_path=public as $$
declare r public.battle_rooms; c text; n text;
begin
 if auth.uid() is null then raise exception 'กรุณาเข้าสู่ระบบก่อน'; end if;
 n:=left(coalesce(nullif(trim(p_name),''),'ผู้เล่น'),16);
 loop c:=upper(substr(encode(gen_random_bytes(5),'hex'),1,6)); exit when not exists(select 1 from battle_rooms where room_code=c); end loop;
 insert into battle_rooms(room_code,host_id,players) values(c,auth.uid(),jsonb_build_array(jsonb_build_object('id',auth.uid()::text,'name',n,'ready',false))) returning * into r;
 return r;
end $$;

create or replace function public.join_battle_room(p_code text,p_name text)
returns public.battle_rooms language plpgsql security definer set search_path=public as $$
declare r public.battle_rooms; n text;
begin
 if auth.uid() is null then raise exception 'กรุณาเข้าสู่ระบบก่อน'; end if;
 select * into r from battle_rooms where room_code=upper(trim(p_code)) for update;
 if not found then raise exception 'ไม่พบห้องนี้'; end if;
 if r.status<>'lobby' then raise exception 'ห้องเริ่มการแข่งขันแล้ว'; end if;
 if exists(select 1 from jsonb_array_elements(r.players) p where p->>'id'=auth.uid()::text) then return r; end if;
 if jsonb_array_length(r.players)>=6 then raise exception 'ห้องเต็มแล้ว'; end if;
 n:=left(coalesce(nullif(trim(p_name),''),'ผู้เล่น'),16);
 update battle_rooms set players=players||jsonb_build_array(jsonb_build_object('id',auth.uid()::text,'name',n,'ready',false)) where id=r.id returning * into r;
 return r;
end $$;

create or replace function public.set_battle_ready(p_room_id uuid)
returns public.battle_rooms language plpgsql security definer set search_path=public as $$
declare r public.battle_rooms;
begin
 select * into r from battle_rooms where id=p_room_id for update;
 if not found then raise exception 'ไม่พบห้อง'; end if;
 if r.status<>'lobby' then raise exception 'ห้องเริ่มแล้ว'; end if;
 if not exists(select 1 from jsonb_array_elements(r.players) p where p->>'id'=auth.uid()::text) then raise exception 'คุณไม่ได้อยู่ในห้องนี้'; end if;
 update battle_rooms set players=(select jsonb_agg(case when p->>'id'=auth.uid()::text then jsonb_set(p,'{ready}',to_jsonb(not coalesce((p->>'ready')::boolean,false))) else p end) from jsonb_array_elements(players) p) where id=p_room_id returning * into r;
 return r;
end $$;

create or replace function public.start_battle(p_room_id uuid,p_game_state jsonb)
returns public.battle_rooms language plpgsql security definer set search_path=public as $$
declare r public.battle_rooms;
begin
 select * into r from battle_rooms where id=p_room_id for update;
 if not found or r.host_id<>auth.uid() then raise exception 'เฉพาะหัวหน้าห้องเท่านั้นที่เริ่มได้'; end if;
 if r.status<>'lobby' then raise exception 'การแข่งขันเริ่มแล้ว'; end if;
 if jsonb_array_length(r.players)<2 then raise exception 'ต้องมีผู้เล่นอย่างน้อย 2 คน'; end if;
 if exists(select 1 from jsonb_array_elements(r.players) p where coalesce((p->>'ready')::boolean,false)=false) then raise exception 'ผู้เล่นทุกคนต้องกดพร้อมก่อน'; end if;
 if jsonb_array_length(p_game_state->'fighters')<>jsonb_array_length(r.players) then raise exception 'ข้อมูลผู้เล่นไม่ตรงกับห้อง'; end if;
 update battle_rooms set status='battle',game_state=p_game_state where id=p_room_id returning * into r;
 return r;
end $$;

create or replace function public.submit_battle_state(p_room_id uuid,p_game_state jsonb)
returns public.battle_rooms language plpgsql security definer set search_path=public as $$
declare r public.battle_rooms;
begin
 select * into r from battle_rooms where id=p_room_id for update;
 if not found or r.status<>'battle' then raise exception 'ไม่พบการแข่งขันที่กำลังเล่น'; end if;
 if not exists(select 1 from jsonb_array_elements(r.players) p where p->>'id'=auth.uid()::text) then raise exception 'คุณไม่ได้อยู่ในห้องนี้'; end if;
 -- Prototype sync endpoint: only room members can publish the next state.
 update battle_rooms set game_state=p_game_state,status=case when p_game_state->>'winner' is not null then 'finished' else 'battle' end where id=p_room_id returning * into r;
 return r;
end $$;

-- Grant function execution only after all RPC functions have been created.
grant execute on function public.create_battle_room(text) to authenticated;
grant execute on function public.join_battle_room(text,text) to authenticated;
grant execute on function public.set_battle_ready(uuid) to authenticated;
grant execute on function public.start_battle(uuid,jsonb) to authenticated;
grant execute on function public.submit_battle_state(uuid,jsonb) to authenticated;

-- Realtime: enable battle_rooms in Supabase Dashboard > Database > Publications > supabase_realtime.
