CREATE FUNCTION finance.submit_financial_period_for_review(p_period_closure_id integer, p_submitted_by integer, p_submission_notes text) RETURNS void
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_period_status VARCHAR(20);
    v_prepared_by INTEGER;
    v_employee_status VARCHAR(20);
    v_incomplete_controls INTEGER;
BEGIN
    SELECT
        closure_status,
        prepared_by
    INTO
        v_period_status,
        v_prepared_by
    FROM finance.financial_period_closures
    WHERE period_closure_id = p_period_closure_id
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION
            'Financial period does not exist.';
    END IF;

    IF v_period_status <> 'Draft' THEN
        RAISE EXCEPTION
            'Only Draft financial periods can be submitted.';
    END IF;

    IF p_submitted_by = v_prepared_by THEN
        RAISE EXCEPTION
            'The preparer cannot submit their own period for independent review.';
    END IF;

    IF p_submission_notes IS NULL
       OR BTRIM(p_submission_notes) = ''
    THEN
        RAISE EXCEPTION
            'Submission notes are required.';
    END IF;

    SELECT employment_status
    INTO v_employee_status
    FROM core.employees
    WHERE employee_id = p_submitted_by;

    IF v_employee_status IS DISTINCT FROM 'Active' THEN
        RAISE EXCEPTION
            'Submission officer must be an active employee.';
    END IF;

    SELECT COUNT(*)
    INTO v_incomplete_controls
    FROM finance.financial_period_reconciliation_checklist
    WHERE period_closure_id = p_period_closure_id
      AND is_mandatory = TRUE
      AND (
          completion_status <> 'Completed'
          OR review_status <> 'Approved'
      );

    IF v_incomplete_controls > 0 THEN
        RAISE EXCEPTION
            'Period submission blocked. % mandatory controls remain incomplete or unapproved.',
            v_incomplete_controls;
    END IF;

    UPDATE finance.financial_period_closures
    SET
        closure_status = 'Under Review',
        submitted_at = CURRENT_TIMESTAMP,
        closure_notes = COALESCE(closure_notes, '')
            || E'\nSubmission notes: '
            || BTRIM(p_submission_notes)
    WHERE period_closure_id = p_period_closure_id;

END;
$$;