
-- FREESIA ERP
-- Bank Reconciliation Control Status Report
-- Summarises bank transaction matching,
-- reconciliation controls and bank movements.

SELECT
    statement_reference,
    bank_account_reference,

    total_bank_transactions,
    matched_transactions,
    unmatched_transactions,
    discrepancy_transactions,

    active_formal_matches,
    released_formal_matches,
    approved_corrections,
    recorded_match_history_events,

    total_bank_debits,
    total_bank_credits,
    net_bank_movement,

    CASE
        WHEN unmatched_transactions > 0
          OR discrepancy_transactions > 0
            THEN 'REVIEW REQUIRED'
        WHEN total_bank_transactions = 0
            THEN 'NO TRANSACTION DATA'
        ELSE 'NO MATCHING EXCEPTIONS'
    END AS reconciliation_status

FROM finance.vw_bank_reconciliation_control_summary

ORDER BY
    statement_reference;
