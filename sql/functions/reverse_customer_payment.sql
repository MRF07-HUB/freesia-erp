CREATE FUNCTION finance.reverse_customer_payment(p_payment_id integer, p_reversed_by integer, p_reversal_reason text) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'finance', 'core', 'sales'
    AS $$
DECLARE
    v_payment finance.customer_payments%ROWTYPE;
    v_invoice finance.customer_invoices%ROWTYPE;
    v_order_status VARCHAR(50);
    v_remaining_verified_amount NUMERIC(12,2);
BEGIN
    IF NULLIF(BTRIM(p_reversal_reason), '') IS NULL THEN
        RAISE EXCEPTION 'A payment reversal reason is required.';
    END IF;

    SELECT *
    INTO v_payment
    FROM finance.customer_payments
    WHERE payment_id = p_payment_id
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Payment ID % does not exist.', p_payment_id;
    END IF;

    IF v_payment.payment_status <> 'Verified' THEN
        RAISE EXCEPTION 'Only verified payments can be reversed.';
    END IF;

    IF NOT EXISTS (
        SELECT 1
        FROM core.employees
        WHERE employee_id = p_reversed_by
          AND employment_status = 'Active'
    ) THEN
        RAISE EXCEPTION 'The reversing employee must be active.';
    END IF;

    SELECT *
    INTO v_invoice
    FROM finance.customer_invoices
    WHERE invoice_id = v_payment.invoice_id;

    SELECT order_status
    INTO v_order_status
    FROM sales.customer_orders
    WHERE order_id = v_invoice.order_id;

    IF v_order_status IN (
        'Ready for Production',
        'In Production',
        'Completed'
    ) THEN

        SELECT COALESCE(SUM(p.payment_amount), 0)
        INTO v_remaining_verified_amount
        FROM finance.customer_payments p
        JOIN core.employees e
          ON e.employee_id = p.verified_by
        WHERE p.invoice_id = v_payment.invoice_id
          AND p.payment_id <> p_payment_id
          AND p.payment_status = 'Verified'
          AND p.verified_by <> p.recorded_by
          AND p.verification_date IS NOT NULL
          AND e.employment_status = 'Active'
          AND p.currency_code = v_invoice.currency_code;

        IF v_remaining_verified_amount < v_invoice.invoice_amount THEN
            RAISE EXCEPTION
                'Reversal rejected: it would leave invoice % underpaid after production release.',
                v_invoice.invoice_reference;
        END IF;
    END IF;

    PERFORM set_config(
        'freesia.employee_id',
        p_reversed_by::TEXT,
        TRUE
    );

    PERFORM set_config(
        'freesia.payment_verification',
        'authorized',
        TRUE
    );

    UPDATE finance.customer_payments
    SET payment_status = 'Reversed',
        payment_notes = BTRIM(p_reversal_reason)
    WHERE payment_id = p_payment_id;

    PERFORM set_config(
        'freesia.payment_verification',
        'unauthorized',
        TRUE
    );
END;
$$;