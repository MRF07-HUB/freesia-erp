CREATE FUNCTION finance.protect_period_control_review_decision() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    IF OLD.review_status IN ('Approved', 'Rejected') THEN

        IF NEW.review_status IS DISTINCT FROM OLD.review_status
           OR NEW.reviewed_by IS DISTINCT FROM OLD.reviewed_by
           OR NEW.reviewed_at IS DISTINCT FROM OLD.reviewed_at
           OR NEW.review_notes IS DISTINCT FROM OLD.review_notes
        THEN
            RAISE EXCEPTION
                'Finalized control review decisions and review evidence cannot be changed directly.';
        END IF;

    END IF;

    RETURN NEW;
END;
$$;

