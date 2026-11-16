BEGIN;
SET LOCAL lock_timeout='5s';
SET LOCAL statement_timeout='30s';
ALTER TABLE public.items ENABLE TRIGGER item_intelligence_insert;
ALTER TABLE public.items ENABLE TRIGGER item_intelligence_identity;
NOTIFY pgrst,'reload schema';
COMMIT;
