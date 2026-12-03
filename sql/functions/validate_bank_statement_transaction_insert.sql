
CREATE FUNCTION finance.validate_bank_statement_transaction_insert() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_closure_status VARCHAR(20);
BEGIN
    SELECT closure_status
    INTO v_closure_status
    FROM finance.bank_statement_closures
    WHERE statement_reference = NEW.statement_reference
      AND bank_account_reference = NEW.bank_account_reference
    FOR UPDATE;

    IF v_closure_status = 'Closed' THEN
        RAISE EXCEPTION
            'Cannot add transactions to a closed bank statement. Obtain authorization to reopen the statement first.';
    END IF;

    RETURN NEW;
END;
$$;