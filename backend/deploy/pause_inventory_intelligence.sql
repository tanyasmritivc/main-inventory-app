-- Non-destructive rollback AFTER stopping the enrichment worker and restoring
-- the previous application release / disabling the intelligence feature flag.
-- Keep approved item values, review receipts and cleanup records intact.
-- No DROP, DELETE, customer-data restore, or modification of unrelated triggers.
BEGIN;
SET LOCAL lock_timeout = '5s';
SET LOCAL statement_timeout = '30s';
ALTER TABLE public.items DISABLE TRIGGER item_intelligence_insert;
ALTER TABLE public.items DISABLE TRIGGER item_intelligence_identity;
NOTIFY pgrst,'reload schema';
COMMIT;
