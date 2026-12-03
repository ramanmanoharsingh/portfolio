-- Serialize administrator role changes to prevent concurrent demotions from removing the final admin.
create or replace function public.set_profile_role(p_user_id uuid, p_role text)
returns void
language plpgsql
security definer
set search_path to ''
as $function$
declare
  current_role text;
  admin_count integer;
begin
  if not private.is_admin() then
    raise exception 'Administrator access required' using errcode = '42501';
  end if;

  if p_role is null or p_role not in ('client','admin') then
    raise exception 'Role must be client or admin' using errcode = '22023';
  end if;

  if p_user_id is null or p_user_id = auth.uid() then
    raise exception 'For safety, you cannot change your own role here' using errcode = '42501';
  end if;

  perform pg_advisory_xact_lock(731904221);

  select role into current_role
    from public.profiles
   where id = p_user_id
   for update;

  if current_role is null then
    raise exception 'Account profile not found' using errcode = 'P0002';
  end if;

  if current_role = 'admin' and p_role = 'client' then
    select count(*) into admin_count
      from public.profiles
     where role = 'admin';
    if admin_count <= 1 then
      raise exception 'At least one administrator must remain' using errcode = '23514';
    end if;
  end if;

  update public.profiles set role = p_role, updated_at = now()
   where id = p_user_id;

  perform private.write_audit('profile_role_changed','profile',p_user_id,
    jsonb_build_object('old_role',current_role,'new_role',p_role));
end;
$function$;

revoke all on function public.set_profile_role(uuid,text) from public, anon;
grant execute on function public.set_profile_role(uuid,text) to authenticated;
