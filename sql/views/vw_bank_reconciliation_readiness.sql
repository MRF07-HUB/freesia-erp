
CREATE VIEW finance.vw_bank_reconciliation_readiness AS
 SELECT d.statement_reference,
    d.bank_account_reference,
    d.total_bank_transactions,
    d.matched_transactions,
    d.unmatched_transactions,
    d.discrepancy_transactions,
    d.active_formal_matches,
    d.released_formal_matches,
    d.approved_corrections,
    d.recorded_match_history_events,
    d.total_bank_debits,
    d.total_bank_credits,
    d.net_bank_movement,
        CASE
            WHEN (d.total_bank_transactions = 0) THEN 'EMPTY STATEMENT'::text
            WHEN (d.unmatched_transactions > 0) THEN 'UNMATCHED TRANSACTIONS'::text
            WHEN (d.discrepancy_transactions > 0) THEN 'DISCREPANCIES REQUIRE REVIEW'::text
            WHEN (d.matched_transactions = d.total_bank_transactions) THEN 'READY FOR CLOSURE'::text
            ELSE 'REVIEW REQUIRED'::text
        END AS reconciliation_readiness,
        CASE
            WHEN ((bsc.closure_status)::text = 'Closed'::text) THEN 'CLOSED'::text
            WHEN ((bsc.closure_status)::text = 'Reopened'::text) THEN 'REOPENED'::text
            ELSE 'NOT YET CLOSED'::text
        END AS statement_closure_status
   FROM (finance.vw_bank_reconciliation_control_summary d
     LEFT JOIN finance.bank_statement_closures bsc ON ((((bsc.statement_reference)::text = (d.statement_reference)::text) AND ((bsc.bank_account_reference)::text = (d.bank_account_reference)::text))));
