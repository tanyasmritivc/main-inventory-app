-- Space-scoped Find it. Existing organization rounds and score history remain valid.
BEGIN;
SET LOCAL lock_timeout='10s';
CREATE OR REPLACE FUNCTION public.findez_world_daily(p_actor uuid,p_scope uuid) RETURNS jsonb
LANGUAGE plpgsql SECURITY DEFINER SET search_path=public AS $$
DECLARE today date:=(now() AT TIME ZONE 'UTC')::date; targets uuid[]; is_space boolean;
BEGIN
 SELECT EXISTS(SELECT 1 FROM public.spaces WHERE id=p_scope) INTO is_space;
 IF NOT public.findez_actor_active(p_actor) THEN RAISE insufficient_privilege; END IF;
 IF is_space THEN
  IF public.findez_world_space_role(p_actor,p_scope) IS NULL THEN RAISE insufficient_privilege; END IF;
 ELSIF p_scope<>p_actor AND NOT EXISTS(SELECT 1 FROM public.app_organization_members WHERE organization_id=p_scope AND user_id=p_actor) THEN
  RAISE insufficient_privilege;
 END IF;
 PERFORM pg_advisory_xact_lock(hashtextextended('world:daily:'||p_scope::text||today::text,0));
 SELECT c.targets INTO targets FROM public.world_daily_challenges c WHERE scope_id=p_scope AND day=today;
 IF NOT FOUND THEN
  IF is_space THEN
   -- Match the bounded World projection, then select five stable targets.
   SELECT array_agg(item_id) INTO targets FROM (
    SELECT it.item_id FROM (
     SELECT i.item_id,i.name,i.location FROM public.items i JOIN public.spaces s ON s.id=i.space_id AND s.inventory_id=i.inventory_id
     WHERE s.id=p_scope ORDER BY i.item_id LIMIT 400
    ) it WHERE nullif(btrim(it.name),'') IS NOT NULL
    ORDER BY md5(p_scope::text||today::text||it.item_id::text),it.item_id LIMIT 5
   ) choice;
  ELSE
  SELECT array_agg(item_id) INTO targets FROM (
   SELECT it.item_id FROM public.items it JOIN public.app_inventories inv USING(inventory_id)
   WHERE it.space_id IS NOT NULL AND nullif(btrim(it.name),'') IS NOT NULL AND nullif(btrim(it.location),'') IS NOT NULL
    AND (inv.organization_id=p_scope OR p_scope=p_actor AND inv.owner_user_id=p_actor AND inv.organization_id IS NULL)
   ORDER BY md5(p_scope::text||today::text||it.item_id::text),it.item_id LIMIT 5
  ) choice;
  END IF;
  targets:=coalesce(targets,'{}');
  INSERT INTO public.world_daily_challenges VALUES(p_scope,today,targets);
 END IF;
 -- A target moved/deleted since creation makes this round unavailable. Never
 -- reroll a scored round or accept a target from another Space.
 IF is_space AND EXISTS(SELECT 1 FROM unnest(targets) target WHERE NOT EXISTS(
  SELECT 1 FROM public.items i JOIN public.spaces s ON s.id=i.space_id AND s.inventory_id=i.inventory_id
  WHERE i.item_id=target AND s.id=p_scope)) THEN targets:='{}'; END IF;
 RETURN jsonb_build_object('scope_id',p_scope,'day',today,'targets',targets,
  'score',(SELECT seconds FROM public.world_daily_scores WHERE scope_id=p_scope AND user_id=p_actor AND day=today));
END $$;

COMMIT;
