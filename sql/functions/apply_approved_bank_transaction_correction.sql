CREATE FUNCTION finance.apply_approved_bank_transaction_correction() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_match_id INTEGER;
BEGIN
    IF NEW.approval_status = 'Approved' THEN

        SELECT reconciliation_match_id
        INTO v_match_id
        FROM finance.bank_reconciliation_matches
        WHERE bank_transaction_id = NEW.bank_transaction_id
          AND matching_status = 'Matched'
        FOR UPDATE;

        IF v_match_id IS NOT NULL THEN

            UPDATE finance.bank_reconciliation_matches
            SET
                matching_status = 'Reversed',
                matching_notes = CONCAT_WS(
                    ' | ',
                    matching_notes,
                    'Released under approved correction '
                    || NEW.correction_reference
                    || ': '
                    || NEW.correction_reason
                )
            WHERE reconciliation_match_id = v_match_id;

        END IF;

        UPDATE finance.bank_statement_transactions
        SET
            transaction_reference = COALESCE(
                NEW.proposed_transaction_reference,
                transaction_reference
            ),
            transaction_date = COALESCE(
                NEW.proposed_transaction_date,
                transaction_date
            ),
            transaction_amount = COALESCE(
                NEW.proposed_transaction_amount,
                transaction_amount
            ),
            transaction_description = COALESCE(
                NEW.proposed_transaction_description,
                transaction_description
            ),
            reconciliation_status = 'Unmatched'
        WHERE bank_transaction_id = NEW.bank_transaction_id;

        IF NOT FOUND THEN
            RAISE EXCEPTION
                'The bank transaction for this correction could not be found.';
        END IF;

    END IF;

    RETURN NEW;
END;
$$;
