-- Fix pending-submission admin notifications.
-- The prior trigger attempted text concatenation with the numeric + operator,
-- causing inserts into acadex_admin_notifications to fail for pending requests.
CREATE OR REPLACE FUNCTION public.acadex_notify_admins_on_pending()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
  v_module text := TG_ARGV[0];
  v_status text := coalesce(to_jsonb(NEW)->>'status', '');
  v_title text := coalesce(
    to_jsonb(NEW)->>'title',
    to_jsonb(NEW)->>'full_name',
    to_jsonb(NEW)->>'position',
    to_jsonb(NEW)->>'body',
    'New request'
  );
  v_id uuid := (to_jsonb(NEW)->>'id')::uuid;
  v_user uuid;
BEGIN
  IF v_status NOT IN ('pending', 'open') THEN
    RETURN NEW;
  END IF;

  FOR v_user IN
    SELECT au.user_id
    FROM public.admin_users au
    WHERE au.role IN ('super_admin', 'admin')
    UNION
    SELECT ma.user_id
    FROM public.acadex_module_admins ma
    WHERE ma.module_key = v_module
  LOOP
    INSERT INTO public.acadex_admin_notifications
      (user_id, module_key, request_id, title, body)
    VALUES (
      v_user,
      v_module,
      v_id,
      format('New pending %s request', replace(v_module, '_', ' ')),
      left(v_title, 240)
    )
    ON CONFLICT (user_id, module_key, request_id) DO NOTHING;
  END LOOP;

  RETURN NEW;
END;
$function$;
