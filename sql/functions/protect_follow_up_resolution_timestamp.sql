CREATE FUNCTION finance.protect_follow_up_resolution_timestamp() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    IF OLD.follow_up_status IN ('Resolved', 'Closed')
       AND NEW.follow_up_status IN ('Resolved', 'Closed')
       AND NEW.resolved_at IS DISTINCT FROM OLD.resolved_at THEN

        RAISE EXCEPTION
            'The resolution timestamp cannot be changed after resolution. Reopen the follow-up through an authorized workflow first.';
    END IF;

    RETURN NEW;
END;
$$;

