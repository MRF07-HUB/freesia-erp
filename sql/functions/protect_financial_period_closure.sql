CREATE FUNCTION finance.protect_financial_period_closure() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    IF NEW.closure_status = 'Closed'
       AND OLD.closure_status <> 'Closed'
    THEN
        IF NOT EXISTS (
            SELECT 1
            FROM finance.financial_period_approvals
            WHERE period_closure_id = NEW.period_closure_id
              AND approval_stage = 'Final Closure'
              AND approval_status = 'Approved'
        ) THEN
            RAISE EXCEPTION
                'Financial period closure requires approved Final Closure authorization.';
        END IF;

        NEW.closed_at := CURRENT_TIMESTAMP;
    END IF;

    IF OLD.closure_status = 'Closed'
       AND NEW.closure_status <> 'Closed'
    THEN
        RAISE EXCEPTION
            'Closed financial periods cannot be reopened directly. Use the authorized reopening process.';
    END IF;

    RETURN NEW;
END;
$$;