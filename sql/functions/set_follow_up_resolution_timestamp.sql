CREATE FUNCTION finance.set_follow_up_resolution_timestamp() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    IF NEW.follow_up_status IN ('Resolved', 'Closed')
       AND OLD.follow_up_status NOT IN ('Resolved', 'Closed') THEN

        NEW.resolved_at := CURRENT_TIMESTAMP;

    END IF;

    RETURN NEW;
END;
$$;
