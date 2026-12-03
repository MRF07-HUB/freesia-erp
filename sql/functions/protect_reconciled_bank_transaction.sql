CREATE FUNCTION finance.protect_reconciled_bank_transaction() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    IF OLD.reconciliation_status = 'Matched'
       AND (
            NEW.bank_account_reference IS DISTINCT FROM OLD.bank_account_reference
         OR NEW.statement_reference IS DISTINCT FROM OLD.statement_reference
         OR NEW.transaction_reference IS DISTINCT FROM OLD.transaction_reference
         OR NEW.transaction_date IS DISTINCT FROM OLD.transaction_date
         OR NEW.transaction_description IS DISTINCT FROM OLD.transaction_description
         OR NEW.transaction_type IS DISTINCT FROM OLD.transaction_type
         OR NEW.transaction_amount IS DISTINCT FROM OLD.transaction_amount
       )
       AND NOT EXISTS (
           SELECT 1
           FROM finance.bank_transaction_corrections bc
           WHERE bc.bank_transaction_id = OLD.bank_transaction_id
             AND bc.approval_status = 'Approved'
             AND bc.original_transaction_reference IS NOT DISTINCT FROM OLD.transaction_reference
             AND bc.original_transaction_date IS NOT DISTINCT FROM OLD.transaction_date
             AND bc.original_transaction_amount IS NOT DISTINCT FROM OLD.transaction_amount
             AND bc.original_transaction_description IS NOT DISTINCT FROM OLD.transaction_description
             AND NEW.transaction_reference IS NOT DISTINCT FROM
                 COALESCE(bc.proposed_transaction_reference, bc.original_transaction_reference)
             AND NEW.transaction_date IS NOT DISTINCT FROM
                 COALESCE(bc.proposed_transaction_date, bc.original_transaction_date)
             AND NEW.transaction_amount IS NOT DISTINCT FROM
                 COALESCE(bc.proposed_transaction_amount, bc.original_transaction_amount)
             AND NEW.transaction_description IS NOT DISTINCT FROM
                 COALESCE(bc.proposed_transaction_description, bc.original_transaction_description)
       )
    THEN
        RAISE EXCEPTION
            'Matched bank transactions cannot be directly modified. Only approved, documented corrections are permitted.';
    END IF;

    RETURN NEW;
END;
$$;