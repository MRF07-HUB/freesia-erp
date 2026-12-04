CREATE FUNCTION production.deduct_batch_ingredients_on_completion() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_usage RECORD;
    v_batch RECORD;
    v_storage RECORD;

    v_remaining NUMERIC;
    v_batch_remaining NUMERIC;
    v_allocation NUMERIC;
    v_stock_unit_id INTEGER;
BEGIN
    -- Only process a transition into Completed.
    IF OLD.production_status IS DISTINCT FROM 'Completed'
       AND NEW.production_status = 'Completed' THEN

        -- Prevent duplicate batch deductions.
        IF EXISTS (
            SELECT 1
            FROM inventory.stock_movements
            WHERE reference_type = 'Production Batch'
              AND reference_id = NEW.production_batch_id
              AND movement_type = 'Issue'
        ) THEN
            RAISE EXCEPTION
                'Inventory has already been deducted for production batch %.',
                NEW.production_batch_id;
        END IF;

        -- A batch must have recorded ingredient consumption.
        IF NOT EXISTS (
            SELECT 1
            FROM production.ingredient_usage
            WHERE production_batch_id = NEW.production_batch_id
        ) THEN
            RAISE EXCEPTION
                'Cannot complete batch %: no ingredient usage records exist.',
                NEW.production_batch_id;
        END IF;

        -- Reject invalid consumption records.
        IF EXISTS (
            SELECT 1
            FROM production.ingredient_usage
            WHERE production_batch_id = NEW.production_batch_id
              AND (
                  actual_quantity < 0
                  OR recorded_by IS NULL
              )
        ) THEN
            RAISE EXCEPTION
                'Invalid ingredient usage: quantities must be non-negative and recorded_by must be supplied.';
        END IF;

        -- Process each ingredient and its recording employee.
        FOR v_usage IN
            SELECT
                item_id,
                unit_id,
                recorded_by,
                SUM(actual_quantity) AS total_quantity
            FROM production.ingredient_usage
            WHERE production_batch_id = NEW.production_batch_id
            GROUP BY item_id, unit_id, recorded_by
            ORDER BY item_id, recorded_by
        LOOP

            -- Confirm that consumption uses the inventory stock unit.
            SELECT stock_unit_id
            INTO v_stock_unit_id
            FROM inventory.items
            WHERE item_id = v_usage.item_id;

            IF v_usage.unit_id IS DISTINCT FROM v_stock_unit_id THEN
                RAISE EXCEPTION
                    'Unit mismatch for inventory item %.',
                    v_usage.item_id;
            END IF;

            v_remaining := v_usage.total_quantity;

            IF v_remaining = 0 THEN
                CONTINUE;
            END IF;

            -- Allocate from eligible stock batches in FEFO/FIFO order.
            FOR v_batch IN
                SELECT
                    b.batch_id,
                    b.remaining_quantity
                FROM inventory.stock_batches b
                WHERE b.item_id = v_usage.item_id
                  AND b.batch_status = 'Available'
                  AND b.remaining_quantity > 0
                  AND (
                      b.expiry_date IS NULL
                      OR b.expiry_date >= CURRENT_DATE
                  )
                ORDER BY
                    (b.expiry_date IS NULL),
                    b.expiry_date ASC NULLS LAST,
                    b.received_date,
                    b.batch_id
                FOR UPDATE OF b
            LOOP

                v_batch_remaining := v_batch.remaining_quantity;

                -- Find physical storage and matching stock balance.
                FOR v_storage IN
                    SELECT
                        bs.batch_storage_id,
                        bs.storage_location_id,
                        bs.quantity_stored,
                        bal.stock_balance_id,
                        bal.quantity_available
                    FROM inventory.batch_storage bs
                    JOIN inventory.stock_balances bal
                      ON bal.item_id = v_usage.item_id
                     AND bal.storage_location_id = bs.storage_location_id
                    WHERE bs.batch_id = v_batch.batch_id
                      AND bs.quantity_stored > 0
                      AND bal.quantity_available > 0
                    ORDER BY
                        bs.storage_location_id,
                        bs.batch_storage_id
                    FOR UPDATE OF bs, bal
                LOOP

                    EXIT WHEN v_remaining <= 0
                           OR v_batch_remaining <= 0;

                    v_allocation := LEAST(
                        v_remaining,
                        v_batch_remaining,
                        v_storage.quantity_stored,
                        v_storage.quantity_available
                    );

                    IF v_allocation > 0 THEN

                        -- Update physical batch storage.
                        UPDATE inventory.batch_storage
                        SET
                            quantity_stored = quantity_stored - v_allocation,
                            last_updated = CURRENT_TIMESTAMP
                        WHERE batch_storage_id =
                              v_storage.batch_storage_id;

                        -- Update inventory stock balance.
                        UPDATE inventory.stock_balances
                        SET
                            quantity_on_hand = quantity_on_hand - v_allocation,
                            last_updated = CURRENT_TIMESTAMP
                        WHERE stock_balance_id =
                              v_storage.stock_balance_id;

                        -- Update the stock batch traceability record.
                        UPDATE inventory.stock_batches
                        SET
                            remaining_quantity =
                                remaining_quantity - v_allocation,
                            batch_status = CASE
                                WHEN remaining_quantity - v_allocation = 0
                                THEN 'Depleted'
                                ELSE batch_status
                            END
                        WHERE batch_id = v_batch.batch_id;

                        -- Record the exact batch and location consumed.
                        INSERT INTO inventory.stock_movements (
                            item_id,
                            movement_type,
                            quantity,
                            from_location_id,
                            to_location_id,
                            movement_date,
                            reference_type,
                            reference_id,
                            movement_reason,
                            recorded_by,
                            batch_id
                        )
                        VALUES (
                            v_usage.item_id,
                            'Issue',
                            v_allocation,
                            v_storage.storage_location_id,
                            NULL,
                            CURRENT_TIMESTAMP,
                            'Production Batch',
                            NEW.production_batch_id,
                            'Ingredients consumed for production batch',
                            v_usage.recorded_by,
                            v_batch.batch_id
                        );

                        v_remaining :=
                            v_remaining - v_allocation;

                        v_batch_remaining :=
                            v_batch_remaining - v_allocation;

                    END IF;

                END LOOP;

                EXIT WHEN v_remaining <= 0;

            END LOOP;

            -- Never allow an untraceable or incomplete deduction.
            IF v_remaining > 0 THEN
                RAISE EXCEPTION
                    'Insufficient eligible traceable stock for item %. Shortage: %.',
                    v_usage.item_id,
                    v_remaining;
            END IF;

        END LOOP;

    END IF;

    RETURN NEW;
END;
$$;