CREATE FUNCTION finance.verify_customer_payment(p_payment_id integer, p_verified_by integer, p_verification_note text) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'finance', 'core'
    AS $$
DECLARE
    v_payment finance.customer_payments%ROWTYPE;
BEGIN
    IF NULLIF(BTRIM(p_verification_note), '') IS NULL THEN
        RAISE EXCEPTION
            'A verification reason is required.';
    END IF;

    SELECT *
    INTO v_payment
    FROM finance.customer_payments
    WHERE payment_id = p_payment_id
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Payment ID % does not exist.', p_payment_id;
    END IF;

    IF v_payment.payment_status <> 'Pending' THEN
        RAISE EXCEPTION 'Only Pending payments can be verified.';
    END IF;

    IF v_payment.recorded_by = p_verified_by THEN
        RAISE EXCEPTION
            'The payment recorder cannot verify their own payment.';
    END IF;

    IF NOT EXISTS (
        SELECT 1
        FROM core.employees
        WHERE employee_id = p_verified_by
          AND employment_status = 'Active'
    ) THEN
        RAISE EXCEPTION 'Verifier must be an active employee.';
    END IF;

    PERFORM set_config(
        'freesia.employee_id',
        p_verified_by::TEXT,
        TRUE
    );

    PERFORM set_config(
        'freesia.payment_verification',
        'authorized',
        TRUE
    );

    UPDATE finance.customer_payments
    SET
        payment_status = 'Verified',
        verified_by = p_verified_by,
        verification_date = CURRENT_TIMESTAMP,
        payment_notes = BTRIM(p_verification_note)
    WHERE payment_id = p_payment_id;

    PERFORM set_config(
        'freesia.payment_verification',
        'unauthorized',
        TRUE
    );
END;
$$;

