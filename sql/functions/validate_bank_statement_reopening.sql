CREATE FUNCTION finance.validate_bank_statement_reopening() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_closure_status VARCHAR(20);
    v_employee_status VARCHAR(50);
BEGIN
    SELECT closure_status
    INTO v_closure_status
    FROM finance.bank_statement_closures
    WHERE statement_reference = NEW.statement_reference
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION
            'Bank statement closure record not found.';
    END IF;

    IF TG_OP = 'INSERT' THEN

        IF v_closure_status <> 'Closed' THEN
            RAISE EXCEPTION
                'Only closed statements can be reopened.';
        END IF;

        IF NEW.reopening_reason IS NULL
           OR LENGTH(TRIM(NEW.reopening_reason)) < 15 THEN
            RAISE EXCEPTION
                'A meaningful reopening reason of at least 15 characters is required.';
        END IF;

        SELECT employment_status
        INTO v_employee_status
        FROM core.employees
        WHERE employee_id = NEW.requested_by;

        IF NOT FOUND OR v_employee_status <> 'Active' THEN
            RAISE EXCEPTION
                'Only active employees can request statement reopening.';
        END IF;

        IF EXISTS (
            SELECT 1
            FROM finance.bank_statement_reopenings br
            WHERE br.statement_reference = NEW.statement_reference
              AND br.approval_status = 'Pending'
        ) THEN
            RAISE EXCEPTION
                'A pending reopening request already exists.';
        END IF;

        NEW.approval_status := 'Pending';
        NEW.approved_by := NULL;
        NEW.approved_at := NULL;

    ELSIF TG_OP = 'UPDATE' THEN

        IF OLD.approval_status <> 'Pending' THEN
            RAISE EXCEPTION
                'Only pending reopening requests can be decided.';
        END IF;

        IF NEW.approval_status NOT IN ('Approved', 'Rejected') THEN
            RAISE EXCEPTION
                'Invalid reopening decision.';
        END IF;

        IF NEW.approved_by IS NULL
           OR NEW.approved_by = OLD.requested_by THEN
            RAISE EXCEPTION
                'The requester cannot approve their own request.';
        END IF;

        SELECT employment_status
        INTO v_employee_status
        FROM core.employees
        WHERE employee_id = NEW.approved_by;

        IF NOT FOUND OR v_employee_status <> 'Active' THEN
            RAISE EXCEPTION
                'Only active employees can approve or reject reopening requests.';
        END IF;

        IF NEW.approval_notes IS NULL
           OR LENGTH(TRIM(NEW.approval_notes)) = 0 THEN
            RAISE EXCEPTION
                'Approval or rejection notes are required.';
        END IF;

        NEW.statement_reference := OLD.statement_reference;
        NEW.reopening_reason := OLD.reopening_reason;
        NEW.requested_by := OLD.requested_by;
        NEW.requested_at := OLD.requested_at;
        NEW.approved_at := CURRENT_TIMESTAMP;

    END IF;

    RETURN NEW;
END;
$$;