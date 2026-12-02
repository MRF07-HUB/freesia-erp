CREATE FUNCTION finance.process_approved_supplier_payment_reversal() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_payment_id INTEGER;
    v_payment_status VARCHAR(20);
BEGIN
    SELECT
        sp.supplier_payment_id,
        sp.payment_status
    INTO
        v_payment_id,
        v_payment_status
    FROM finance.supplier_payment_reversals spr
    JOIN finance.supplier_payments sp
        ON sp.supplier_payment_id = spr.supplier_payment_id
    WHERE spr.reversal_id = NEW.reversal_id
    FOR UPDATE OF sp;

    IF NOT FOUND THEN
        RAISE EXCEPTION
            'Reversal request or original payment not found.';
    END IF;

    IF NEW.approval_status = 'Approved' THEN

        IF v_payment_status <> 'Paid' THEN
            RAISE EXCEPTION
                'Only currently paid transactions can be reversed.';
        END IF;

        UPDATE finance.supplier_payments
        SET payment_status = 'Reversed'
        WHERE supplier_payment_id = v_payment_id;

    END IF;

    RETURN NEW;
END;
$$;
