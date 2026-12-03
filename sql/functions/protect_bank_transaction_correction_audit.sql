
CREATE FUNCTION finance.protect_bank_transaction_correction_audit() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    IF TG_OP = 'DELETE' THEN
        RAISE EXCEPTION
            'Bank transaction correction audit records cannot be deleted.';
    END IF;

    IF OLD.approval_status <> 'Pending' THEN
        RAISE EXCEPTION
            'Completed correction decisions cannot be modified.';
    END IF;

    RETURN NEW;
END;
$$;