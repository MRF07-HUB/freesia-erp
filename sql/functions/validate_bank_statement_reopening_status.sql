CREATE FUNCTION finance.validate_bank_statement_reopening_status() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    IF OLD.closure_status = 'Closed'
       AND NEW.closure_status = 'Reopened'
       AND NOT EXISTS (
           SELECT 1
           FROM finance.bank_statement_reopenings br
           WHERE br.statement_reference = OLD.statement_reference
             AND br.approval_status = 'Approved'
             AND br.approved_at = transaction_timestamp()
       )
    THEN
        RAISE EXCEPTION
            'A closed statement can only be reopened through an approved reopening request.';
    END IF;

    RETURN NEW;
END;
$$;

