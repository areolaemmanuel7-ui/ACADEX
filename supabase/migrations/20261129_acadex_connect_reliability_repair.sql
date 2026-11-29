-- ACADEX Connect reliability repair: atomic direct chats/community creation + realtime.
create or replace function public.acadex_start_direct_chat(p_other_user_id uuid, p_title text default null)
returns uuid language plpgsql security definer set search_path=public,pg_temp as $$
declare v_me uuid := auth.uid(); v_conversation_id uuid; v_title text;
begin
 if v_me is null then raise exception 'Sign in to start a private conversation'; end if;
 if p_other_user_id is null or p_other_user_id=v_me then raise exception 'Choose another student'; end if;
 if not private.is_acadex_verified_student() then raise exception 'Student verification is required to use ACADEX Connect'; end if;
 if not exists(select 1 from public.profiles p where p.id=p_other_user_id and p.verification_status='verified') then raise exception 'This student is not yet verified or is unavailable'; end if;
 perform pg_advisory_xact_lock(hashtextextended(least(v_me::text,p_other_user_id::text)||':'||greatest(v_me::text,p_other_user_id::text),0));
 select c.id into v_conversation_id from public.connect_conversations c
 join public.connect_conversation_members a on a.conversation_id=c.id and a.user_id=v_me
 join public.connect_conversation_members b on b.conversation_id=c.id and b.user_id=p_other_user_id
 where c.conversation_type='direct' and (select count(*) from public.connect_conversation_members m where m.conversation_id=c.id)=2
 order by c.created_at desc limit 1;
 if v_conversation_id is not null then return v_conversation_id; end if;
 select coalesce(nullif(trim(p_title),''),p.full_name,'ACADEX student') into v_title from public.profiles p where p.id=p_other_user_id;
 insert into public.connect_conversations(conversation_type,title,created_by) values('direct',v_title,v_me) returning id into v_conversation_id;
 insert into public.connect_conversation_members(conversation_id,user_id,member_role) values(v_conversation_id,v_me,'owner'),(v_conversation_id,p_other_user_id,'member');
 return v_conversation_id;
end $$;
revoke all on function public.acadex_start_direct_chat(uuid,text) from public,anon;
grant execute on function public.acadex_start_direct_chat(uuid,text) to authenticated;

create or replace function public.acadex_create_connect_community(p_name text,p_description text default null)
returns uuid language plpgsql security definer set search_path=public,pg_temp as $$
declare v_me uuid:=auth.uid(); v_id uuid; v_name text:=trim(coalesce(p_name,''));
begin
 if v_me is null then raise exception 'Sign in to create a community'; end if;
 if not private.is_acadex_verified_student() then raise exception 'Student verification is required to create a community'; end if;
 if length(v_name) not between 3 and 80 then raise exception 'Community name must contain 3 to 80 characters'; end if;
 insert into public.connect_communities(name,description,created_by,visibility) values(v_name,nullif(trim(coalesce(p_description,'')),''),v_me,'public') returning id into v_id;
 insert into public.connect_community_members(community_id,user_id,member_role) values(v_id,v_me,'owner') on conflict(community_id,user_id) do nothing;
 return v_id;
end $$;
revoke all on function public.acadex_create_connect_community(text,text) from public,anon;
grant execute on function public.acadex_create_connect_community(text,text) to authenticated;

create index if not exists connect_messages_conversation_created_idx on public.connect_messages(conversation_id,created_at);
create index if not exists connect_conversation_members_user_joined_idx on public.connect_conversation_members(user_id,joined_at desc);
create index if not exists connect_community_members_user_idx on public.connect_community_members(user_id,community_id);

create or replace function private.acadex_touch_connect_conversation()
returns trigger language plpgsql security definer set search_path=public,pg_temp as $$
begin update public.connect_conversations set updated_at=now() where id=new.conversation_id; return new; end $$;
drop trigger if exists acadex_touch_connect_conversation on public.connect_messages;
create trigger acadex_touch_connect_conversation after insert on public.connect_messages for each row execute function private.acadex_touch_connect_conversation();

do $$
begin
 if not exists(select 1 from pg_publication_tables where pubname='supabase_realtime' and schemaname='public' and tablename='connect_messages') then
  alter publication supabase_realtime add table public.connect_messages;
 end if;
end $$;
