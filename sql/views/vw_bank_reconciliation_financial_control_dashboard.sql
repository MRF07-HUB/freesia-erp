
CREATE VIEW finance.vw_bank_reconciliation_financial_control_dashboard AS
 SELECT count(*) AS total_statements,
    count(*) FILTER (WHERE (statement_closure_status = 'CLOSED'::text)) AS closed_statements,
    count(*) FILTER (WHERE (statement_closure_status = 'REOPENED'::text)) AS reopened_statements,
    sum(total_bank_transactions) AS total_bank_transactions,
    sum(matched_transactions) AS matched_transactions,
    sum(unmatched_transactions) AS unmatched_transactions,
    sum(discrepancy_transactions) AS discrepancy_transactions,
    sum(active_formal_matches) AS active_formal_matches,
    sum(released_formal_matches) AS released_formal_matches,
    sum(approved_corrections) AS approved_corrections,
    sum(recorded_match_history_events) AS match_history_events,
    COALESCE(( SELECT count(*) AS count
           FROM finance.vw_bank_reconciliation_control_exceptions), (0)::bigint) AS outstanding_control_exceptions,
    sum(total_bank_debits) AS total_bank_debits,
    sum(total_bank_credits) AS total_bank_credits,
    sum(net_bank_movement) AS net_bank_movement
   FROM finance.vw_bank_reconciliation_readiness;

ALTER VIEW finance.vw_bank_reconciliation_financial_control_dashboard OWNER TO postgres;
