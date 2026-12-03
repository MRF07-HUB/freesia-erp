CREATE FUNCTION finance.validate_bank_statement_reclosure() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_closure_status VARCHAR(20);
BEGIN
    SELECT closure_status
    INTO v_closure_status
    FROM finance.bank_statement_closures
    WHERE statement_reference = NEW.statement_reference
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Original statement closure record not found.';
    END IF;

    IF v_closure_status <> 'Reopened' THEN
        RAISE EXCEPTION
            'Only a formally reopened statement can be closed again.';
    END IF;

    RETURN NEW;
END;
$$;