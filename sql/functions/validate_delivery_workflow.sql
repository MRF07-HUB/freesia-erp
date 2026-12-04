CREATE FUNCTION sales.validate_delivery_workflow() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_authorised_active BOOLEAN;
    v_verifier_active BOOLEAN;
BEGIN
    -- New deliveries must begin as Pending.
    IF TG_OP = 'INSERT' THEN
        IF NEW.delivery_status <> 'Pending' THEN
            RAISE EXCEPTION
                'New delivery records must begin with Pending status.';
        END IF;

        IF NEW.verified_by IS NOT NULL
           OR NEW.actual_delivery_date IS NOT NULL THEN
            RAISE EXCEPTION
                'New deliveries cannot contain completed delivery verification.';
        END IF;

        RETURN NEW;
    END IF;

    -- Protect completed and returned delivery records.
    IF OLD.delivery_status IN ('Delivered', 'Returned') THEN
        IF ROW(
            NEW.order_id,
            NEW.carrier_name,
            NEW.carrier_reference,
            NEW.dispatch_date,
            NEW.expected_delivery_date,
            NEW.actual_delivery_date,
            NEW.delivery_status,
            NEW.authorised_by,
            NEW.verified_by,
            NEW.carrier_confirmation,
            NEW.customer_confirmation,
            NEW.delivery_notes
        ) IS DISTINCT FROM ROW(
            OLD.order_id,
            OLD.carrier_name,
            OLD.carrier_reference,
            OLD.dispatch_date,
            OLD.expected_delivery_date,
            OLD.actual_delivery_date,
            OLD.delivery_status,
            OLD.authorised_by,
            OLD.verified_by,
            OLD.carrier_confirmation,
            OLD.customer_confirmation,
            OLD.delivery_notes
        ) THEN
            RAISE EXCEPTION
                'Completed delivery records cannot be operationally modified.';
        END IF;

        RETURN NEW;
    END IF;

    -- Dispatch authorisation cannot be changed once assigned.
    IF OLD.authorised_by IS NOT NULL
       AND NEW.authorised_by IS DISTINCT FROM OLD.authorised_by THEN
        RAISE EXCEPTION
            'Dispatch authorisation cannot be changed once assigned.';
    END IF;

    -- Verification cannot be assigned before delivery completion.
    IF NEW.verified_by IS DISTINCT FROM OLD.verified_by
       AND NEW.delivery_status <> 'Delivered' THEN
        RAISE EXCEPTION
            'Delivery verification can only be assigned when delivery is completed.';
    END IF;

    -- Enforce permitted status transitions.
    IF NEW.delivery_status IS DISTINCT FROM OLD.delivery_status THEN
        IF NOT (
            (OLD.delivery_status = 'Pending'
                AND NEW.delivery_status IN ('Ready for Dispatch', 'Failed'))
            OR
            (OLD.delivery_status = 'Ready for Dispatch'
                AND NEW.delivery_status IN ('Dispatched', 'Failed'))
            OR
            (OLD.delivery_status = 'Dispatched'
                AND NEW.delivery_status IN ('In Transit', 'Delivered', 'Failed'))
            OR
            (OLD.delivery_status = 'In Transit'
                AND NEW.delivery_status IN ('Delivered', 'Failed'))
            OR
            (OLD.delivery_status = 'Failed'
                AND NEW.delivery_status IN ('Redelivery Required', 'Returned'))
            OR
            (OLD.delivery_status = 'Redelivery Required'
                AND NEW.delivery_status IN ('Ready for Dispatch', 'Returned'))
        ) THEN
            RAISE EXCEPTION
                'Invalid delivery status transition: % to %.',
                OLD.delivery_status,
                NEW.delivery_status;
        END IF;
    END IF;

    -- All dispatch and subsequent delivery stages require
    -- an active authoriser.
    IF NEW.delivery_status IN (
        'Ready for Dispatch',
        'Dispatched',
        'In Transit',
        'Delivered'
    ) THEN
        SELECT EXISTS (
            SELECT 1
            FROM core.employees
            WHERE employee_id = NEW.authorised_by
              AND employment_status = 'Active'
        )
        INTO v_authorised_active;

        IF NOT v_authorised_active THEN
            RAISE EXCEPTION
                'An active employee must authorise dispatch.';
        END IF;
    END IF;

    -- Dispatch must have a timestamp.
    IF NEW.delivery_status IN (
        'Dispatched',
        'In Transit',
        'Delivered'
    ) AND NEW.dispatch_date IS NULL THEN
        RAISE EXCEPTION
            'A dispatch timestamp is required for this delivery status.';
    END IF;

    -- Validate completed delivery.
    IF NEW.delivery_status = 'Delivered' THEN

        IF NEW.carrier_confirmation IS DISTINCT FROM TRUE
           OR NEW.customer_confirmation IS DISTINCT FROM TRUE
           OR NEW.actual_delivery_date IS NULL
           OR NEW.verified_by IS NULL THEN
            RAISE EXCEPTION
                'Delivery requires both confirmations, an actual delivery date and an independent verifier.';
        END IF;

        IF NEW.verified_by = NEW.authorised_by THEN
            RAISE EXCEPTION
                'The delivery verifier must be different from the dispatch authoriser.';
        END IF;

        SELECT EXISTS (
            SELECT 1
            FROM core.employees
            WHERE employee_id = NEW.verified_by
              AND employment_status = 'Active'
        )
        INTO v_verifier_active;

        IF NOT v_verifier_active THEN
            RAISE EXCEPTION
                'The delivery verifier must be an active employee.';
        END IF;
    END IF;

    RETURN NEW;
END;
$$;
