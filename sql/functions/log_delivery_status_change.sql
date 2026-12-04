CREATE FUNCTION sales.log_delivery_status_change() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_changed_by INTEGER;
BEGIN
    IF NEW.delivery_status IS DISTINCT FROM OLD.delivery_status THEN

        v_changed_by :=
            NULLIF(current_setting('freesia.employee_id', TRUE), '')::INTEGER;

        IF v_changed_by IS NULL THEN
            RAISE EXCEPTION
                'An employee identity is required to record a delivery status change.';
        END IF;

        IF NEW.delivery_notes IS NULL
           OR LENGTH(TRIM(NEW.delivery_notes)) = 0 THEN
            RAISE EXCEPTION
                'A reason must be provided for every delivery status change.';
        END IF;

        INSERT INTO sales.delivery_status_history (
            delivery_id,
            previous_status,
            new_status,
            status_reason,
            changed_by
        )
        VALUES (
            NEW.delivery_id,
            OLD.delivery_status,
            NEW.delivery_status,
            NEW.delivery_notes,
            v_changed_by
        );
    END IF;

    RETURN NEW;
END;
$$;
