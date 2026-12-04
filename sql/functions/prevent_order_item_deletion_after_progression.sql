CREATE FUNCTION sales.prevent_order_item_deletion_after_progression() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_order_status VARCHAR(50);
    v_remaining_items INTEGER;
BEGIN
    SELECT order_status
    INTO v_order_status
    FROM sales.customer_orders
    WHERE order_id = OLD.order_id
    FOR UPDATE;

    SELECT COUNT(*)
    INTO v_remaining_items
    FROM sales.order_items
    WHERE order_id = OLD.order_id
      AND order_item_id <> OLD.order_item_id;

    IF v_order_status IN (
        'Confirmed',
        'Awaiting Payment',
        'Ready for Production',
        'In Production',
        'Completed'
    )
    AND v_remaining_items = 0
    THEN
        RAISE EXCEPTION
            'Cannot delete the final item from order % while its status is %.',
            OLD.order_id,
            v_order_status;
    END IF;

    RETURN OLD;
END;
$$;
