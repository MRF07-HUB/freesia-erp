CREATE PROCEDURE finance.reopen_financial_period_follow_up(IN p_follow_up_reference character varying, IN p_employee_id integer, IN p_reopening_reason text)
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_follow_up_id INTEGER;
    v_current_status VARCHAR(20);
BEGIN
    IF NULLIF(TRIM(p_reopening_reason), '') IS NULL THEN
        RAISE EXCEPTION 'Reopening reason is required.';
    END IF;

    IF NOT EXISTS (
        SELECT 1
        FROM core.employees
        WHERE employee_id = p_employee_id
          AND employment_status = 'Active'
    ) THEN
        RAISE EXCEPTION 'Employee is not active or does not exist.';
    END IF;

    SELECT follow_up_id, follow_up_status
    INTO v_follow_up_id, v_current_status
    FROM finance.financial_period_follow_ups
    WHERE follow_up_reference = p_follow_up_reference
    FOR UPDATE;

    IF v_follow_up_id IS NULL THEN
        RAISE EXCEPTION 'Follow-up reference % does not exist.',
            p_follow_up_reference;
    END IF;

    IF v_current_status NOT IN ('Resolved', 'Closed') THEN
        RAISE EXCEPTION
            'Only Resolved or Closed follow-ups can be reopened. Current status: %',
            v_current_status;
    END IF;

    PERFORM set_config(
        'freesia.employee_id',
        p_employee_id::TEXT,
        TRUE
    );

    UPDATE finance.financial_period_follow_ups
    SET follow_up_status = 'In Progress',
        reopening_reason = p_reopening_reason
    WHERE follow_up_id = v_follow_up_id;

END;
$$;