-- Connect moderation and private-media read policy.
drop policy if exists "Connect admins read reports" on public.connect_reports;
create policy "Connect admins read reports" on public.connect_reports for select to authenticated using(private.can_manage_acadex_module('connect'));
create or replace function private.acadex_review_report(p_report_id uuid,p_status text)
returns void language plpgsql security definer set search_path=public,private,pg_temp as $$
begin
 if auth.uid() is null or not private.can_manage_acadex_module('connect') then raise exception 'Connect administrator access required'; end if;
 if p_status not in ('reviewing','resolved','dismissed') then raise exception 'Unsupported report status'; end if;
 update public.connect_reports set status=p_status where id=p_report_id;
 if not found then raise exception 'Report not found'; end if;
 insert into public.acadex_admin_audit(actor_id,module_key,action,target_table,target_id,details)
 values(auth.uid(),'connect','report_status_changed','connect_reports',p_report_id,jsonb_build_object('status',p_status));
end $$;
revoke all on function private.acadex_review_report(uuid,text) from public,anon;
grant execute on function private.acadex_review_report(uuid,text) to authenticated;
create or replace function public.acadex_review_report(p_report_id uuid,p_status text)
returns void language sql security invoker set search_path=public,private,pg_temp as $$ select private.acadex_review_report(p_report_id,p_status) $$;
revoke all on function public.acadex_review_report(uuid,text) from public,anon;
grant execute on function public.acadex_review_report(uuid,text) to authenticated;

drop policy if exists "Connect published post media read" on storage.objects;
create policy "Connect published post media read" on storage.objects for select to authenticated
using(bucket_id='acadex-connect-media' and exists(select 1 from public.connect_posts p where p.media_path=objects.name and p.status='published'));
