CREATE FUNCTION finance.archive_bank_reconciliation_match() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_action_by INTEGER;
BEGIN
    IF OLD.matching_status IS DISTINCT FROM NEW.matching_status THEN

        v_action_by := NEW.matched_by;

        IF NEW.matching_status = 'Reversed' THEN
            SELECT approved_by
            INTO v_action_by
            FROM finance.bank_transaction_corrections
            WHERE bank_transaction_id = NEW.bank_transaction_id
              AND approval_status = 'Approved'
            ORDER BY approved_at DESC
            LIMIT 1;
        END IF;

        INSERT INTO finance.bank_reconciliation_match_history (
            original_match_id,
            bank_transaction_id,
            supplier_payment_id,
            matched_amount,
            matching_status,
            originally_matched_by,
            originally_matched_at,
            matching_notes,
            history_action,
            action_reason,
            action_by
        )
        VALUES (
            OLD.reconciliation_match_id,
            OLD.bank_transaction_id,
            OLD.supplier_payment_id,
            OLD.matched_amount,
            OLD.matching_status,
            OLD.matched_by,
            OLD.matched_at,
            OLD.matching_notes,
            CASE
                WHEN NEW.matching_status = 'Reversed'
                    THEN 'Released for Correction'
                ELSE 'Superseded by Rematching'
            END,
            COALESCE(
                NEW.matching_notes,
                'Formal reconciliation match status changed.'
            ),
            COALESCE(v_action_by, NEW.matched_by)
        );

    END IF;

    RETURN NEW;
END;
$$;
