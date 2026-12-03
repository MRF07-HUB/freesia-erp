CREATE FUNCTION finance.validate_bank_transaction_correction() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_closure_status VARCHAR(20);
    v_employee_status VARCHAR(50);
    v_reference VARCHAR(100);
    v_date DATE;
    v_amount NUMERIC(14,2);
    v_description TEXT;
BEGIN
    SELECT
        bsc.closure_status,
        bst.transaction_reference,
        bst.transaction_date,
        bst.transaction_amount,
        bst.transaction_description
    INTO
        v_closure_status,
        v_reference,
        v_date,
        v_amount,
        v_description
    FROM finance.bank_statement_transactions bst
    JOIN finance.bank_statement_closures bsc
      ON bsc.statement_reference = bst.statement_reference
     AND bsc.bank_account_reference = bst.bank_account_reference
    WHERE bst.bank_transaction_id = NEW.bank_transaction_id
    FOR UPDATE OF bsc;

    IF NOT FOUND OR v_closure_status <> 'Reopened' THEN
        RAISE EXCEPTION
            'Corrections require a formally reopened bank statement.';
    END IF;

    IF TG_OP = 'INSERT' THEN

        SELECT employment_status
        INTO v_employee_status
        FROM core.employees
        WHERE employee_id = NEW.requested_by;

        IF NOT FOUND OR v_employee_status <> 'Active' THEN
            RAISE EXCEPTION
                'Only active employees can request bank transaction corrections.';
        END IF;

        NEW.original_transaction_reference := v_reference;
        NEW.original_transaction_date := v_date;
        NEW.original_transaction_amount := v_amount;
        NEW.original_transaction_description := v_description;

        IF NEW.proposed_transaction_reference IS NOT DISTINCT FROM v_reference
           AND NEW.proposed_transaction_date IS NOT DISTINCT FROM v_date
           AND NEW.proposed_transaction_amount IS NOT DISTINCT FROM v_amount
           AND NEW.proposed_transaction_description IS NOT DISTINCT FROM v_description
        THEN
            RAISE EXCEPTION
                'A correction request must propose at least one actual change.';
        END IF;

        NEW.approval_status := 'Pending';
        NEW.approved_by := NULL;
        NEW.approved_at := NULL;

    ELSIF TG_OP = 'UPDATE' THEN

        IF OLD.approval_status <> 'Pending' THEN
            RAISE EXCEPTION
                'Only pending correction requests can be decided.';
        END IF;

        IF NEW.approval_status NOT IN ('Approved', 'Rejected') THEN
            RAISE EXCEPTION
                'A correction must be approved or rejected.';
        END IF;

        IF NEW.approved_by IS NULL
           OR NEW.approved_by = OLD.requested_by THEN
            RAISE EXCEPTION
                'The requester cannot approve their own correction.';
        END IF;

        SELECT employment_status
        INTO v_employee_status
        FROM core.employees
        WHERE employee_id = NEW.approved_by;

        IF NOT FOUND OR v_employee_status <> 'Active' THEN
            RAISE EXCEPTION
                'Only active employees can approve or reject bank corrections.';
        END IF;

        IF NEW.approval_notes IS NULL
           OR LENGTH(TRIM(NEW.approval_notes)) = 0 THEN
            RAISE EXCEPTION
                'Approval or rejection notes are required for audit purposes.';
        END IF;

        NEW.bank_transaction_id := OLD.bank_transaction_id;
        NEW.correction_reference := OLD.correction_reference;
        NEW.correction_reason := OLD.correction_reason;

        NEW.original_transaction_reference := OLD.original_transaction_reference;
        NEW.proposed_transaction_reference := OLD.proposed_transaction_reference;

        NEW.original_transaction_date := OLD.original_transaction_date;
        NEW.proposed_transaction_date := OLD.proposed_transaction_date;

        NEW.original_transaction_amount := OLD.original_transaction_amount;
        NEW.proposed_transaction_amount := OLD.proposed_transaction_amount;

        NEW.original_transaction_description := OLD.original_transaction_description;
        NEW.proposed_transaction_description := OLD.proposed_transaction_description;

        NEW.requested_by := OLD.requested_by;
        NEW.requested_at := OLD.requested_at;
        NEW.approved_at := CURRENT_TIMESTAMP;

    END IF;

    RETURN NEW;
END;
$$;
