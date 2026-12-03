CREATE FUNCTION finance.validate_financial_period_approval_sequence() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    IF NEW.approval_status = 'Approved' THEN

        IF NEW.approval_stage = 'Management Approval'
           AND NOT EXISTS (
               SELECT 1
               FROM finance.financial_period_approvals
               WHERE period_closure_id = NEW.period_closure_id
                 AND approval_stage = 'Financial Review'
                 AND approval_status = 'Approved'
           )
        THEN
            RAISE EXCEPTION
                'Management Approval requires an approved Financial Review.';
        END IF;

        IF NEW.approval_stage = 'Final Closure'
           AND NOT EXISTS (
               SELECT 1
               FROM finance.financial_period_approvals
               WHERE period_closure_id = NEW.period_closure_id
                 AND approval_stage = 'Management Approval'
                 AND approval_status = 'Approved'
           )
        THEN
            RAISE EXCEPTION
                'Final Closure requires an approved Management Approval.';
        END IF;

    END IF;

    RETURN NEW;
END;
$$;