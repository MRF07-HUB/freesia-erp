CREATE FUNCTION finance.protect_bank_transaction_deletion() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    IF OLD.reconciliation_status = 'Matched' THEN
        RAISE EXCEPTION
            'Matched bank transactions cannot be deleted. Preserve the financial audit trail.';
    END IF;

    RETURN OLD;
END;
$$;