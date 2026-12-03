CREATE FUNCTION inventory.post_goods_receipt(p_receipt_id integer, p_recorded_by integer) RETURNS integer
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_receipt RECORD;
    v_line RECORD;
    v_batch_id INTEGER;
    v_location_id INTEGER;
    v_location_allows_stock BOOLEAN;
    v_batch_count INTEGER := 0;
    v_line_count INTEGER := 0;
BEGIN
    -- Lock the receipt to prevent simultaneous posting.
    SELECT *
    INTO v_receipt
    FROM inventory.goods_receipts
    WHERE goods_receipt_id = p_receipt_id
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Goods receipt % does not exist.', p_receipt_id;
    END IF;

    IF v_receipt.posting_status = 'Posted' THEN
        RAISE EXCEPTION 'Goods receipt % has already been posted.', p_receipt_id;
    END IF;

    IF v_receipt.receipt_status <> 'Received'
       OR v_receipt.inspection_status NOT IN ('Passed', 'Partially Passed') THEN
        RAISE EXCEPTION 'Receipt must be received and inspected before posting.';
    END IF;

    IF NOT EXISTS (
        SELECT 1
        FROM inventory.goods_receipt_items
        WHERE goods_receipt_id = p_receipt_id
    ) THEN
        RAISE EXCEPTION 'Goods receipt has no item lines.';
    END IF;

    -- Validate all receipt lines before changing inventory.
    IF EXISTS (
        SELECT 1
        FROM inventory.goods_receipt_items gri
        LEFT JOIN finance.purchase_order_items poi
          ON poi.purchase_order_item_id = gri.purchase_order_item_id
        WHERE gri.goods_receipt_id = p_receipt_id
          AND (
              poi.purchase_order_item_id IS NULL
              OR poi.purchase_order_id <> v_receipt.purchase_order_id
              OR gri.received_quantity <= 0
              OR gri.accepted_quantity < 0
              OR gri.rejected_quantity < 0
              OR gri.received_quantity <>
                 gri.accepted_quantity + gri.rejected_quantity
              OR gri.received_quantity > poi.ordered_quantity
          )
    ) THEN
        RAISE EXCEPTION
            'Receipt lines contain invalid quantities or purchase-order references.';
    END IF;

    FOR v_line IN
        SELECT *
        FROM inventory.goods_receipt_items
        WHERE goods_receipt_id = p_receipt_id
        ORDER BY goods_receipt_item_id
    LOOP
        v_line_count := v_line_count + 1;

        -- Determine the normal storage location.
        v_location_id := CASE v_line.item_id
            WHEN 1 THEN 2  -- Rice
            WHEN 3 THEN 2  -- Cooking Oil
            WHEN 2 THEN 1  -- Chicken
            WHEN 5 THEN 4  -- Food Containers
            WHEN 6 THEN 4  -- Product Labels
            ELSE NULL
        END;

        IF v_location_id IS NULL THEN
            RAISE EXCEPTION
                'No approved storage mapping exists for item %.',
                v_line.item_id;
        END IF;

        -- Post accepted goods.
        IF v_line.accepted_quantity > 0 THEN

            SELECT allows_available_stock
            INTO v_location_allows_stock
            FROM inventory.storage_locations
            WHERE storage_location_id = v_location_id;

            IF NOT FOUND OR NOT v_location_allows_stock THEN
                RAISE EXCEPTION
                    'Accepted stock destination % does not permit available stock.',
                    v_location_id;
            END IF;

            INSERT INTO inventory.stock_batches (
                item_id,
                goods_receipt_item_id,
                batch_number,
                received_date,
                batch_quantity,
                remaining_quantity,
                batch_status
            )
            VALUES (
                v_line.item_id,
                v_line.goods_receipt_item_id,
                v_receipt.receipt_reference || '-GRI-' ||
                    v_line.goods_receipt_item_id || '-ACC',
                CURRENT_DATE,
                v_line.accepted_quantity,
                v_line.accepted_quantity,
                'Available'
            )
            RETURNING batch_id INTO v_batch_id;

            INSERT INTO inventory.batch_storage (
                batch_id,
                storage_location_id,
                quantity_stored
            )
            VALUES (
                v_batch_id,
                v_location_id,
                v_line.accepted_quantity
            );

            INSERT INTO inventory.stock_balances (
                item_id,
                storage_location_id,
                quantity_on_hand,
                quantity_reserved,
                quantity_available
            )
            VALUES (
                v_line.item_id,
                v_location_id,
                v_line.accepted_quantity,
                0,
                v_line.accepted_quantity
            )
            ON CONFLICT (item_id, storage_location_id)
            DO UPDATE SET
                quantity_on_hand =
                    inventory.stock_balances.quantity_on_hand
                    + EXCLUDED.quantity_on_hand,
                quantity_available =
                    inventory.stock_balances.quantity_on_hand
                    + EXCLUDED.quantity_on_hand
                    - inventory.stock_balances.quantity_reserved,
                last_updated = CURRENT_TIMESTAMP;

            INSERT INTO inventory.stock_movements (
                item_id,
                movement_type,
                quantity,
                to_location_id,
                reference_type,
                reference_id,
                movement_reason,
                recorded_by,
                batch_id
            )
            VALUES (
                v_line.item_id,
                'Receipt',
                v_line.accepted_quantity,
                v_location_id,
                'Goods Receipt',
                p_receipt_id,
                'Accepted supplier delivery: ' ||
                    v_receipt.receipt_reference,
                p_recorded_by,
                v_batch_id
            );

            v_batch_count := v_batch_count + 1;
        END IF;

        -- Post rejected goods into quarantine.
        IF v_line.rejected_quantity > 0 THEN

            SELECT allows_available_stock
            INTO v_location_allows_stock
            FROM inventory.storage_locations
            WHERE storage_location_id = 7;

            IF NOT FOUND OR v_location_allows_stock THEN
                RAISE EXCEPTION
                    'Quarantine location must not permit available stock.';
            END IF;

            INSERT INTO inventory.stock_batches (
                item_id,
                goods_receipt_item_id,
                batch_number,
                received_date,
                batch_quantity,
                remaining_quantity,
                batch_status
            )
            VALUES (
                v_line.item_id,
                v_line.goods_receipt_item_id,
                v_receipt.receipt_reference || '-GRI-' ||
                    v_line.goods_receipt_item_id || '-REJ',
                CURRENT_DATE,
                v_line.rejected_quantity,
                v_line.rejected_quantity,
                'Quarantined'
            )
            RETURNING batch_id INTO v_batch_id;

            INSERT INTO inventory.batch_storage (
                batch_id,
                storage_location_id,
                quantity_stored
            )
            VALUES (
                v_batch_id,
                7,
                v_line.rejected_quantity
            );

            INSERT INTO inventory.stock_balances (
                item_id,
                storage_location_id,
                quantity_on_hand,
                quantity_reserved,
                quantity_available
            )
            VALUES (
                v_line.item_id,
                7,
                v_line.rejected_quantity,
                0,
                0
            )
            ON CONFLICT (item_id, storage_location_id)
            DO UPDATE SET
                quantity_on_hand =
                    inventory.stock_balances.quantity_on_hand
                    + EXCLUDED.quantity_on_hand,
                quantity_available = 0,
                last_updated = CURRENT_TIMESTAMP;

            INSERT INTO inventory.stock_movements (
                item_id,
                movement_type,
                quantity,
                to_location_id,
                reference_type,
                reference_id,
                movement_reason,
                recorded_by,
                batch_id
            )
            VALUES (
                v_line.item_id,
                'Receipt',
                v_line.rejected_quantity,
                7,
                'Goods Receipt',
                p_receipt_id,
                'Rejected supplier delivery: ' ||
                    v_receipt.receipt_reference,
                p_recorded_by,
                v_batch_id
            );

            v_batch_count := v_batch_count + 1;
        END IF;
    END LOOP;

    -- Mark receipt as posted only after all inventory updates succeed.
    UPDATE inventory.goods_receipts
    SET
        posting_status = 'Posted',
        posted_at = CURRENT_TIMESTAMP
    WHERE goods_receipt_id = p_receipt_id;

    RETURN v_batch_count;
END;
$$;
