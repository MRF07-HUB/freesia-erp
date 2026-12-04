CREATE FUNCTION sales.protect_progressed_order_item_updates() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_order_status TEXT;
BEGIN
    SELECT order_status
    INTO v_order_status
    FROM sales.customer_orders
    WHERE order_id = OLD.order_id
    FOR UPDATE;

    IF v_order_status NOT IN ('Pending', 'Under Review', 'Cancelled')
       AND current_setting(
           'freesia.order_modification_authorized',
           TRUE
       ) IS DISTINCT FROM 'authorized'
    THEN
        RAISE EXCEPTION
            'Direct modification of order items is prohibited for order % in status %. Use an approved modification request.',
            OLD.order_id, v_order_status;
    END IF;

    RETURN NEW;
END;
$$;