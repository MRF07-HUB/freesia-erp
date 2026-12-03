CREATE FUNCTION finance.review_period_reconciliation_control(p_checklist_id integer, p_reviewed_by integer, p_review_decision character varying, p_review_notes text) RETURNS void
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_completed_by INTEGER;
    v_status VARCHAR(20);
    v_reviewer_status VARCHAR(20);
    v_existing_review_status VARCHAR(20);
BEGIN
    SELECT
        completed_by,
        completion_status,
        review_status
    INTO
        v_completed_by,
        v_status,
        v_existing_review_status
    FROM finance.financial_period_reconciliation_checklist
    WHERE checklist_id = p_checklist_id
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION
            'Checklist control % does not exist.',
            p_checklist_id;
    END IF;

    IF v_status <> 'Completed' THEN
        RAISE EXCEPTION
            'Only completed controls can be reviewed.';
    END IF;

    IF v_existing_review_status <> 'Pending' THEN
        RAISE EXCEPTION
            'This control already has a review decision.';
    END IF;

    IF v_completed_by = p_reviewed_by THEN
        RAISE EXCEPTION
            'Reviewer must be different from the control completer.';
    END IF;

    IF p_review_decision NOT IN ('Approved', 'Rejected') THEN
        RAISE EXCEPTION
            'Review decision must be Approved or Rejected.';
    END IF;

    IF p_review_notes IS NULL
       OR BTRIM(p_review_notes) = ''
    THEN
        RAISE EXCEPTION
            'Review notes are required.';
    END IF;

    SELECT employment_status
    INTO v_reviewer_status
    FROM core.employees
    WHERE employee_id = p_reviewed_by;

    IF v_reviewer_status IS DISTINCT FROM 'Active' THEN
        RAISE EXCEPTION
            'Reviewer must be an active employee.';
    END IF;

    UPDATE finance.financial_period_reconciliation_checklist
    SET
        reviewed_by = p_reviewed_by,
        reviewed_at = CURRENT_TIMESTAMP,
        review_status = p_review_decision,
        review_notes = BTRIM(p_review_notes)
    WHERE checklist_id = p_checklist_id;

END;
$$;
