CREATE FUNCTION finance.protect_bank_statement_reopening_audit() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    IF TG_OP = 'DELETE' THEN
        RAISE EXCEPTION
            'Reopening audit records cannot be deleted.';
    END IF;

    IF OLD.approval_status <> 'Pending' THEN
        RAISE EXCEPTION
            'Completed reopening decisions cannot be modified.';
    END IF;

    RETURN NEW;
END;
$$;
