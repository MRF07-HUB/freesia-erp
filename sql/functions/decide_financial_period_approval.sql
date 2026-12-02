CREATE FUNCTION finance.decide_financial_period_approval(p_period_approval_id integer, p_approved_by integer, p_decision character varying, p_decision_notes text) RETURNS void
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_period_closure_id INTEGER;
    v_approval_stage VARCHAR(30);
    v_approval_status VARCHAR(20);
    v_prepared_by INTEGER;
    v_employee_status VARCHAR(20);
BEGIN
    SELECT
        pa.period_closure_id,
        pa.approval_stage,
        pa.approval_status,
        fpc.prepared_by
    INTO
        v_period_closure_id,
        v_approval_stage,
        v_approval_status,
        v_prepared_by
    FROM finance.financial_period_approvals pa
    JOIN finance.financial_period_closures fpc
        ON fpc.period_closure_id = pa.period_closure_id
    WHERE pa.period_approval_id = p_period_approval_id
    FOR UPDATE OF pa, fpc;

    IF NOT FOUND THEN
        RAISE EXCEPTION
            'Financial period approval record not found.';
    END IF;

    IF v_approval_status <> 'Pending' THEN
        RAISE EXCEPTION
            'Only pending approval requests can receive a decision.';
    END IF;

    IF p_decision NOT IN ('Approved', 'Rejected') THEN
        RAISE EXCEPTION
            'Decision must be Approved or Rejected.';
    END IF;

    IF p_decision_notes IS NULL
       OR BTRIM(p_decision_notes) = ''
    THEN
        RAISE EXCEPTION
            'Decision notes are required.';
    END IF;

    IF p_approved_by = v_prepared_by THEN
        RAISE EXCEPTION
            'Period preparer cannot approve their own financial period.';
    END IF;

    SELECT employment_status
    INTO v_employee_status
    FROM core.employees
    WHERE employee_id = p_approved_by;

    IF v_employee_status IS DISTINCT FROM 'Active' THEN
        RAISE EXCEPTION
            'Approver must be an active employee.';
    END IF;

    UPDATE finance.financial_period_approvals
    SET
        approval_status = p_decision,
        approved_by = p_approved_by,
        decided_at = CURRENT_TIMESTAMP,
        approval_notes = approval_notes
            || E'\nDecision notes: '
            || BTRIM(p_decision_notes)
    WHERE period_approval_id = p_period_approval_id;

END;
$$;
