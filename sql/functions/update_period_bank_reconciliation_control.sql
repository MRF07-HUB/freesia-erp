CREATE FUNCTION finance.update_period_bank_reconciliation_control(p_period_closure_id integer, p_completed_by integer, p_completion_notes text, p_evidence_reference text) RETURNS void
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_bank_result VARCHAR(50);
BEGIN
    SELECT bank_control_result
    INTO v_bank_result
    FROM finance.vw_financial_period_bank_reconciliation
    WHERE period_closure_id = p_period_closure_id;

    IF v_bank_result IS NULL THEN
        RAISE EXCEPTION
            'Bank reconciliation control was not found for this financial period.';
    END IF;

    IF v_bank_result <> 'READY FOR REVIEW' THEN
        RAISE EXCEPTION
            'Bank reconciliation is not ready. Current result: %',
            v_bank_result;
    END IF;

    UPDATE finance.financial_period_reconciliation_checklist
    SET
        completion_status = 'Completed',
        completed_by = p_completed_by,
        completion_notes = p_completion_notes,
        evidence_reference = p_evidence_reference,
        completed_at = CURRENT_TIMESTAMP
    WHERE period_closure_id = p_period_closure_id
      AND control_reference = 'MEC-001'
      AND completion_status IN ('Pending', 'In Progress');

    IF NOT FOUND THEN
        RAISE EXCEPTION
            'Checklist control is missing or is already completed.';
    END IF;
END;
$$;