CREATE FUNCTION finance.protect_bank_reconciliation_match_identity() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    IF OLD.bank_transaction_id IS DISTINCT FROM NEW.bank_transaction_id
       OR OLD.supplier_payment_id IS DISTINCT FROM NEW.supplier_payment_id
       OR OLD.matched_amount IS DISTINCT FROM NEW.matched_amount THEN

        RAISE EXCEPTION
            'Original reconciliation match identity and amount are protected. Create a properly authorized reconciliation record instead.';
    END IF;

    RETURN NEW;
END;
$$;

