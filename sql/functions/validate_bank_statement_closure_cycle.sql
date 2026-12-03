CREATE FUNCTION finance.validate_bank_statement_closure_cycle() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_closure_status VARCHAR(20);
    v_employment_status VARCHAR(50);
    v_next_cycle INTEGER;
    v_total INTEGER;
    v_matched INTEGER;
    v_discrepancies INTEGER;
    v_unmatched INTEGER;
    v_debits NUMERIC(14,2);
    v_credits NUMERIC(14,2);
    v_net NUMERIC(14,2);
BEGIN
    SELECT closure_status
    INTO v_closure_status
    FROM finance.bank_statement_closures
    WHERE closure_id = NEW.closure_id
      AND statement_reference = NEW.statement_reference
    FOR UPDATE;

    IF NOT FOUND OR v_closure_status <> 'Reopened' THEN
        RAISE EXCEPTION
            'Only a formally reopened statement can enter a new closure cycle.';
    END IF;

    SELECT employment_status
    INTO v_employment_status
    FROM core.employees
    WHERE employee_id = NEW.closed_by;

    IF NOT FOUND OR v_employment_status <> 'Active' THEN
        RAISE EXCEPTION
            'Only active employees can close bank statements.';
    END IF;

    IF NEW.closure_notes IS NULL
       OR LENGTH(TRIM(NEW.closure_notes)) < 15 THEN
        RAISE EXCEPTION
            'Meaningful closure notes of at least 15 characters are required.';
    END IF;

    SELECT COALESCE(MAX(cycle_number), 1) + 1
    INTO v_next_cycle
    FROM finance.bank_statement_closure_cycles
    WHERE closure_id = NEW.closure_id;

    IF NEW.cycle_number <> v_next_cycle THEN
        RAISE EXCEPTION
            'Invalid closure cycle. Expected cycle number %.',
            v_next_cycle;
    END IF;

    IF EXISTS (
        SELECT 1
        FROM finance.bank_transaction_corrections bc
        JOIN finance.bank_statement_transactions bst
          ON bst.bank_transaction_id = bc.bank_transaction_id
        WHERE bst.statement_reference = NEW.statement_reference
          AND bc.approval_status = 'Pending'
    ) THEN
        RAISE EXCEPTION
            'Reclosure rejected: pending bank transaction corrections remain.';
    END IF;

    IF EXISTS (
        SELECT 1
        FROM finance.bank_statement_reopenings br
        WHERE br.statement_reference = NEW.statement_reference
          AND br.approval_status = 'Pending'
    ) THEN
        RAISE EXCEPTION
            'Reclosure rejected: a reopening request is still pending.';
    END IF;

    SELECT
        COUNT(*),
        COUNT(*) FILTER (
            WHERE reconciliation_status = 'Matched'
        ),
        COUNT(*) FILTER (
            WHERE reconciliation_status = 'Discrepancy'
        ),
        COUNT(*) FILTER (
            WHERE reconciliation_status = 'Unmatched'
        ),
        COALESCE(SUM(transaction_amount) FILTER (
            WHERE transaction_type = 'Debit'
        ), 0),
        COALESCE(SUM(transaction_amount) FILTER (
            WHERE transaction_type = 'Credit'
        ), 0),
        COALESCE(SUM(
            CASE
                WHEN transaction_type = 'Debit'
                THEN transaction_amount
                ELSE -transaction_amount
            END
        ), 0)
    INTO
        v_total, v_matched, v_discrepancies, v_unmatched,
        v_debits, v_credits, v_net
    FROM finance.bank_statement_transactions
    WHERE statement_reference = NEW.statement_reference;

    IF v_total = 0
       OR v_matched <> v_total
       OR v_discrepancies > 0
       OR v_unmatched > 0 THEN
        RAISE EXCEPTION
            'Reclosure rejected: statement contains unresolved transactions.';
    END IF;

    NEW.total_transactions := v_total;
    NEW.matched_transactions := v_matched;
    NEW.discrepancy_transactions := v_discrepancies;
    NEW.unmatched_transactions := v_unmatched;
    NEW.total_debits := v_debits;
    NEW.total_credits := v_credits;
    NEW.net_bank_movement := v_net;

    RETURN NEW;
END;
$$;