
CREATE VIEW finance.vw_bank_reconciliation_summary AS
 SELECT statement_reference,
    bank_account_reference,
    count(*) AS total_transactions,
    count(*) FILTER (WHERE ((reconciliation_status)::text = 'Matched'::text)) AS matched_transactions,
    count(*) FILTER (WHERE ((reconciliation_status)::text = 'Unmatched'::text)) AS unmatched_transactions,
    count(*) FILTER (WHERE ((reconciliation_status)::text = 'Discrepancy'::text)) AS discrepancy_transactions,
    sum(transaction_amount) AS total_statement_amount,
    sum(transaction_amount) FILTER (WHERE ((reconciliation_status)::text = 'Matched'::text)) AS matched_amount,
    sum(transaction_amount) FILTER (WHERE ((reconciliation_status)::text = 'Unmatched'::text)) AS unmatched_amount,
    sum(transaction_amount) FILTER (WHERE ((reconciliation_status)::text = 'Discrepancy'::text)) AS discrepancy_amount
   FROM finance.bank_statement_transactions
  GROUP BY statement_reference, bank_account_reference;
