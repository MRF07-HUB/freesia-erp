CREATE FUNCTION sales.apply_order_item_modification(p_modification_id integer, p_order_item_id integer, p_changed_by integer, p_change_reason text, p_changes jsonb) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'sales', 'finance', 'core'
    AS $$
DECLARE
    v_request RECORD;
    v_old RECORD;
    v_new RECORD;
    v_key TEXT;
    v_field TEXT;
    v_old_value TEXT;
    v_new_value TEXT;
    v_quantity INTEGER;
    v_unit_price NUMERIC;

    v_allowed_fields TEXT[] := ARRAY[
        'meal_id',
        'quantity',
        'portion_description',
        'unit_price',
        'special_instructions',
        'mapping_id'
    ];
BEGIN
    IF p_change_reason IS NULL OR btrim(p_change_reason) = '' THEN
        RAISE EXCEPTION 'A modification reason is required.';
    END IF;

    IF p_changes IS NULL
       OR jsonb_typeof(p_changes) <> 'object'
       OR p_changes = '{}'::jsonb THEN
        RAISE EXCEPTION 'Provide at least one field to modify.';
    END IF;

    -- Validate permitted fields.
    FOR v_key IN SELECT jsonb_object_keys(p_changes)
    LOOP
        IF NOT v_key = ANY(v_allowed_fields) THEN
            RAISE EXCEPTION 'Field "%" is not permitted.', v_key;
        END IF;
    END LOOP;

    -- Validate incoming values.
    IF p_changes ? 'quantity'
       AND (
           p_changes->'quantity' = 'null'::jsonb
           OR (p_changes->>'quantity')::INTEGER <= 0
       ) THEN
        RAISE EXCEPTION 'Quantity must be greater than zero.';
    END IF;

    IF p_changes ? 'meal_id'
       AND (
           p_changes->'meal_id' = 'null'::jsonb
           OR (p_changes->>'meal_id')::INTEGER <= 0
       ) THEN
        RAISE EXCEPTION 'Meal ID must be positive.';
    END IF;

    IF p_changes ? 'unit_price'
       AND (
           p_changes->'unit_price' = 'null'::jsonb
           OR (p_changes->>'unit_price')::NUMERIC < 0
       ) THEN
        RAISE EXCEPTION 'Unit price cannot be negative or NULL.';
    END IF;

    IF p_changes ? 'mapping_id'
       AND p_changes->'mapping_id' <> 'null'::jsonb
       AND (p_changes->>'mapping_id')::INTEGER <= 0 THEN
        RAISE EXCEPTION 'Mapping ID must be positive or NULL.';
    END IF;

    -- Retrieve and lock approved request.
    SELECT *
    INTO v_request
    FROM sales.order_modification_requests
    WHERE modification_id = p_modification_id
    FOR UPDATE;

    IF NOT FOUND OR v_request.approval_status <> 'Approved' THEN
        RAISE EXCEPTION 'An approved modification request is required.';
    END IF;

    IF v_request.approved_fields IS NULL
       OR jsonb_typeof(v_request.approved_fields) <> 'array'
       OR v_request.approved_fields = '[]'::jsonb THEN
        RAISE EXCEPTION 'The approved request has no valid approved fields.';
    END IF;

    -- Enforce approved field scope.
    FOR v_key IN SELECT jsonb_object_keys(p_changes)
    LOOP
        IF NOT (v_request.approved_fields ? v_key) THEN
            RAISE EXCEPTION
                'Field "%" was not included in the approved modification scope.',
                v_key;
        END IF;
    END LOOP;

    -- Validate applying employee.
    IF NOT EXISTS (
        SELECT 1
        FROM core.employees
        WHERE employee_id = p_changed_by
          AND employment_status = 'Active'
    ) THEN
        RAISE EXCEPTION 'The applying employee must be active.';
    END IF;

    -- Validate independent approval.
    IF v_request.reviewed_by IS NULL
       OR v_request.reviewed_by = v_request.requested_by_employee
       OR NOT EXISTS (
           SELECT 1
           FROM core.employees
           WHERE employee_id = v_request.reviewed_by
             AND employment_status = 'Active'
       ) THEN
        RAISE EXCEPTION 'The approval record is invalid.';
    END IF;

    -- Retrieve and lock order item.
    SELECT *
    INTO v_old
    FROM sales.order_items
    WHERE order_item_id = p_order_item_id
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Order item % does not exist.', p_order_item_id;
    END IF;

    IF v_old.order_id <> v_request.order_id THEN
        RAISE EXCEPTION 'The approved request belongs to another order.';
    END IF;

    IF v_old.modification_id IS NOT NULL
       AND v_old.modification_id <> p_modification_id THEN
        RAISE EXCEPTION
            'This item is already linked to another modification request.';
    END IF;

    -- Calculate resulting quantity and price.
    v_quantity := CASE
        WHEN p_changes ? 'quantity'
            THEN (p_changes->>'quantity')::INTEGER
        ELSE v_old.quantity
    END;

    v_unit_price := CASE
        WHEN p_changes ? 'unit_price'
            THEN (p_changes->>'unit_price')::NUMERIC
        ELSE v_old.unit_price
    END;

    -- Authorize controlled update.
    PERFORM set_config(
        'freesia.order_modification_authorized',
        'authorized',
        TRUE
    );

    UPDATE sales.order_items AS oi
    SET
        meal_id = CASE
            WHEN p_changes ? 'meal_id'
                THEN (p_changes->>'meal_id')::INTEGER
            ELSE oi.meal_id
        END,

        quantity = v_quantity,

        portion_description = CASE
            WHEN p_changes ? 'portion_description'
                THEN p_changes->>'portion_description'
            ELSE oi.portion_description
        END,

        unit_price = v_unit_price,

        special_instructions = CASE
            WHEN p_changes ? 'special_instructions'
                THEN p_changes->>'special_instructions'
            ELSE oi.special_instructions
        END,

        mapping_id = CASE
            WHEN p_changes ? 'mapping_id'
                THEN (p_changes->>'mapping_id')::INTEGER
            ELSE oi.mapping_id
        END,

        modification_id = p_modification_id

    WHERE oi.order_item_id = p_order_item_id
    RETURNING * INTO v_new;

    PERFORM set_config(
        'freesia.order_modification_authorized',
        '',
        TRUE
    );

    -- Audit explicitly requested field changes.
    FOR v_key IN SELECT jsonb_object_keys(p_changes)
    LOOP
        v_field := v_key;

        v_old_value := to_jsonb(v_old)->>v_field;
        v_new_value := to_jsonb(v_new)->>v_field;

        IF v_old_value IS DISTINCT FROM v_new_value THEN
            INSERT INTO sales.order_audit_log (
                order_id,
                action_type,
                field_name,
                old_value,
                new_value,
                change_reason,
                changed_by,
                changed_at,
                modification_id
            )
            VALUES (
                v_old.order_id,
                'Updated',
                'order_item_id=' || p_order_item_id || '.' || v_field,
                v_old_value,
                v_new_value,
                p_change_reason,
                p_changed_by,
                CURRENT_TIMESTAMP,
                p_modification_id
            );
        END IF;
    END LOOP;

    -- Audit automatically generated line total separately.
    IF v_old.line_total IS DISTINCT FROM v_new.line_total THEN
        INSERT INTO sales.order_audit_log (
            order_id,
            action_type,
            field_name,
            old_value,
            new_value,
            change_reason,
            changed_by,
            changed_at,
            modification_id
        )
        VALUES (
            v_old.order_id,
            'Updated',
            'order_item_id=' || p_order_item_id || '.line_total',
            v_old.line_total::TEXT,
            v_new.line_total::TEXT,
            'Automatically recalculated following approved order item modification: '
                || p_change_reason,
            p_changed_by,
            CURRENT_TIMESTAMP,
            p_modification_id
        );
    END IF;

    RAISE NOTICE
        'Order item % updated under approved request %.',
        p_order_item_id,
        p_modification_id;
END;
$$;
