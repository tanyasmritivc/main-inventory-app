-- Install a requested personal threshold in the same transaction as its reviewed item.
-- Patch the existing function so concurrent additions, permissions, and earlier receipts
-- retain the deployed implementation and grants.
DO $migration$
DECLARE
 definition text := pg_get_functiondef('public.findez_chat_item_action(uuid,uuid,uuid,text,integer)'::regprocedure);
 anchor text := 'IF target.item_id IS DISTINCT FROM inserted_id THEN RAISE check_violation; END IF;';
 flag text := $code$
    IF entry ? 'low_stock_below' THEN
     IF jsonb_typeof(entry->'low_stock_below') IS DISTINCT FROM 'number'
        OR (entry->>'low_stock_below')::numeric NOT BETWEEN 1 AND 1000001
        OR trunc((entry->>'low_stock_below')::numeric) <> (entry->>'low_stock_below')::numeric
     THEN RAISE check_violation; END IF;
     PERFORM public.findez_notification_stock_rules(p_actor, jsonb_build_array(jsonb_build_object(
      'item_id', target.item_id, 'threshold', (entry->>'low_stock_below')::integer - 1)), false);
    END IF;$code$;
BEGIN
 IF position(anchor||flag IN definition)>0 THEN RETURN; END IF;
 IF array_length(string_to_array(definition,anchor),1)<>2 THEN
  RAISE EXCEPTION 'Unexpected reviewed item insertion function';
 END IF;
 PERFORM 'public.findez_notification_stock_rules(uuid,jsonb,boolean)'::regprocedure;
 EXECUTE replace(definition,anchor,anchor||flag);
END $migration$;
