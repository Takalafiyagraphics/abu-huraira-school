-- Require active employment as well as an active staff profile.
-- This preserves the existing assignment model and existing RLS policies.

CREATE OR REPLACE FUNCTION public.is_active_staff()
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
    SELECT EXISTS (
        SELECT 1
        FROM public.profiles p
        JOIN public.staff s ON s.profile_id = p.id
        WHERE p.id = (SELECT auth.uid())
          AND p.role = 'staff'
          AND p.status = 'active'
          AND s.status = 'active'
    );
$function$;

CREATE OR REPLACE FUNCTION public.teacher_has_assignment(
    p_class_id uuid,
    p_subject_id uuid
)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
    SELECT EXISTS (
        SELECT 1
        FROM public.staff s
        JOIN public.profiles p ON p.id = s.profile_id
        JOIN public.teacher_assignments ta ON ta.staff_id = s.id
        WHERE s.profile_id = (SELECT auth.uid())
          AND p.role = 'staff'
          AND p.status = 'active'
          AND s.status = 'active'
          AND ta.class_id = p_class_id
          AND ta.subject_id = p_subject_id
    );
$function$;

CREATE OR REPLACE FUNCTION public.teacher_can_access_class(p_class_id uuid)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
    SELECT EXISTS (
        SELECT 1
        FROM public.staff s
        JOIN public.profiles p ON p.id = s.profile_id
        JOIN public.teacher_assignments ta ON ta.staff_id = s.id
        WHERE s.profile_id = (SELECT auth.uid())
          AND p.role = 'staff'
          AND p.status = 'active'
          AND s.status = 'active'
          AND ta.class_id = p_class_id
    );
$function$;

CREATE OR REPLACE FUNCTION public.teacher_can_access_subject(p_subject_id uuid)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
    SELECT EXISTS (
        SELECT 1
        FROM public.staff s
        JOIN public.profiles p ON p.id = s.profile_id
        JOIN public.teacher_assignments ta ON ta.staff_id = s.id
        WHERE s.profile_id = (SELECT auth.uid())
          AND p.role = 'staff'
          AND p.status = 'active'
          AND s.status = 'active'
          AND ta.subject_id = p_subject_id
    );
$function$;
