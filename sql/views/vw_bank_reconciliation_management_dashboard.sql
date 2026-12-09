CREATE VIEW finance.vw_bank_reconciliation_management_dashboard AS
SELECT statement_reference,
    bank_account_reference,
    count(*) AS total_transactions,
    count(*) FILTER (WHERE ((reconciliation_status)::text = 'Matched'::text)) AS matched_transactions,
    count(*) FILTER (WHERE ((reconciliation_status)::text = 'Discrepancy'::text)) AS discrepancy_transactions,
    count(*) FILTER (WHERE ((reconciliation_status)::text = 'Unmatched'::text)) AS unmatched_transactions,
    sum(transaction_amount) FILTER (WHERE ((transaction_type)::text = 'Debit'::text)) AS total_debits,
    sum(transaction_amount) FILTER (WHERE ((transaction_type)::text = 'Credit'::text)) AS total_credits,
    sum(
        CASE
            WHEN ((transaction_type)::text = 'Debit'::text) THEN transaction_amount
            ELSE (- transaction_amount)
        END
    ) AS net_bank_movement,
    sum(transaction_amount) FILTER (WHERE ((reconciliation_status)::text = 'Matched'::text)) AS total_matched_value,
    count(*) FILTER (WHERE (EXISTS (
        SELECT 1
        FROM finance.bank_reconciliation_matches brm
        WHERE (brm.bank_transaction_id = bank_statement_transactions.bank_transaction_id)
    ))) AS erp_payment_matches,
    count(*) FILTER (WHERE (EXISTS (
        SELECT 1
        FROM finance.bank_reconciliation_exceptions bre
        WHERE (
            ((bre.bank_transaction_id = bank_statement_transactions.bank_transaction_id)
            OR (bre.related_bank_transaction_id = bank_statement_transactions.bank_transaction_id))
            AND ((bre.investigation_status)::text = 'Resolved'::text)
        )
    ))) AS resolved_exception_transactions
FROM finance.bank_statement_transactions
GROUP BY statement_reference, bank_account_reference;

ALTER VIEW finance.vw_bank_reconciliation_management_dashboard OWNER TO postgres;