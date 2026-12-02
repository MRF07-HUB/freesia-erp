CREATE FUNCTION finance.log_customer_payment_status_change() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'finance', 'core'
    AS $$
DECLARE
    v_changed_by INTEGER;
BEGIN
    IF NEW.payment_status IS DISTINCT FROM OLD.payment_status THEN

        v_changed_by :=
            NULLIF(
                current_setting('freesia.employee_id', TRUE),
                ''
            )::INTEGER;

        IF v_changed_by IS NULL THEN
            RAISE EXCEPTION
                'Employee context is required for payment status changes.';
        END IF;

        IF NULLIF(BTRIM(NEW.payment_notes), '') IS NULL THEN
            RAISE EXCEPTION
                'A reason must be recorded before changing payment status.';
        END IF;

        INSERT INTO finance.customer_payment_status_history (
            payment_id,
            previous_status,
            new_status,
            changed_by,
            change_reason
        )
        VALUES (
            NEW.payment_id,
            OLD.payment_status,
            NEW.payment_status,
            v_changed_by,
            NEW.payment_notes
        );

    END IF;

    RETURN NEW;
END;
$$;