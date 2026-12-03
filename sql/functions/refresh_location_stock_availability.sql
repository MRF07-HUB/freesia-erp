CREATE FUNCTION inventory.refresh_location_stock_availability() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    IF OLD.allows_available_stock IS DISTINCT FROM NEW.allows_available_stock THEN

        UPDATE inventory.stock_balances
        SET quantity_available =
            CASE
                WHEN NEW.allows_available_stock
                    THEN quantity_on_hand - quantity_reserved
                ELSE 0
            END,
            last_updated = CURRENT_TIMESTAMP
        WHERE storage_location_id = NEW.storage_location_id;

    END IF;

    RETURN NEW;
END;
$$;