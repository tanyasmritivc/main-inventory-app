-- Preserve the deployed trigger definition and all scheduling / decision guards.
DO $migration$
DECLARE
    definition text := pg_get_functiondef('public.findez_enrichment_enqueue()'::regprocedure);
    imported_only text := 'IF NEW.import_data IS NOT NULL AND nullif(btrim(NEW.image_url),'''') IS NULL AND coalesce(enabled,true) THEN';
    any_item text := 'IF nullif(btrim(NEW.image_url),'''') IS NULL AND coalesce(enabled,true) THEN';
BEGIN
    IF strpos(definition, imported_only) > 0 THEN
        EXECUTE replace(definition, imported_only, any_item);
    ELSIF strpos(definition, any_item) = 0 THEN
        RAISE EXCEPTION 'Unexpected photo enqueue definition';
    END IF;
END
$migration$;
