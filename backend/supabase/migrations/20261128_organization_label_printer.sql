BEGIN;
CREATE TABLE public.organization_label_printers (
  organization_id uuid PRIMARY KEY REFERENCES public.app_organizations ON DELETE CASCADE,
  name text NOT NULL CHECK (length(btrim(name)) BETWEEN 1 AND 120),
  printer_id text CHECK (length(printer_id) BETWEEN 1 AND 1024)
);
ALTER TABLE public.organization_label_printers ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.organization_label_printers FROM PUBLIC, anon, authenticated;
CREATE FUNCTION public.findez_label_printer(p_actor uuid, p_org uuid, p_set boolean, p_name text, p_id text)
RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, public AS $$
DECLARE pref jsonb;
BEGIN
  PERFORM 1 FROM public.app_organization_members WHERE organization_id=p_org AND user_id=p_actor FOR SHARE;
  IF NOT FOUND THEN RAISE EXCEPTION USING ERRCODE='42501', MESSAGE='Organization membership required'; END IF;
  IF p_set THEN
    IF p_name IS NULL THEN
      DELETE FROM public.organization_label_printers WHERE organization_id=p_org;
    ELSE
      INSERT INTO public.organization_label_printers AS previous (organization_id,name,printer_id) VALUES(p_org,btrim(p_name),p_id)
      ON CONFLICT (organization_id) DO UPDATE SET name=excluded.name, printer_id=CASE
        WHEN previous.name=excluded.name THEN coalesce(excluded.printer_id,previous.printer_id) ELSE excluded.printer_id END;
    END IF;
  END IF;
  SELECT jsonb_build_object('name',name,'printer_id',printer_id) INTO pref
    FROM public.organization_label_printers WHERE organization_id=p_org;
  RETURN jsonb_build_object('printer',pref);
END $$;
REVOKE ALL ON FUNCTION public.findez_label_printer(uuid,uuid,boolean,text,text) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.findez_label_printer(uuid,uuid,boolean,text,text) TO service_role;
COMMIT;
