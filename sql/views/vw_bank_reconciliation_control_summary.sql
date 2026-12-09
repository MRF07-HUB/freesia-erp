
CREATE VIEW finance.vw_bank_reconciliation_control_summary AS
 WITH match_summary AS (
         SELECT bank_reconciliation_matches.bank_transaction_id,
            count(*) FILTER (WHERE ((bank_reconciliation_matches.matching_status)::text = 'Matched'::text)) AS active_formal_matches
           FROM finance.bank_reconciliation_matches
          GROUP BY bank_reconciliation_matches.bank_transaction_id
        ), correction_summary AS (
         SELECT bank_transaction_corrections.bank_transaction_id,
            count(*) FILTER (WHERE ((bank_transaction_corrections.approval_status)::text = 'Approved'::text)) AS approved_corrections
           FROM finance.bank_transaction_corrections
          GROUP BY bank_transaction_corrections.bank_transaction_id
        ), history_summary AS (
         SELECT bank_reconciliation_match_history.bank_transaction_id,
            count(*) AS recorded_match_history_events,
            count(*) FILTER (WHERE ((bank_reconciliation_match_history.history_action)::text = 'Released for Correction'::text)) AS released_formal_matches
           FROM finance.bank_reconciliation_match_history
          GROUP BY bank_reconciliation_match_history.bank_transaction_id
        )
 SELECT bst.statement_reference,
    bst.bank_account_reference,
    count(*) AS total_bank_transactions,
    count(*) FILTER (WHERE ((bst.reconciliation_status)::text = 'Matched'::text)) AS matched_transactions,
    count(*) FILTER (WHERE ((bst.reconciliation_status)::text = 'Unmatched'::text)) AS unmatched_transactions,
    count(*) FILTER (WHERE ((bst.reconciliation_status)::text = 'Discrepancy'::text)) AS discrepancy_transactions,
    (COALESCE(sum(ms.active_formal_matches), (0)::numeric))::bigint AS active_formal_matches,
    (COALESCE(sum(hs.released_formal_matches), (0)::numeric))::bigint AS released_formal_matches,
    (COALESCE(sum(cs.approved_corrections), (0)::numeric))::bigint AS approved_corrections,
    (COALESCE(sum(hs.recorded_match_history_events), (0)::numeric))::bigint AS recorded_match_history_events,
    sum(bst.transaction_amount) FILTER (WHERE ((bst.transaction_type)::text = 'Debit'::text)) AS total_bank_debits,
    sum(bst.transaction_amount) FILTER (WHERE ((bst.transaction_type)::text = 'Credit'::text)) AS total_bank_credits,
    sum(
        CASE
            WHEN ((bst.transaction_type)::text = 'Debit'::text) THEN bst.transaction_amount
            ELSE (- bst.transaction_amount)
        END) AS net_bank_movement
   FROM (((finance.bank_statement_transactions bst
     LEFT JOIN match_summary ms ON ((ms.bank_transaction_id = bst.bank_transaction_id)))
     LEFT JOIN correction_summary cs ON ((cs.bank_transaction_id = bst.bank_transaction_id)))
     LEFT JOIN history_summary hs ON ((hs.bank_transaction_id = bst.bank_transaction_id)))
  GROUP BY bst.statement_reference, bst.bank_account_reference;
