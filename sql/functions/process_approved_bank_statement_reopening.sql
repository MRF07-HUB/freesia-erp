CREATE FUNCTION finance.process_approved_bank_statement_reopening() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    IF NEW.approval_status = 'Approved' THEN

        UPDATE finance.bank_statement_closures
        SET closure_status = 'Reopened'
        WHERE statement_reference = NEW.statement_reference
          AND closure_status = 'Closed';

        IF NOT FOUND THEN
            RAISE EXCEPTION
                'Statement is not currently closed or cannot be reopened.';
        END IF;

    END IF;

    RETURN NEW;
END;
$$;

