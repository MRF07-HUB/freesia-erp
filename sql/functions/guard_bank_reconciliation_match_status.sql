CREATE FUNCTION finance.guard_bank_reconciliation_match_status() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    IF OLD.matching_status IS DISTINCT FROM NEW.matching_status THEN

        IF OLD.matching_status = 'Matched'
           AND NEW.matching_status = 'Reversed' THEN

            IF NOT EXISTS (
                SELECT 1
                FROM finance.bank_transaction_corrections bc
                WHERE bc.bank_transaction_id = NEW.bank_transaction_id
                  AND bc.approval_status = 'Approved'
                  AND bc.approved_at IS NOT NULL
            ) THEN
                RAISE EXCEPTION
                    'A formal match can only be released through an approved bank transaction correction.';
            END IF;

        ELSIF OLD.matching_status = 'Reversed'
              AND NEW.matching_status = 'Matched' THEN

            IF NOT EXISTS (
                SELECT 1
                FROM finance.bank_transaction_corrections bc
                JOIN finance.bank_statement_transactions bst
                  ON bst.bank_transaction_id = bc.bank_transaction_id
                WHERE bc.bank_transaction_id = NEW.bank_transaction_id
                  AND bc.approval_status = 'Approved'
                  AND bst.reconciliation_status = 'Unmatched'
            ) THEN
                RAISE EXCEPTION
                    'A reversed match can only be restored through an approved correction and controlled reconciliation.';
            END IF;

        ELSE
            RAISE EXCEPTION
                'This reconciliation match status transition is not authorized.';
        END IF;

    END IF;

    RETURN NEW;
END;
$$;
