 CREATE FUNCTION finance.validate_supplier_payment_approval() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    IF NEW.approval_status NOT IN (
        'Approved',
        'Rejected',
        'Returned for Revision'
    ) THEN
        RAISE EXCEPTION
            'Invalid payment approval decision.';
    END IF;

    IF NEW.action_by IS NULL THEN
        RAISE EXCEPTION
            'An approving officer must be recorded.';
    END IF;

    IF NEW.action_date IS NULL THEN
        RAISE EXCEPTION
            'The approval decision date must be recorded.';
    END IF;

    IF TG_OP = 'UPDATE'
       AND OLD.approval_status IS DISTINCT FROM NEW.approval_status
    THEN
        RAISE EXCEPTION
            'An existing approval decision cannot be overwritten. Record a new authorization decision instead.';
    END IF;

    RETURN NEW;
END;
$$;