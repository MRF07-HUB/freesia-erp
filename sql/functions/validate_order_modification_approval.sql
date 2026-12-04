CREATE FUNCTION sales.validate_order_modification_approval() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_field TEXT;
    v_allowed_fields TEXT[] := ARRAY[
        'meal_id',
        'quantity',
        'portion_description',
        'unit_price',
        'special_instructions',
        'mapping_id'
    ];
BEGIN
    IF NEW.approval_status = 'Approved' THEN

        IF NEW.approved_fields IS NULL
           OR jsonb_typeof(NEW.approved_fields) <> 'array'
           OR NEW.approved_fields = '[]'::jsonb
        THEN
            RAISE EXCEPTION
                'An approved request must specify its approved fields.';
        END IF;

        FOR v_field IN
            SELECT jsonb_array_elements_text(NEW.approved_fields)
        LOOP
            IF NOT v_field = ANY(v_allowed_fields) THEN
                RAISE EXCEPTION
                    'Field "%" cannot be approved for modification.',
                    v_field;
            END IF;
        END LOOP;

        IF NEW.reviewed_by IS NULL
           OR NEW.reviewed_by = NEW.requested_by_employee
        THEN
            RAISE EXCEPTION
                'An independent reviewer is required.';
        END IF;

        IF NOT EXISTS (
            SELECT 1
            FROM core.employees
            WHERE employee_id = NEW.reviewed_by
              AND employment_status = 'Active'
        ) THEN
            RAISE EXCEPTION
                'The reviewer must be an active employee.';
        END IF;

        IF NEW.review_date IS NULL THEN
            NEW.review_date := CURRENT_TIMESTAMP;
        END IF;
    END IF;

    IF NEW.approval_status = 'Rejected'
       AND NEW.reviewed_by IS NULL
    THEN
        RAISE EXCEPTION
            'A reviewer is required for rejection.';
    END IF;

    IF TG_OP = 'UPDATE' THEN
        IF OLD.approval_status IN ('Approved', 'Rejected', 'Cancelled')
           AND NEW.approval_status <> OLD.approval_status
        THEN
            RAISE EXCEPTION
                'A reviewed or cancelled request cannot be reopened or reclassified.';
        END IF;
    END IF;

    RETURN NEW;
END;
$$;