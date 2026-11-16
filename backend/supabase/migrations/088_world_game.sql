-- World is a projection of inventory. Existing IDs, locations and memberships stay intact.
BEGIN;
SET LOCAL lock_timeout = '10s';
CREATE TABLE public.world_layouts (
 space_id uuid PRIMARY KEY REFERENCES public.spaces(id) ON DELETE CASCADE,
 layout jsonb NOT NULL DEFAULT '{"v":2,"floor":0,"pieces":[],"places":{}}',
 revision bigint NOT NULL DEFAULT 1,
 updated_by uuid REFERENCES auth.users(id) ON DELETE SET NULL,
 updated_at timestamptz NOT NULL DEFAULT now(),
 CHECK(octet_length(layout::text)<200000)
);
CREATE TABLE public.world_storage_areas (
 id uuid PRIMARY KEY, space_id uuid NOT NULL REFERENCES public.spaces(id) ON DELETE CASCADE,
 name text NOT NULL CHECK(length(btrim(name)) BETWEEN 1 AND 100),
 kind text NOT NULL CHECK(kind IN ('shelf','drawer','cabinet','container','other')),
 parent_id uuid REFERENCES public.world_storage_areas(id),
 updated_by uuid REFERENCES auth.users(id) ON DELETE SET NULL,
 updated_at timestamptz NOT NULL DEFAULT now()
);
CREATE TABLE public.world_item_places (
 item_id uuid PRIMARY KEY REFERENCES public.items(item_id) ON DELETE CASCADE,
 space_id uuid NOT NULL REFERENCES public.spaces(id) ON DELETE CASCADE,
 area_id uuid REFERENCES public.world_storage_areas(id) ON DELETE SET NULL,
 updated_by uuid REFERENCES auth.users(id) ON DELETE SET NULL,
 updated_at timestamptz NOT NULL DEFAULT now()
);
CREATE TABLE public.world_seasons (
 id text PRIMARY KEY, name text NOT NULL, starts_at timestamptz NOT NULL,
 ends_at timestamptz NOT NULL CHECK(ends_at>starts_at)
);
-- Annual game season boundary; future kickoff dates can be configured without schema changes.
INSERT INTO public.world_seasons VALUES
 ('ftc-2026-2027','FTC 2026-2027','2026-09-12 16:00:00+00','2027-09-01 00:00:00+00');
CREATE TABLE public.world_progress (
 user_id uuid PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
 lifetime_xp bigint NOT NULL DEFAULT 0 CHECK(lifetime_xp>=0),
 best_level int NOT NULL DEFAULT 1 CHECK(best_level BETWEEN 1 AND 10),
 streak int NOT NULL DEFAULT 0, last_xp_day date, tour_done bool NOT NULL DEFAULT false,
 updated_at timestamptz NOT NULL DEFAULT now()
);
CREATE TABLE public.world_season_xp (
 user_id uuid REFERENCES auth.users(id) ON DELETE CASCADE,
 season_id text REFERENCES public.world_seasons(id), xp bigint NOT NULL DEFAULT 0 CHECK(xp>=0),
 PRIMARY KEY(user_id,season_id)
);
CREATE TABLE public.world_xp_events (
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(), user_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
 season_id text NOT NULL REFERENCES public.world_seasons(id), kind text NOT NULL,
 ref text NOT NULL CHECK(length(ref) BETWEEN 1 AND 200), xp int NOT NULL CHECK(xp>=0),
 day date NOT NULL DEFAULT (now() AT TIME ZONE 'UTC')::date, created_at timestamptz NOT NULL DEFAULT now(),
 UNIQUE(user_id,kind,ref)
);
CREATE INDEX world_xp_daily ON public.world_xp_events(user_id,day,kind);
CREATE TABLE public.world_quest_progress (
 user_id uuid REFERENCES auth.users(id) ON DELETE CASCADE, season_id text REFERENCES public.world_seasons(id),
 quest_id text, progress int NOT NULL DEFAULT 0 CHECK(progress>=0), claimed_at timestamptz,
 PRIMARY KEY(user_id,season_id,quest_id)
);
CREATE TABLE public.world_shares (
 id uuid PRIMARY KEY, space_id uuid NOT NULL REFERENCES public.spaces(id) ON DELETE CASCADE,
 token text NOT NULL UNIQUE CHECK(length(token)>=22), created_by uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
 created_at timestamptz NOT NULL DEFAULT now(), revoked_at timestamptz,
 show_counts bool NOT NULL DEFAULT false, show_locations bool NOT NULL DEFAULT false, show_photos bool NOT NULL DEFAULT false
);
CREATE TABLE public.world_daily_scores (
 scope_id uuid NOT NULL, user_id uuid REFERENCES auth.users(id) ON DELETE CASCADE,
 day date NOT NULL, seconds numeric NOT NULL CHECK(seconds BETWEEN 2 AND 3600),
 updated_at timestamptz NOT NULL DEFAULT now(), PRIMARY KEY(scope_id,user_id,day)
);
CREATE TABLE public.world_daily_challenges (
 scope_id uuid NOT NULL, day date NOT NULL, targets uuid[] NOT NULL,
 PRIMARY KEY(scope_id,day)
);

CREATE FUNCTION public.findez_world_space_role(p_actor uuid,p_space uuid) RETURNS text
LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path=public AS $$
DECLARE s public.spaces; inv public.app_inventories; r text;
BEGIN
 IF NOT public.findez_actor_active(p_actor) THEN RETURN NULL; END IF;
 SELECT * INTO s FROM public.spaces WHERE id=p_space;
 IF NOT FOUND THEN RETURN NULL; END IF;
 r:=public.findez_inventory_role(s.inventory_id,p_actor);
 IF r IS NOT NULL THEN RETURN r; END IF;
 SELECT * INTO inv FROM public.app_inventories WHERE inventory_id=s.inventory_id;
 -- Preserve the existing personal Shared Space boundary, never widen it to the organization.
 IF inv.team_id IS NOT NULL OR inv.access_mode NOT IN ('legacy','workspace')
 OR EXISTS(SELECT 1 FROM public.app_inventory_members WHERE inventory_id=s.inventory_id)
 OR (inv.organization_id IS NOT NULL AND NOT EXISTS(SELECT 1 FROM public.app_personal_organizations WHERE organization_id=inv.organization_id))
 THEN RETURN NULL; END IF;
 SELECT CASE WHEN bool_or(sh.permission='edit') THEN 'editor' ELSE 'viewer' END INTO r
 FROM public.team_shares sh JOIN public.team_members m USING(share_id)
 WHERE m.member_user_id=p_actor AND sh.owner_user_id=s.user_id AND sh.inventory_id=s.inventory_id
 AND sh.is_active AND (sh.expires_at IS NULL OR sh.expires_at>now())
 AND (sh.space_id=s.id OR sh.space_id IS NULL AND sh.share_name=s.name)
 HAVING count(*)>0;
 RETURN r;
END $$;
CREATE FUNCTION public.findez_world_readable(p_space uuid) RETURNS boolean
LANGUAGE sql STABLE SECURITY DEFINER SET search_path=public AS $$
 SELECT auth.uid() IS NOT NULL AND public.findez_world_space_role(auth.uid(),p_space) IS NOT NULL
$$;
REVOKE ALL ON FUNCTION public.findez_world_space_role(uuid,uuid),public.findez_world_readable(uuid) FROM PUBLIC,anon,authenticated;
GRANT EXECUTE ON FUNCTION public.findez_world_space_role(uuid,uuid) TO service_role;
GRANT EXECUTE ON FUNCTION public.findez_world_readable(uuid) TO authenticated,service_role;

-- Match the existing parent-first order so permission changes cannot race a write.
CREATE FUNCTION public.findez_world_lock_space(p_actor uuid,p_space uuid) RETURNS void
LANGUAGE plpgsql SECURITY DEFINER SET search_path=public AS $$
DECLARE inv uuid; checked uuid; role text;
BEGIN
 SELECT inventory_id INTO inv FROM public.spaces WHERE id=p_space;
 IF inv IS NULL THEN RAISE insufficient_privilege; END IF;
 PERFORM public.findez_lock_inventory_authority(inv,p_actor);
 SELECT inventory_id INTO checked FROM public.spaces WHERE id=p_space FOR UPDATE;
 IF checked IS DISTINCT FROM inv THEN RAISE serialization_failure; END IF;
 role:=public.findez_world_space_role(p_actor,p_space);
 IF role IS NULL OR role NOT IN ('owner','admin','editor') THEN RAISE insufficient_privilege; END IF;
END $$;

DO $$ DECLARE t text; BEGIN
 FOREACH t IN ARRAY ARRAY['world_layouts','world_storage_areas','world_item_places','world_seasons','world_progress','world_season_xp','world_xp_events','world_quest_progress','world_shares','world_daily_scores','world_daily_challenges'] LOOP
  EXECUTE format('ALTER TABLE public.%I ENABLE ROW LEVEL SECURITY',t);
  EXECUTE format('REVOKE ALL ON public.%I FROM PUBLIC,anon,authenticated',t);
  EXECUTE format('GRANT SELECT,INSERT,UPDATE,DELETE ON public.%I TO service_role',t);
 END LOOP;
 FOREACH t IN ARRAY ARRAY['world_layouts','world_storage_areas','world_item_places'] LOOP
  EXECUTE format('GRANT SELECT ON public.%I TO authenticated',t);
  EXECUTE format('CREATE POLICY world_space_read ON public.%I FOR SELECT TO authenticated USING(public.findez_world_readable(space_id))',t);
 END LOOP;
END $$;
GRANT SELECT ON public.world_xp_events TO authenticated;
CREATE POLICY world_own_ledger ON public.world_xp_events FOR SELECT TO authenticated USING(user_id=auth.uid());

-- Service-only transaction. Rules arrive exclusively from the backend constants module.
CREATE FUNCTION public.findez_world_award(p_actor uuid,p_kind text,p_ref text,p_value jsonb,p_rules jsonb)
RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path=public AS $$
DECLARE season text; today date:=(now() AT TIME ZONE 'UTC')::date;
 progress public.world_progress; total bigint; before_level int; after_level int;
 intended int; gained int; used int; cap int; q jsonb; event_name text;
 item public.items; extra jsonb; award_ref text:=p_ref; completed jsonb:='[]'; q_row public.world_quest_progress;
BEGIN
 IF NOT public.findez_actor_active(p_actor) OR p_kind NOT IN ('scan','add','spot','game','build','tour','quest') THEN RAISE insufficient_privilege; END IF;
 SELECT id INTO season FROM public.world_seasons WHERE starts_at<=now() AND ends_at>now() ORDER BY starts_at DESC LIMIT 1;
 IF season IS NULL THEN RAISE check_violation USING message='No World season is configured.'; END IF;
 PERFORM pg_advisory_xact_lock(hashtextextended('world:xp:'||p_actor::text,0));
 INSERT INTO public.world_progress(user_id) VALUES(p_actor) ON CONFLICT DO NOTHING;
 SELECT * INTO progress FROM public.world_progress WHERE user_id=p_actor FOR UPDATE;
 INSERT INTO public.world_season_xp(user_id,season_id) VALUES(p_actor,season) ON CONFLICT DO NOTHING;
 SELECT xp INTO total FROM public.world_season_xp WHERE user_id=p_actor AND season_id=season;
 SELECT count(*) INTO before_level FROM jsonb_array_elements_text(p_rules->'levels') l WHERE l::bigint<=total;
 IF p_kind='tour' THEN award_ref:='tour'; END IF;
 IF p_kind='quest' THEN award_ref:=season||':'||p_ref; END IF;
 IF EXISTS(SELECT 1 FROM public.world_xp_events WHERE user_id=p_actor AND kind=p_kind AND ref=award_ref) THEN
  RETURN jsonb_build_object('gained',0,'xp',total,'level',before_level,'leveled_up',false,
   'previous_best_level',progress.best_level,'best_level',progress.best_level,'quests_completed','[]'::jsonb);
 END IF;
 intended:=coalesce((p_rules->'xp'->>p_kind)::int,0); event_name:=p_kind;
 IF p_kind IN ('scan','add','spot') THEN
  SELECT * INTO item FROM public.items WHERE item_id=p_ref::uuid;
  IF NOT FOUND OR public.findez_world_space_role(p_actor,item.space_id) IS NULL THEN RAISE insufficient_privilege; END IF;
  IF p_kind='add' AND (item.created_at AT TIME ZONE 'UTC'<now()-interval '10 minutes'
    OR NOT EXISTS(SELECT 1 FROM public.app_access_audit WHERE actor_id=p_actor AND target_id=item.item_id AND action='item_insert' AND created_at>now()-interval '10 minutes')) THEN
   RAISE check_violation USING message='This item is not a recent creation by this person.';
  END IF;
  IF p_kind='spot' AND (public.findez_world_space_role(p_actor,item.space_id) NOT IN ('owner','admin','editor')
    OR NOT EXISTS(SELECT 1 FROM public.world_item_places WHERE item_id=item.item_id AND space_id=item.space_id AND updated_by=p_actor AND area_id IS NOT NULL)
       AND NOT (item.bin_id IS NOT NULL AND EXISTS(SELECT 1 FROM public.app_access_audit WHERE target_id=item.item_id AND actor_id=p_actor AND action IN ('item_insert','item_update') AND created_at>now()-interval '10 minutes' AND changes->'after'->>'bin_id'=item.bin_id::text))) THEN
   RAISE check_violation USING message='Give this item a storage area first.';
  END IF;
 ELSIF p_kind='game' THEN
  IF p_value->>'game' NOT IN ('find','count','where') OR coalesce((p_value->>'right')::int,0) NOT BETWEEN 0 AND 5 THEN RAISE check_violation; END IF;
  IF p_value->>'game' IN ('count','where') THEN intended:=intended+10*coalesce((p_value->>'right')::int,0); END IF;
  event_name:='play';
 ELSIF p_kind='build' THEN
  IF NOT EXISTS(SELECT 1 FROM public.world_layouts l WHERE l.updated_by=p_actor
   AND public.findez_world_space_role(p_actor,l.space_id) IN ('owner','admin','editor')
   AND l.layout->'pieces' @> jsonb_build_array(jsonb_build_object('id',p_ref))) THEN RAISE insufficient_privilege; END IF;
 ELSIF p_kind='quest' THEN
  SELECT value INTO q FROM jsonb_array_elements(p_rules->'quests') WHERE value->>'id'=p_ref;
  SELECT * INTO q_row FROM public.world_quest_progress WHERE user_id=p_actor AND season_id=season AND quest_id=p_ref FOR UPDATE;
  IF q IS NULL OR q_row.progress IS NULL OR q_row.progress<(q->>'goal')::int OR q_row.claimed_at IS NOT NULL THEN
   RAISE check_violation USING message='Finish this quest before collecting it.';
  END IF;
  intended:=(q->>'xp')::int;
  UPDATE public.world_quest_progress SET claimed_at=now() WHERE user_id=p_actor AND season_id=season AND quest_id=p_ref;
 END IF;
 cap:=(p_rules->'caps'->>p_kind)::int;
 -- Item additions and placements share one 600 XP budget.
 SELECT coalesce(sum(xp),0) INTO used FROM public.world_xp_events WHERE user_id=p_actor AND day=today
 AND (kind=p_kind OR p_kind IN ('add','spot') AND kind IN ('add','spot'));
 gained:=CASE WHEN cap IS NULL THEN intended ELSE greatest(0,least(intended,cap-used)) END;
 INSERT INTO public.world_xp_events(user_id,season_id,kind,ref,xp,day) VALUES(p_actor,season,p_kind,award_ref,gained,today);
 FOR q IN SELECT value FROM jsonb_array_elements(p_rules->'quests') LOOP
  IF q->>'event'=event_name OR p_kind='game' AND (
   q->>'event'='fast' AND p_value->>'game'='find' AND (p_value->>'seconds')::numeric<20
   OR q->>'event'='count4' AND p_value->>'game'='count' AND (p_value->>'right')::int>=4
   OR q->>'event'='where4' AND p_value->>'game'='where' AND (p_value->>'right')::int>=4) THEN
   INSERT INTO public.world_quest_progress(user_id,season_id,quest_id,progress) VALUES(p_actor,season,q->>'id',1)
   ON CONFLICT(user_id,season_id,quest_id) DO UPDATE SET progress=least(world_quest_progress.progress+1,(q->>'goal')::int)
   WHERE world_quest_progress.progress<(q->>'goal')::int
   RETURNING * INTO q_row;
   IF q_row.progress=(q->>'goal')::int AND q_row.claimed_at IS NULL THEN completed:=completed||jsonb_build_array(q->>'id'); END IF;
  END IF;
 END LOOP;
 total:=total+gained;
 SELECT count(*) INTO after_level FROM jsonb_array_elements_text(p_rules->'levels') l WHERE l::bigint<=total;
 UPDATE public.world_season_xp SET xp=total WHERE user_id=p_actor AND season_id=season;
 UPDATE public.world_progress SET lifetime_xp=lifetime_xp+gained,
  best_level=greatest(best_level,after_level),tour_done=tour_done OR p_kind='tour',
  streak=CASE WHEN gained=0 OR last_xp_day=today THEN streak WHEN last_xp_day=today-1 THEN streak+1 ELSE 1 END,
  last_xp_day=CASE WHEN gained>0 THEN today ELSE last_xp_day END,updated_at=now() WHERE user_id=p_actor;
 -- A Space name is not a storage position. Only a verified area or canonical bin
 -- on this recent creation earns the additional spot event, in this transaction.
 IF p_kind='add' AND public.findez_world_space_role(p_actor,item.space_id) IN ('owner','admin','editor')
 AND (EXISTS(SELECT 1 FROM public.world_item_places WHERE item_id=item.item_id AND space_id=item.space_id AND updated_by=p_actor AND area_id IS NOT NULL)
 OR item.bin_id IS NOT NULL AND EXISTS(SELECT 1 FROM public.app_access_audit WHERE target_id=item.item_id AND actor_id=p_actor AND action IN ('item_insert','item_update') AND created_at>now()-interval '10 minutes' AND changes->'after'->>'bin_id'=item.bin_id::text)) THEN
  extra:=public.findez_world_award(p_actor,'spot',p_ref,'{}',p_rules);
  gained:=gained+(extra->>'gained')::int; total:=(extra->>'xp')::bigint;
  after_level:=(extra->>'level')::int; completed:=completed||(extra->'quests_completed');
 END IF;
 RETURN jsonb_build_object('gained',gained,'xp',total,'level',after_level,'leveled_up',after_level>before_level,
  'previous_best_level',progress.best_level,'best_level',greatest(progress.best_level,after_level),'quests_completed',completed);
END $$;

CREATE FUNCTION public.findez_world_save_layout(p_actor uuid,p_space uuid,p_revision bigint,p_layout jsonb,p_rules jsonb)
RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path=public AS $$
DECLARE saved public.world_layouts; best int; piece jsonb; k text; ident uuid;
BEGIN
 PERFORM public.findez_world_lock_space(p_actor,p_space);
 PERFORM pg_advisory_xact_lock(hashtextextended('world:layout:'||p_space::text,0));
 SELECT coalesce(best_level,1) INTO best FROM public.world_progress WHERE user_id=p_actor;
 best:=coalesce(best,1);
 IF octet_length(p_layout::text)>=200000 OR p_layout->>'v'<>'2' OR (p_layout->>'floor')::int NOT BETWEEN 0 AND 15
 OR jsonb_array_length(p_layout->'pieces')>300 OR (p_rules->'styles'->>(p_layout->>'floor')::int)::int>best THEN RAISE check_violation; END IF;
 FOR piece IN SELECT value FROM jsonb_array_elements(p_layout->'pieces') LOOP
  IF NOT (p_rules->'locks' ? (piece->>'t')) OR (p_rules->'locks'->>(piece->>'t'))::int>best THEN RAISE check_violation; END IF;
 END LOOP;
 FOR k IN SELECT jsonb_object_keys(p_layout->'places') LOOP
  ident:=split_part(k,':',2)::uuid;
  IF split_part(k,':',1)='item' AND NOT EXISTS(SELECT 1 FROM public.items WHERE item_id=ident AND space_id=p_space)
  OR split_part(k,':',1)='bin' AND NOT EXISTS(SELECT 1 FROM public.bins WHERE id=ident AND space_id=p_space)
  OR split_part(k,':',1)='area' AND NOT EXISTS(SELECT 1 FROM public.world_storage_areas WHERE id=ident AND space_id=p_space) THEN RAISE check_violation; END IF;
 END LOOP;
 SELECT * INTO saved FROM public.world_layouts WHERE space_id=p_space FOR UPDATE;
 IF coalesce(saved.revision,0)<>p_revision THEN RAISE serialization_failure USING message='The room changed. Reload before saving.'; END IF;
 INSERT INTO public.world_layouts(space_id,layout,updated_by) VALUES(p_space,p_layout,p_actor)
 ON CONFLICT(space_id) DO UPDATE SET layout=excluded.layout,updated_by=p_actor,updated_at=now(),revision=world_layouts.revision+1 RETURNING * INTO saved;
 RETURN to_jsonb(saved)-'updated_by';
END $$;

CREATE FUNCTION public.findez_world_place(p_actor uuid,p_item uuid,p_area uuid,p_expected_area uuid,p_bin uuid,p_expected_bin uuid)
RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path=public AS $$
DECLARE item public.items; prior public.world_item_places; sid uuid;
BEGIN
 SELECT space_id INTO sid FROM public.items WHERE item_id=p_item;
 PERFORM public.findez_world_lock_space(p_actor,sid);
 SELECT * INTO item FROM public.items WHERE item_id=p_item FOR UPDATE;
 IF NOT FOUND OR item.space_id IS DISTINCT FROM sid THEN RAISE serialization_failure; END IF;
 SELECT * INTO prior FROM public.world_item_places WHERE item_id=p_item AND space_id=item.space_id FOR UPDATE;
 IF prior.area_id IS DISTINCT FROM p_expected_area OR item.bin_id IS DISTINCT FROM p_expected_bin THEN RAISE serialization_failure; END IF;
 IF p_area IS NOT NULL AND NOT EXISTS(SELECT 1 FROM public.world_storage_areas WHERE id=p_area AND space_id=item.space_id) THEN RAISE check_violation; END IF;
 IF p_bin IS NOT NULL AND NOT EXISTS(SELECT 1 FROM public.bins WHERE id=p_bin AND space_id=item.space_id AND inventory_id=item.inventory_id) THEN RAISE check_violation; END IF;
 -- The existing item's bin stays canonical. Its Space/location and quantities never change here.
 PERFORM set_config('request.headers',jsonb_build_object('x-findez-actor',p_actor)::text,true);
 IF item.bin_id IS DISTINCT FROM p_bin THEN UPDATE public.items SET bin_id=p_bin WHERE item_id=p_item; END IF;
 INSERT INTO public.world_item_places(item_id,space_id,area_id,updated_by) VALUES(p_item,item.space_id,p_area,p_actor)
 ON CONFLICT(item_id) DO UPDATE SET space_id=excluded.space_id,area_id=p_area,updated_by=p_actor,updated_at=now();
 RETURN jsonb_build_object('item_id',p_item,'space_id',item.space_id,'area_id',p_area,'bin_id',p_bin,'previous_area_id',prior.area_id,'previous_bin_id',item.bin_id);
END $$;

CREATE FUNCTION public.findez_world_area(p_actor uuid,p_space uuid,p_data jsonb) RETURNS jsonb
LANGUAGE plpgsql SECURITY DEFINER SET search_path=public AS $$
DECLARE saved public.world_storage_areas; parent uuid:=(p_data->>'parent_id')::uuid;
BEGIN
 PERFORM public.findez_world_lock_space(p_actor,p_space);
 PERFORM pg_advisory_xact_lock(hashtextextended('world:areas:'||p_space::text,0));
 IF NOT EXISTS(SELECT 1 FROM public.world_storage_areas WHERE id=(p_data->>'id')::uuid AND space_id=p_space)
 AND (SELECT count(*) FROM public.world_storage_areas WHERE space_id=p_space)>=100 THEN RAISE check_violation; END IF;
 IF parent IS NOT NULL AND NOT EXISTS(SELECT 1 FROM public.world_storage_areas WHERE id=parent AND space_id=p_space) THEN RAISE check_violation; END IF;
 INSERT INTO public.world_storage_areas(id,space_id,name,kind,parent_id,updated_by)
 VALUES((p_data->>'id')::uuid,p_space,btrim(p_data->>'name'),p_data->>'kind',parent,p_actor) ON CONFLICT(id) DO NOTHING RETURNING * INTO saved;
 IF saved.id IS NULL THEN SELECT * INTO saved FROM public.world_storage_areas WHERE id=(p_data->>'id')::uuid AND space_id=p_space; END IF;
 IF saved.id IS NULL OR saved.name<>btrim(p_data->>'name') OR saved.kind<>p_data->>'kind' OR saved.parent_id IS DISTINCT FROM parent THEN RAISE serialization_failure; END IF;
 RETURN to_jsonb(saved)-'updated_by';
END $$;

CREATE FUNCTION public.findez_world_share(p_actor uuid,p_id uuid,p_space uuid,p_token text,p_patch jsonb)
RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path=public AS $$
DECLARE saved public.world_shares; sid uuid;
BEGIN
 SELECT * INTO saved FROM public.world_shares WHERE id=p_id;
 sid:=coalesce(saved.space_id,p_space);
 PERFORM public.findez_world_lock_space(p_actor,sid);
 PERFORM pg_advisory_xact_lock(hashtextextended('world:share:'||p_id::text,0));
 SELECT * INTO saved FROM public.world_shares WHERE id=p_id FOR UPDATE;
 IF saved.id IS NOT NULL AND saved.space_id<>sid THEN RAISE serialization_failure; END IF;
 IF p_patch IS NULL THEN
  IF saved.id IS NOT NULL AND (saved.created_by<>p_actor OR saved.space_id<>p_space) THEN RAISE serialization_failure; END IF;
  IF saved.id IS NULL THEN
   INSERT INTO public.world_shares(id,space_id,token,created_by) VALUES(p_id,p_space,p_token,p_actor) RETURNING * INTO saved;
  END IF;
 ELSE
  IF saved.id IS NULL THEN RAISE insufficient_privilege; END IF;
  IF saved.revoked_at IS NULL THEN
   UPDATE public.world_shares SET
    show_counts=coalesce((p_patch->>'show_counts')::bool,show_counts),
    show_locations=coalesce((p_patch->>'show_locations')::bool,show_locations),
    show_photos=coalesce((p_patch->>'show_photos')::bool,show_photos),
    revoked_at=CASE WHEN coalesce((p_patch->>'revoke')::bool,false) THEN now() ELSE NULL END
   WHERE id=p_id RETURNING * INTO saved;
  END IF;
 END IF;
 RETURN to_jsonb(saved)-'created_by';
END $$;

CREATE FUNCTION public.findez_world_daily(p_actor uuid,p_scope uuid) RETURNS jsonb
LANGUAGE plpgsql SECURITY DEFINER SET search_path=public AS $$
DECLARE today date:=(now() AT TIME ZONE 'UTC')::date; targets uuid[];
BEGIN
 IF NOT public.findez_actor_active(p_actor) OR (p_scope<>p_actor AND NOT EXISTS(SELECT 1 FROM public.app_organization_members WHERE organization_id=p_scope AND user_id=p_actor)) THEN RAISE insufficient_privilege; END IF;
 PERFORM pg_advisory_xact_lock(hashtextextended('world:daily:'||p_scope::text||today::text,0));
 SELECT c.targets INTO targets FROM public.world_daily_challenges c WHERE scope_id=p_scope AND day=today;
 IF NOT FOUND THEN
  SELECT array_agg(item_id) INTO targets FROM (
   SELECT it.item_id FROM public.items it JOIN public.app_inventories inv USING(inventory_id)
   WHERE it.space_id IS NOT NULL AND nullif(btrim(it.name),'') IS NOT NULL AND nullif(btrim(it.location),'') IS NOT NULL
    AND (inv.organization_id=p_scope OR p_scope=p_actor AND inv.owner_user_id=p_actor AND inv.organization_id IS NULL)
   ORDER BY md5(p_scope::text||today::text||it.item_id::text),it.item_id LIMIT 5
  ) choice;
  targets:=coalesce(targets,'{}');
  INSERT INTO public.world_daily_challenges VALUES(p_scope,today,targets);
 END IF;
 RETURN jsonb_build_object('scope_id',p_scope,'day',today,'targets',targets,
  'score',(SELECT seconds FROM public.world_daily_scores WHERE scope_id=p_scope AND user_id=p_actor AND day=today));
END $$;

CREATE FUNCTION public.findez_world_score(p_actor uuid,p_scope uuid,p_seconds numeric,p_rules jsonb) RETURNS jsonb
LANGUAGE plpgsql SECURITY DEFINER SET search_path=public AS $$
DECLARE daily jsonb; result jsonb; best numeric; today date:=(now() AT TIME ZONE 'UTC')::date;
BEGIN
 daily:=public.findez_world_daily(p_actor,p_scope);
 IF p_seconds NOT BETWEEN 2 AND 3600 OR jsonb_array_length(daily->'targets')<>5 THEN RAISE check_violation; END IF;
 IF EXISTS(SELECT 1 FROM jsonb_array_elements_text(daily->'targets') v WHERE NOT EXISTS(SELECT 1 FROM public.items i WHERE i.item_id=v::uuid AND public.findez_world_space_role(p_actor,i.space_id) IS NOT NULL)) THEN RAISE insufficient_privilege; END IF;
 INSERT INTO public.world_daily_scores(scope_id,user_id,day,seconds) VALUES(p_scope,p_actor,today,p_seconds)
 ON CONFLICT(scope_id,user_id,day) DO UPDATE SET seconds=least(world_daily_scores.seconds,excluded.seconds),updated_at=now() RETURNING seconds INTO best;
 result:=public.findez_world_award(p_actor,'game','daily:'||p_scope::text||':'||today::text,jsonb_build_object('game','find','right',0,'seconds',p_seconds),p_rules);
 RETURN result||jsonb_build_object('seconds',best,'scope_id',p_scope,'day',today);
END $$;

DO $$ DECLARE f record; BEGIN
 FOR f IN SELECT oid::regprocedure AS signature FROM pg_proc WHERE pronamespace='public'::regnamespace
 AND proname IN ('findez_world_lock_space','findez_world_award','findez_world_save_layout','findez_world_place','findez_world_area','findez_world_share','findez_world_daily','findez_world_score') LOOP
  EXECUTE format('REVOKE ALL ON FUNCTION %s FROM PUBLIC,anon,authenticated',f.signature);
  EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO service_role',f.signature);
 END LOOP;
END $$;
NOTIFY pgrst,'reload schema';
COMMIT;
