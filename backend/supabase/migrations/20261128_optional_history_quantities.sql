BEGIN;

-- Incomplete history can be recorded, but it cannot authorize a stock movement.
ALTER TABLE public.supplier_order_lines
  ALTER COLUMN purchase_quantity DROP NOT NULL,
  ALTER COLUMN units_per_pack DROP NOT NULL,
  DROP CONSTRAINT supplier_order_lines_source_status_check,
  ADD CONSTRAINT supplier_order_lines_source_status_check CHECK (
    source_status IN ('unknown','ordered','shipped','delivered','cancelled','returned')
    OR (historical AND received = 0 AND cancelled = 0 AND length(btrim(source_status)) BETWEEN 1 AND 10000)
  ),
  ADD CONSTRAINT supplier_order_lines_known_receivable_units CHECK (
    (purchase_quantity IS NOT NULL AND units_per_pack IS NOT NULL)
    OR (historical AND received = 0 AND cancelled = 0)
  );

COMMIT;
