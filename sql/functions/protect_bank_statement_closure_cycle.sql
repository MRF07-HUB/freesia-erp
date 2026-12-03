CREATE FUNCTION finance.protect_bank_statement_closure_cycle() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    RAISE EXCEPTION
        'Bank statement closure-cycle history cannot be updated or deleted.';
END;
$$;
