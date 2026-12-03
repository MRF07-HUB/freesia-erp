CREATE FUNCTION finance.validate_follow_up_reopening() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    IF OLD.follow_up_status IN ('Resolved', 'Closed')
       AND NEW.follow_up_status IN ('Open', 'In Progress') THEN

        IF NULLIF(TRIM(NEW.reopening_reason), '') IS NULL THEN
            RAISE EXCEPTION
                'A reopening reason is required when reopening a resolved or closed follow-up.';
        END IF;

        NEW.resolved_at := NULL;
    END IF;

    RETURN NEW;
END;
$$;