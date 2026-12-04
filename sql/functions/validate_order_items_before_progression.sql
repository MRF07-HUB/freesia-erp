CREATE FUNCTION sales.validate_order_items_before_progression() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    IF NEW.order_status IN (
        'Confirmed',
        'Awaiting Payment',
        'Ready for Production',
        'In Production',
        'Completed'
    )
    AND OLD.order_status IS DISTINCT FROM NEW.order_status
    AND NOT EXISTS (
        SELECT 1
        FROM sales.order_items oi
        WHERE oi.order_id = NEW.order_id
    )
    THEN
        RAISE EXCEPTION
            'Order % cannot move to % because it has no order items.',
            NEW.order_reference,
            NEW.order_status;
    END IF;

    RETURN NEW;
END;
$$;

