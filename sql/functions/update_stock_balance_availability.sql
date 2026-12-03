CREATE FUNCTION inventory.update_stock_balance_availability() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_allows_available_stock BOOLEAN;
BEGIN
    SELECT allows_available_stock
    INTO v_allows_available_stock
    FROM inventory.storage_locations
    WHERE storage_location_id = NEW.storage_location_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION
            'Storage location % does not exist.',
            NEW.storage_location_id;
    END IF;

    NEW.quantity_available :=
        CASE
            WHEN v_allows_available_stock
                THEN NEW.quantity_on_hand - NEW.quantity_reserved
            ELSE 0
        END;

    NEW.last_updated := CURRENT_TIMESTAMP;

    RETURN NEW;
END;
$$;
