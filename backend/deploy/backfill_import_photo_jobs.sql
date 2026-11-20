-- Catch up missed imports without editing items or reopening review decisions.
BEGIN;
SET LOCAL lock_timeout = '5s';
SET LOCAL statement_timeout = '60s';
WITH eligible AS (
    SELECT i.item_id, i.inventory_id, public.findez_enrichment_identity(to_jsonb(i)) AS identity,
           coalesce(s.timezone, 'UTC') AS zone, i.created_at AT TIME ZONE 'UTC' AS imported_at
    FROM public.items i
    LEFT JOIN public.app_inventory_intelligence_settings s USING (inventory_id)
    WHERE i.import_data IS NOT NULL AND i.inventory_id IS NOT NULL
      AND nullif(btrim(i.image_url), '') IS NULL AND coalesce(s.images_enabled, true)
), scheduled AS (
    SELECT *, ((imported_at AT TIME ZONE zone)::date + time '02:00') AS local_run
    FROM eligible
)
INSERT INTO public.app_item_enrichment (item_id, inventory_id, kind, identity, identity_key, due_at)
SELECT item_id, inventory_id, 'image', identity, md5(identity::text),
       CASE WHEN local_run AT TIME ZONE zone > imported_at THEN local_run AT TIME ZONE zone
            ELSE (local_run + interval '1 day') AT TIME ZONE zone END
FROM scheduled
ON CONFLICT (item_id, inventory_id, kind, identity_key) DO NOTHING;
COMMIT;
