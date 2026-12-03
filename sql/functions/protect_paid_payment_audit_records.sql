CREATE FUNCTION finance.protect_paid_payment_audit_records() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_payment_id INTEGER;
    v_payment_status VARCHAR(20);
BEGIN
    IF TG_OP = 'DELETE' THEN
        v_payment_id := OLD.supplier_payment_id;
    ELSE
        v_payment_id := OLD.supplier_payment_id;
    END IF;

    SELECT payment_status
    INTO v_payment_status
    FROM finance.supplier_payments
    WHERE supplier_payment_id = v_payment_id;

    IF v_payment_status IN ('Paid', 'Reversed') THEN
        RAISE EXCEPTION
            'Payment approval and evidence records are protected for Paid and Reversed transactions.';
    END IF;

    IF TG_OP = 'DELETE' THEN
        RETURN OLD;
    END IF;

    RETURN NEW;
END;
$$;