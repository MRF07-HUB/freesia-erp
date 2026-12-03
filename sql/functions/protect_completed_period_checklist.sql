CREATE FUNCTION finance.protect_completed_period_checklist() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    IF OLD.completion_status = 'Completed' THEN
        IF NEW.completion_status <> OLD.completion_status
           OR NEW.completed_by IS DISTINCT FROM OLD.completed_by
           OR NEW.completion_notes IS DISTINCT FROM OLD.completion_notes
           OR NEW.evidence_reference IS DISTINCT FROM OLD.evidence_reference
           OR NEW.completed_at IS DISTINCT FROM OLD.completed_at
        THEN
            RAISE EXCEPTION
                'Completed financial period controls cannot be modified directly. Use an authorized correction process.';
        END IF;
    END IF;

    RETURN NEW;
END;
$$;