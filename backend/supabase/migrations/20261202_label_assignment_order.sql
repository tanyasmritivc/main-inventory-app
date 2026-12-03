BEGIN;
SET LOCAL lock_timeout = '5s';

-- Existing rows have no recorded chronology. Preserve them until the next explicit apply.
ALTER TABLE public.label_template_assignments ADD COLUMN assignment_order bigint NOT NULL DEFAULT 0;

CREATE OR REPLACE FUNCTION public.my_label_library() RETURNS jsonb LANGUAGE sql STABLE SECURITY INVOKER SET search_path = '' AS $$
 SELECT jsonb_build_object(
  'templates', coalesce((SELECT jsonb_agg(jsonb_build_object('id',id,'name',name,'layout',layout,'revision',revision) ORDER BY name,id)
    FROM public.label_templates WHERE owner_id=auth.uid()),'[]'::jsonb),
  'assignmentOrder', coalesce((SELECT jsonb_object_agg(target,assignment_order)
    FROM public.label_template_assignments WHERE owner_id=auth.uid() AND assignment_order > 0),'{}'::jsonb),
  'assignments', coalesce((SELECT jsonb_object_agg(target,template_id) FROM public.label_template_assignments
    WHERE owner_id=auth.uid()),'{}'::jsonb))
$$;

CREATE OR REPLACE FUNCTION public.apply_label_template(p_id uuid,p_targets text[]) RETURNS void
LANGUAGE plpgsql SECURITY INVOKER SET search_path = '' AS $$
DECLARE
 next_order bigint;
BEGIN
 -- Serialize assignment actions for this account, including a clear racing a save.
 PERFORM pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(auth.uid()::text, 4246));
 IF p_id IS NULL THEN
   DELETE FROM public.label_template_assignments WHERE owner_id=auth.uid() AND target=ANY(p_targets);
 ELSE
   SELECT coalesce(max(assignment_order),0)+1 INTO next_order
     FROM public.label_template_assignments WHERE owner_id=auth.uid();
   INSERT INTO public.label_template_assignments(owner_id,target,template_id,assignment_order)
     SELECT DISTINCT auth.uid(),t,p_id,next_order FROM unnest(p_targets) AS t ORDER BY t
     ON CONFLICT(owner_id,target) DO UPDATE SET template_id=excluded.template_id, assignment_order=excluded.assignment_order;
 END IF;
END $$;

NOTIFY pgrst, 'reload schema';
COMMIT;
