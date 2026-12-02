CREATE FUNCTION finance.complete_bank_statement_reclosure() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    UPDATE finance.bank_statement_closures
    SET closure_status = 'Closed'
    WHERE closure_id = NEW.closure_id
      AND closure_status = 'Reopened';

    IF NOT FOUND THEN
        RAISE EXCEPTION
            'Unable to complete reclosure: statement is not reopened.';
    END IF;

    RETURN NEW;
END;
$$;

