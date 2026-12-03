CREATE FUNCTION finance.protect_bank_statement_closure() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    IF TG_OP = 'DELETE' THEN
        RAISE EXCEPTION
            'Bank statement closure records cannot be deleted.';
    END IF;

    -- Permit an authorized reopening.
    IF OLD.closure_status = 'Closed'
       AND NEW.closure_status = 'Reopened'
       AND NEW.closure_id = OLD.closure_id
       AND NEW.statement_reference = OLD.statement_reference
       AND NEW.bank_account_reference = OLD.bank_account_reference
       AND NEW.total_transactions = OLD.total_transactions
       AND NEW.matched_transactions = OLD.matched_transactions
       AND NEW.discrepancy_transactions = OLD.discrepancy_transactions
       AND NEW.unmatched_transactions = OLD.unmatched_transactions
       AND NEW.total_debits = OLD.total_debits
       AND NEW.total_credits = OLD.total_credits
       AND NEW.net_bank_movement = OLD.net_bank_movement
       AND NEW.closed_by = OLD.closed_by
       AND NEW.closure_notes IS NOT DISTINCT FROM OLD.closure_notes
       AND NEW.closed_at = OLD.closed_at
    THEN
        RETURN NEW;
    END IF;

    -- Permit reclosure only when a new cycle was recorded
    -- during the current transaction.
    IF OLD.closure_status = 'Reopened'
       AND NEW.closure_status = 'Closed'
       AND NEW.closure_id = OLD.closure_id
       AND NEW.statement_reference = OLD.statement_reference
       AND NEW.bank_account_reference = OLD.bank_account_reference
       AND NEW.total_transactions = OLD.total_transactions
       AND NEW.matched_transactions = OLD.matched_transactions
       AND NEW.discrepancy_transactions = OLD.discrepancy_transactions
       AND NEW.unmatched_transactions = OLD.unmatched_transactions
       AND NEW.total_debits = OLD.total_debits
       AND NEW.total_credits = OLD.total_credits
       AND NEW.net_bank_movement = OLD.net_bank_movement
       AND NEW.closed_by = OLD.closed_by
       AND NEW.closure_notes IS NOT DISTINCT FROM OLD.closure_notes
       AND NEW.closed_at = OLD.closed_at
       AND EXISTS (
           SELECT 1
           FROM finance.bank_statement_closure_cycles c
           WHERE c.closure_id = OLD.closure_id
             AND c.closed_at = transaction_timestamp()
       )
    THEN
        RETURN NEW;
    END IF;

    RAISE EXCEPTION
        'Closure records are protected. Only authorized reopening and reclosure are permitted.';
END;
$$;