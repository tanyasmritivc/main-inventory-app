BEGIN;
CREATE TABLE public.label_templates (
  owner_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  id uuid NOT NULL,
  name text NOT NULL CHECK (length(btrim(name)) BETWEEN 1 AND 80),
  layout jsonb NOT NULL CHECK (jsonb_typeof(layout) = 'object'
    AND layout ?& ARRAY['fields','height'] AND jsonb_typeof(layout->'fields') = 'array'
    AND jsonb_array_length(layout->'fields') BETWEEN 1 AND 32 AND octet_length(layout::text) <= 32768),
  revision integer NOT NULL DEFAULT 1,
  PRIMARY KEY (owner_id,id)
);
CREATE TABLE public.label_template_assignments (
  owner_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  target text NOT NULL CHECK (length(target) <= 200 AND target ~ '^(space|item):.+$'),
  template_id uuid NOT NULL,
  PRIMARY KEY (owner_id,target),
  FOREIGN KEY (owner_id,template_id) REFERENCES public.label_templates(owner_id,id) ON DELETE CASCADE
);
ALTER TABLE public.label_templates ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.label_template_assignments ENABLE ROW LEVEL SECURITY;
CREATE POLICY own_templates ON public.label_templates TO authenticated
  USING (owner_id = (SELECT auth.uid())) WITH CHECK (owner_id = (SELECT auth.uid()));
CREATE POLICY own_assignments ON public.label_template_assignments TO authenticated
  USING (owner_id = (SELECT auth.uid())) WITH CHECK (owner_id = (SELECT auth.uid()));
REVOKE ALL ON public.label_templates, public.label_template_assignments FROM PUBLIC, anon, authenticated;
GRANT SELECT, INSERT, UPDATE ON public.label_templates TO authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.label_template_assignments TO authenticated;

CREATE FUNCTION public.my_label_library() RETURNS jsonb LANGUAGE sql STABLE SECURITY INVOKER SET search_path = '' AS $$
 SELECT jsonb_build_object(
  'templates', coalesce((SELECT jsonb_agg(jsonb_build_object('id',id,'name',name,'layout',layout,'revision',revision) ORDER BY name,id)
    FROM public.label_templates WHERE owner_id=auth.uid()),'[]'::jsonb),
  'assignments', coalesce((SELECT jsonb_object_agg(target,template_id) FROM public.label_template_assignments
    WHERE owner_id=auth.uid()),'{}'::jsonb))
$$;
CREATE FUNCTION public.save_label_template(p_id uuid,p_name text,p_layout jsonb,p_revision integer) RETURNS integer
LANGUAGE plpgsql SECURITY INVOKER SET search_path = '' AS $$
DECLARE next_revision integer;
BEGIN
 IF p_revision = 0 THEN
  INSERT INTO public.label_templates(owner_id,id,name,layout) VALUES(auth.uid(),p_id,btrim(p_name),p_layout) RETURNING revision INTO next_revision;
 ELSE
  UPDATE public.label_templates SET name=btrim(p_name), layout=p_layout, revision=revision+1
    WHERE owner_id=auth.uid() AND id=p_id AND revision=p_revision RETURNING revision INTO next_revision;
  IF NOT FOUND THEN RAISE EXCEPTION 'This template changed. Reopen it before saving.'; END IF;
 END IF;
 RETURN next_revision;
END $$;
CREATE FUNCTION public.apply_label_template(p_id uuid,p_targets text[]) RETURNS void
LANGUAGE plpgsql SECURITY INVOKER SET search_path = '' AS $$
BEGIN
 IF p_id IS NULL THEN
   DELETE FROM public.label_template_assignments WHERE owner_id=auth.uid() AND target=ANY(p_targets);
 ELSE
   INSERT INTO public.label_template_assignments(owner_id,target,template_id)
     SELECT DISTINCT auth.uid(),t,p_id FROM unnest(p_targets) AS t ORDER BY t
     ON CONFLICT(owner_id,target) DO UPDATE SET template_id=excluded.template_id;
 END IF;
END $$;
REVOKE ALL ON FUNCTION public.my_label_library(), public.save_label_template(uuid,text,jsonb,integer), public.apply_label_template(uuid,text[]) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.my_label_library(), public.save_label_template(uuid,text,jsonb,integer), public.apply_label_template(uuid,text[]) TO authenticated;
NOTIFY pgrst, 'reload schema';
COMMIT;
