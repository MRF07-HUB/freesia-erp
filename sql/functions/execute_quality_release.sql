CREATE FUNCTION inventory.execute_quality_release(p_quality_release_id integer, p_executed_by integer) RETURNS integer
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_release RECORD;
    v_batch RECORD;
    v_employee RECORD;
    v_source_location RECORD;
    v_destination_location RECORD;
    v_source_storage RECORD;
    v_source_balance RECORD;

    v_stock_movement_id INTEGER;
BEGIN
    -- 1. Lock the quality release.
    SELECT *
    INTO v_release
    FROM inventory.quality_releases
    WHERE quality_release_id = p_quality_release_id
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION
            'Quality release % does not exist.',
            p_quality_release_id;
    END IF;

    IF v_release.release_status <> 'Approved' THEN
        RAISE EXCEPTION
            'Only Approved quality releases can be executed. Current status: %.',
            v_release.release_status;
    END IF;

    IF v_release.stock_movement_id IS NOT NULL THEN
        RAISE EXCEPTION
            'This quality release already has a stock movement.';
    END IF;

    -- 2. Verify the executing employee.
    SELECT job_title, employment_status
    INTO v_employee
    FROM core.employees
    WHERE employee_id = p_executed_by;

    IF NOT FOUND
       OR v_employee.job_title <> 'Inventory Manager'
       OR v_employee.employment_status <> 'Active' THEN

        RAISE EXCEPTION
            'Only an active Inventory Manager can execute this release.';
    END IF;

    -- 3. Verify the linked approval.
    IF NOT EXISTS (
        SELECT 1
        FROM inventory.inventory_approvals
        WHERE inventory_approval_id =
              v_release.inventory_approval_id
          AND reference_type = 'Quality Release'
          AND reference_id = p_quality_release_id
          AND approval_status = 'Approved'
    ) THEN
        RAISE EXCEPTION
            'A valid Approved inventory authorization is required.';
    END IF;

    -- 4. Lock and validate the finished-goods stock batch.
    SELECT *
    INTO v_batch
    FROM inventory.stock_batches
    WHERE batch_id = v_release.stock_batch_id
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION
            'The referenced stock batch does not exist.';
    END IF;

    IF v_batch.production_batch_id
       IS DISTINCT FROM v_release.production_batch_id THEN

        RAISE EXCEPTION
            'Stock batch does not belong to the requested production batch.';
    END IF;

    IF v_batch.item_id IS DISTINCT FROM (
        SELECT finished_item_id
        FROM production.production_batches
        WHERE production_batch_id =
              v_release.production_batch_id
    ) THEN
        RAISE EXCEPTION
            'Stock batch item does not match the production output item.';
    END IF;

    IF v_batch.batch_status NOT IN ('Quarantined', 'Available') THEN
        RAISE EXCEPTION
            'Stock batch status % does not permit quality release.',
            v_batch.batch_status;
    END IF;

    IF v_batch.expiry_date IS NOT NULL
       AND v_batch.expiry_date < CURRENT_DATE THEN

        RAISE EXCEPTION
            'Expired stock cannot be released.';
    END IF;

    IF v_batch.remaining_quantity < v_release.requested_quantity THEN
        RAISE EXCEPTION
            'Insufficient remaining batch quantity.';
    END IF;

    -- 5. Validate source and destination locations.
    SELECT *
    INTO v_source_location
    FROM inventory.storage_locations
    WHERE storage_location_id =
          v_release.source_location_id
    FOR UPDATE;

    IF NOT FOUND
       OR v_source_location.allows_available_stock IS DISTINCT FROM FALSE THEN

        RAISE EXCEPTION
            'The source location must be a restricted quarantine location.';
    END IF;

    SELECT *
    INTO v_destination_location
    FROM inventory.storage_locations
    WHERE storage_location_id =
          v_release.destination_location_id
    FOR UPDATE;

    IF NOT FOUND
       OR v_destination_location.allows_available_stock IS DISTINCT FROM TRUE THEN

        RAISE EXCEPTION
            'The destination location must permit available stock.';
    END IF;

    -- 6. Lock and verify the physical batch quantity at source.
    SELECT *
    INTO v_source_storage
    FROM inventory.batch_storage
    WHERE batch_id = v_release.stock_batch_id
      AND storage_location_id = v_release.source_location_id
    FOR UPDATE;

    IF NOT FOUND
       OR v_source_storage.quantity_stored <
          v_release.requested_quantity THEN

        RAISE EXCEPTION
            'Insufficient physical batch quantity at the source location.';
    END IF;

    -- 7. Lock and verify the source stock balance.
    SELECT *
    INTO v_source_balance
    FROM inventory.stock_balances
    WHERE item_id = v_batch.item_id
      AND storage_location_id = v_release.source_location_id
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION
            'Source stock balance does not exist.';
    END IF;

    IF v_source_balance.quantity_reserved <> 0
       OR v_source_balance.quantity_on_hand <
          v_release.requested_quantity THEN

        RAISE EXCEPTION
            'Source stock balance is insufficient or contains reserved stock.';
    END IF;

    -- 8. Reduce source batch storage.
    UPDATE inventory.batch_storage
    SET
        quantity_stored =
            quantity_stored - v_release.requested_quantity,
        last_updated = CURRENT_TIMESTAMP
    WHERE batch_storage_id =
          v_source_storage.batch_storage_id;

    -- 9. Add quantity to destination batch storage.
    INSERT INTO inventory.batch_storage (
        batch_id,
        storage_location_id,
        quantity_stored,
        last_updated
    )
    VALUES (
        v_release.stock_batch_id,
        v_release.destination_location_id,
        v_release.requested_quantity,
        CURRENT_TIMESTAMP
    )
    ON CONFLICT (batch_id, storage_location_id)
    DO UPDATE SET
        quantity_stored =
            inventory.batch_storage.quantity_stored
            + EXCLUDED.quantity_stored,
        last_updated = CURRENT_TIMESTAMP;

    -- 10. Reduce source stock balance.
    UPDATE inventory.stock_balances
    SET quantity_on_hand =
        quantity_on_hand - v_release.requested_quantity
    WHERE stock_balance_id =
          v_source_balance.stock_balance_id;

    -- 11. Add quantity to destination stock balance.
    INSERT INTO inventory.stock_balances (
        item_id,
        storage_location_id,
        quantity_on_hand,
        quantity_reserved
    )
    VALUES (
        v_batch.item_id,
        v_release.destination_location_id,
        v_release.requested_quantity,
        0
    )
    ON CONFLICT (item_id, storage_location_id)
    DO UPDATE SET
        quantity_on_hand =
            inventory.stock_balances.quantity_on_hand
            + EXCLUDED.quantity_on_hand;

    -- 12. Make the batch globally Available.
    -- Quarantine stock remains unavailable through location rules.
    UPDATE inventory.stock_batches
    SET batch_status = 'Available'
    WHERE batch_id = v_release.stock_batch_id;

    -- 13. Record exactly one physical Transfer.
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
        v_batch.item_id,
        'Transfer',
        v_release.requested_quantity,
        v_release.source_location_id,
        v_release.destination_location_id,
        CURRENT_TIMESTAMP,
        'Quality Release',
        p_quality_release_id,
        'Approved quality release from quarantine to available storage.',
        p_executed_by,
        v_release.stock_batch_id
    )
    RETURNING stock_movement_id
    INTO v_stock_movement_id;

    -- 14. Complete and link the quality release.
    UPDATE inventory.quality_releases
    SET
        release_status = 'Released',
        executed_by = p_executed_by,
        released_at = CURRENT_TIMESTAMP,
        stock_movement_id = v_stock_movement_id
    WHERE quality_release_id = p_quality_release_id;

    RETURN v_stock_movement_id;

END;
$$;