CREATE FUNCTION inventory.validate_quality_release_approval() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_release_submitted_by INTEGER;
    v_reviewer_job_title VARCHAR(100);
    v_reviewer_status VARCHAR(30);
BEGIN
    IF TG_OP = 'UPDATE' THEN
        IF OLD.reference_type = 'Quality Release'
           AND (
               NEW.reference_type IS DISTINCT FROM OLD.reference_type
               OR NEW.reference_id IS DISTINCT FROM OLD.reference_id
               OR NEW.submitted_by IS DISTINCT FROM OLD.submitted_by
           ) THEN
            RAISE EXCEPTION
                'Quality release approval reference and submitter cannot be changed.';
        END IF;
    END IF;

    IF NEW.reference_type <> 'Quality Release' THEN
        RETURN NEW;
    END IF;

    SELECT submitted_by
    INTO v_release_submitted_by
    FROM inventory.quality_releases
    WHERE quality_release_id = NEW.reference_id
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION
            'Quality release request % does not exist.',
            NEW.reference_id;
    END IF;

    IF NEW.submitted_by <> v_release_submitted_by THEN
        RAISE EXCEPTION
            'Approval submitter must match the quality release requester.';
    END IF;

    IF NEW.approval_status = 'Pending' THEN
        IF NEW.reviewed_by IS NOT NULL THEN
            RAISE EXCEPTION
                'Pending approvals cannot have a reviewer.';
        END IF;

        NEW.decision_date := NULL;
        RETURN NEW;
    END IF;

    IF NEW.reviewed_by IS NULL THEN
        RAISE EXCEPTION
            'A reviewer is required to make an approval decision.';
    END IF;

    IF NEW.reviewed_by = NEW.submitted_by THEN
        RAISE EXCEPTION
            'The requester cannot review their own request.';
    END IF;

    SELECT job_title, employment_status
    INTO v_reviewer_job_title, v_reviewer_status
    FROM core.employees
    WHERE employee_id = NEW.reviewed_by;

    IF v_reviewer_job_title <> 'Quality Control Manager'
       OR v_reviewer_status <> 'Active' THEN
        RAISE EXCEPTION
            'Only an active Quality Control Manager can review a quality release.';
    END IF;

    IF NEW.decision_date IS NULL THEN
        NEW.decision_date := CURRENT_TIMESTAMP;
    END IF;

    RETURN NEW;
END;
$$;
