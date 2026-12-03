CREATE FUNCTION finance.validate_bank_statement_closure() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_total INTEGER;
    v_matched INTEGER;
    v_discrepancies INTEGER;
    v_unmatched INTEGER;
    v_debits NUMERIC(14,2);
    v_credits NUMERIC(14,2);
    v_net NUMERIC(14,2);
BEGIN
    SELECT
        COUNT(*),
        COUNT(*) FILTER (
            WHERE reconciliation_status = 'Matched'
        ),
        COUNT(*) FILTER (
            WHERE reconciliation_status = 'Discrepancy'
        ),
        COUNT(*) FILTER (
            WHERE reconciliation_status = 'Unmatched'
        ),
        COALESCE(SUM(transaction_amount) FILTER (
            WHERE transaction_type = 'Debit'
        ), 0),
        COALESCE(SUM(transaction_amount) FILTER (
            WHERE transaction_type = 'Credit'
        ), 0),
        COALESCE(SUM(
            CASE
                WHEN transaction_type = 'Debit'
                THEN transaction_amount
                ELSE -transaction_amount
            END
        ), 0)
    INTO
        v_total, v_matched, v_discrepancies, v_unmatched,
        v_debits, v_credits, v_net
    FROM finance.bank_statement_transactions
    WHERE statement_reference = NEW.statement_reference
      AND bank_account_reference = NEW.bank_account_reference;

    IF v_total = 0 THEN
        RAISE EXCEPTION 'Cannot close an empty bank statement.';
    END IF;

    IF v_matched <> v_total
       OR v_discrepancies > 0
       OR v_unmatched > 0 THEN
        RAISE EXCEPTION
            'Statement cannot be closed: unresolved transactions exist.';
    END IF;

    NEW.total_transactions := v_total;
    NEW.matched_transactions := v_matched;
    NEW.discrepancy_transactions := v_discrepancies;
    NEW.unmatched_transactions := v_unmatched;
    NEW.total_debits := v_debits;
    NEW.total_credits := v_credits;
    NEW.net_bank_movement := v_net;

    RETURN NEW;
END;
$$;