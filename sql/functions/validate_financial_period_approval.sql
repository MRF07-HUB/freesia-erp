CREATE FUNCTION finance.validate_financial_period_approval() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_period_status VARCHAR(20);
    v_prepared_by INTEGER;
    v_approver_status VARCHAR(20);
    v_unapproved_controls INTEGER;
    v_authority_count INTEGER;
BEGIN
    SELECT closure_status, prepared_by
    INTO v_period_status, v_prepared_by
    FROM finance.financial_period_closures
    WHERE period_closure_id = NEW.period_closure_id
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Financial period does not exist.';
    END IF;

    IF NEW.approval_status = 'Approved' THEN

        IF NEW.approved_by IS NULL THEN
            RAISE EXCEPTION 'Approver is required for approval.';
        END IF;

        IF NEW.approved_by = v_prepared_by THEN
            RAISE EXCEPTION
                'Period preparer cannot approve their own financial period.';
        END IF;

        SELECT employment_status
        INTO v_approver_status
        FROM core.employees
        WHERE employee_id = NEW.approved_by;

        IF v_approver_status IS DISTINCT FROM 'Active' THEN
            RAISE EXCEPTION 'Approver must be an active employee.';
        END IF;

        SELECT COUNT(*)
        INTO v_authority_count
        FROM finance.approval_authorities
        WHERE employee_id = NEW.approved_by
          AND approval_stage = NEW.approval_stage
          AND is_active = TRUE
          AND authorized_from <= CURRENT_DATE
          AND (
              authorized_until IS NULL
              OR authorized_until >= CURRENT_DATE
          )
          AND (
              period_closure_id IS NULL
              OR period_closure_id = NEW.period_closure_id
          );

        IF v_authority_count = 0 THEN
            RAISE EXCEPTION
                'Employee % has no valid authority for approval stage % and this financial period.',
                NEW.approved_by,
                NEW.approval_stage;
        END IF;

        IF NEW.approval_stage = 'Financial Review'
           AND v_period_status <> 'Under Review'
        THEN
            RAISE EXCEPTION
                'Financial Review requires a period in Under Review status.';
        END IF;

        IF NEW.approval_stage IN ('Management Approval', 'Final Closure')
           AND v_period_status <> 'Approved'
        THEN
            RAISE EXCEPTION
                'Management Approval and Final Closure require an Approved period.';
        END IF;

        IF NEW.approval_stage = 'Final Closure' THEN

            SELECT COUNT(*)
            INTO v_unapproved_controls
            FROM finance.financial_period_reconciliation_checklist
            WHERE period_closure_id = NEW.period_closure_id
              AND is_mandatory = TRUE
              AND (
                  completion_status <> 'Completed'
                  OR review_status <> 'Approved'
              );

            IF v_unapproved_controls > 0 THEN
                RAISE EXCEPTION
                    'Final closure requires all mandatory controls to be completed and independently approved.';
            END IF;

        END IF;
    END IF;

    RETURN NEW;
END;
$$;