CREATE FUNCTION finance.validate_supplier_payment_reversal() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_payment_status VARCHAR(20);
BEGIN
    SELECT payment_status
    INTO v_payment_status
    FROM finance.supplier_payments
    WHERE supplier_payment_id = NEW.supplier_payment_id
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION
            'Supplier payment does not exist.';
    END IF;

    IF v_payment_status <> 'Paid' THEN
        RAISE EXCEPTION
            'Only completed payments can be reversed. Current status: %.',
            v_payment_status;
    END IF;

    IF NEW.reversal_reason IS NULL
       OR NEW.reversal_reason = '' THEN
        RAISE EXCEPTION
            'A reversal reason is required.';
    END IF;

    IF NEW.recorded_by IS NULL THEN
        RAISE EXCEPTION
            'The employee recording the reversal is required.';
    END IF;

    RETURN NEW;
END;
$$;
