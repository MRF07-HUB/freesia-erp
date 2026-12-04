CREATE FUNCTION production.receive_finished_goods_on_completion() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_stock_unit_id INTEGER;
    v_item_active BOOLEAN;
    v_location_active BOOLEAN;
    v_allows_available_stock BOOLEAN;
    v_stock_batch_id INTEGER;
BEGIN

    IF OLD.production_status IS DISTINCT FROM 'Completed'
       AND NEW.production_status = 'Completed' THEN

        IF NEW.actual_quantity IS NULL
           OR NEW.actual_quantity <= 0 THEN
            RAISE EXCEPTION
                'Actual production quantity must be greater than zero.';
        END IF;

        SELECT stock_unit_id, is_active
        INTO v_stock_unit_id, v_item_active
        FROM inventory.items
        WHERE item_id = NEW.finished_item_id;

        IF NOT FOUND OR v_item_active IS NOT TRUE THEN
            RAISE EXCEPTION
                'Finished product does not exist or is inactive.';
        END IF;

        IF NEW.output_unit_id IS DISTINCT FROM v_stock_unit_id THEN
            RAISE EXCEPTION
                'Production output unit does not match inventory stock unit.';
        END IF;

        SELECT is_active, allows_available_stock
        INTO v_location_active, v_allows_available_stock
        FROM inventory.storage_locations
        WHERE storage_location_id = 7
        FOR SHARE;

        IF NOT FOUND
           OR v_location_active IS NOT TRUE
           OR v_allows_available_stock IS DISTINCT FROM FALSE THEN
            RAISE EXCEPTION
                'Quarantine location is not properly configured.';
        END IF;

        IF EXISTS (
            SELECT 1
            FROM inventory.stock_batches
            WHERE production_batch_id = NEW.production_batch_id
        ) THEN
            RAISE EXCEPTION
                'Finished goods already registered for production batch %.',
                NEW.production_batch_id;
        END IF;

        -- Create finished-goods batch.
        INSERT INTO inventory.stock_batches (
            item_id,
            batch_number,
            manufacturing_date,
            received_date,
            batch_quantity,
            remaining_quantity,
            batch_status,
            production_batch_id
        )
        VALUES (
            NEW.finished_item_id,
            'FG-PB-' || NEW.production_batch_id,
            NEW.production_date,
            CURRENT_DATE,
            NEW.actual_quantity,
            NEW.actual_quantity,
            'Quarantined',
            NEW.production_batch_id
        )
        RETURNING batch_id INTO v_stock_batch_id;

        -- Record physical quarantine storage.
        INSERT INTO inventory.batch_storage (
            batch_id,
            storage_location_id,
            quantity_stored
        )
        VALUES (
            v_stock_batch_id,
            7,
            NEW.actual_quantity
        );

        -- Update quarantine inventory balance.
        INSERT INTO inventory.stock_balances (
            item_id,
            storage_location_id,
            quantity_on_hand,
            quantity_reserved
        )
        VALUES (
            NEW.finished_item_id,
            7,
            NEW.actual_quantity,
            0
        )
        ON CONFLICT (item_id, storage_location_id)
        DO UPDATE SET
            quantity_on_hand =
                inventory.stock_balances.quantity_on_hand
                + EXCLUDED.quantity_on_hand,
            last_updated = CURRENT_TIMESTAMP;

        -- Record the finished-goods receipt in the inventory ledger.
        INSERT INTO inventory.stock_movements (
            item_id,
            movement_type,
            quantity,
            to_location_id,
            movement_date,
            reference_type,
            reference_id,
            movement_reason,
            recorded_by,
            batch_id
        )
        VALUES (
            NEW.finished_item_id,
            'Receipt',
            NEW.actual_quantity,
            7,
            CURRENT_TIMESTAMP,
            'Production Batch',
            NEW.production_batch_id,
            'Finished goods received automatically upon production completion.',
            NEW.production_supervisor_id,
            v_stock_batch_id
        );

    END IF;

    RETURN NEW;
END;
$$;
