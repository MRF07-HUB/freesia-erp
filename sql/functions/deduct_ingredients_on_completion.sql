CREATE FUNCTION production.deduct_ingredients_on_completion() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE
    ingredient RECORD;
    v_location_id INTEGER;
BEGIN
    IF NEW.production_status = 'Completed'
       AND OLD.production_status <> 'Completed' THEN

        IF EXISTS (
            SELECT 1
            FROM inventory.stock_movements
            WHERE reference_type = 'Production Order'
              AND reference_id = NEW.production_order_id
              AND movement_type = 'Issue'
        ) THEN
            RAISE EXCEPTION
            'Stock already deducted for this production order.';
        END IF;

        FOR ingredient IN
            SELECT
                item_id,
                SUM(actual_quantity) AS used_quantity,
                MIN(recorded_by) AS recorded_by
            FROM production.ingredient_usage
            WHERE production_order_id = NEW.production_order_id
              AND production_batch_id IS NULL
            GROUP BY item_id
        LOOP
            SELECT storage_location_id
            INTO v_location_id
            FROM inventory.stock_balances
            WHERE item_id = ingredient.item_id
              AND quantity_available >= ingredient.used_quantity
            ORDER BY quantity_available DESC
            LIMIT 1
            FOR UPDATE;

            IF NOT FOUND THEN
                RAISE EXCEPTION
                'Insufficient stock for item ID %',
                ingredient.item_id;
            END IF;

            IF ingredient.recorded_by IS NULL THEN
                RAISE EXCEPTION
                'Ingredient usage must have a recorded_by employee.';
            END IF;

            UPDATE inventory.stock_balances
            SET quantity_on_hand = quantity_on_hand - ingredient.used_quantity
            WHERE item_id = ingredient.item_id
              AND storage_location_id = v_location_id
              AND quantity_available >= ingredient.used_quantity;

            INSERT INTO inventory.stock_movements (
                item_id,
                movement_type,
                quantity,
                from_location_id,
                movement_date,
                reference_type,
                reference_id,
                movement_reason,
                recorded_by
            )
            VALUES (
                ingredient.item_id,
                'Issue',
                ingredient.used_quantity,
                v_location_id,
                CURRENT_TIMESTAMP,
                'Production Order',
                NEW.production_order_id,
                'Ingredients consumed for production',
                ingredient.recorded_by
            );
        END LOOP;
    END IF;

    RETURN NEW;
END;
$$;