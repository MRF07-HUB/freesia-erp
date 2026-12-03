CREATE FUNCTION finance.sync_approved_payment_details() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_payment_status VARCHAR(20);
BEGIN
    IF NEW.approval_status = 'Approved' THEN

        -- Lock the payment record
        SELECT payment_status
        INTO v_payment_status
        FROM finance.supplier_payments
        WHERE supplier_payment_id = NEW.supplier_payment_id
        FOR UPDATE;

        IF NOT FOUND THEN
            RAISE EXCEPTION
                'Supplier payment does not exist.';
        END IF;

        -- Prevent adding a new approval after payment completion
        IF TG_OP = 'INSERT' AND v_payment_status = 'Paid' THEN
            RAISE EXCEPTION
                'Cannot create a new approval for an already completed payment.';
        END IF;

        -- Synchronize approval details automatically
        UPDATE finance.supplier_payments
        SET
            approved_by = NEW.action_by,
            approval_date = NEW.action_date
        WHERE supplier_payment_id = NEW.supplier_payment_id;

    END IF;

    RETURN NEW;
END;
$$;