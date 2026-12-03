CREATE FUNCTION finance.protect_customer_payment_verification() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    -- Protect payment identity and financial details.
    IF ROW(
        NEW.payment_reference,
        NEW.invoice_id,
        NEW.customer_id,
        NEW.payment_amount,
        NEW.currency_code,
        NEW.payment_method,
        NEW.recorded_by
    ) IS DISTINCT FROM ROW(
        OLD.payment_reference,
        OLD.invoice_id,
        OLD.customer_id,
        OLD.payment_amount,
        OLD.currency_code,
        OLD.payment_method,
        OLD.recorded_by
    ) THEN

        RAISE EXCEPTION
            'Payment financial details are protected and cannot be directly modified.';
    END IF;

    -- Preserve controlled payment-status workflows.
    IF (
        NEW.payment_status IS DISTINCT FROM OLD.payment_status
        OR NEW.verified_by IS DISTINCT FROM OLD.verified_by
        OR NEW.verification_date IS DISTINCT FROM OLD.verification_date
    ) THEN

        IF current_setting(
            'freesia.payment_verification',
            TRUE
        ) IS DISTINCT FROM 'authorized' THEN

            RAISE EXCEPTION
                'Payment verification fields must be changed through the controlled payment workflow.';
        END IF;
    END IF;

    RETURN NEW;
END;
$$;