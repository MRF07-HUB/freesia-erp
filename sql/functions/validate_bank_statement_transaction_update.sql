CREATE FUNCTION finance.validate_bank_statement_transaction_update() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_closure_status VARCHAR(20);
BEGIN
    IF NEW.statement_reference IS DISTINCT FROM OLD.statement_reference
       OR NEW.bank_account_reference IS DISTINCT FROM OLD.bank_account_reference
    THEN
        SELECT closure_status
        INTO v_closure_status
        FROM finance.bank_statement_closures
        WHERE statement_reference = NEW.statement_reference
          AND bank_account_reference = NEW.bank_account_reference
        FOR UPDATE;

        IF v_closure_status = 'Closed' THEN
            RAISE EXCEPTION
                'Transactions cannot be moved into a closed bank statement.';
        END IF;
    END IF;

    RETURN NEW;
END;
$$;
