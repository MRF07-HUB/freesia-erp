CREATE VIEW finance.vw_bank_reconciliation_audit_management AS
SELECT bsc.statement_reference,
    bsc.bank_account_reference,
    bsc.closure_status,
    dashboard.total_transactions,
    dashboard.matched_transactions,
    dashboard.discrepancy_transactions,
    dashboard.unmatched_transactions,
    dashboard.erp_payment_matches,
    dashboard.resolved_exception_transactions,
    (
        SELECT count(*)
        FROM finance.bank_statement_reopenings br
        WHERE (
            ((br.statement_reference)::text = (bsc.statement_reference)::text)
            AND ((br.approval_status)::text = 'Approved'::text)
        )
    ) AS approved_reopening_requests,
    (
        SELECT count(*)
        FROM (
            finance.bank_transaction_corrections bc
            JOIN finance.bank_statement_transactions bst
                ON ((bst.bank_transaction_id = bc.bank_transaction_id))
        )
        WHERE (
            ((bst.statement_reference)::text = (bsc.statement_reference)::text)
            AND ((bc.approval_status)::text = 'Approved'::text)
        )
    ) AS approved_transaction_corrections,
    (
        (
            SELECT count(*)
            FROM finance.bank_statement_closure_cycles bcc
            WHERE (bcc.closure_id = bsc.closure_id)
        ) + 1
    ) AS total_closure_cycles,
    bsc.closed_at AS original_closure_date
FROM finance.bank_statement_closures bsc
JOIN finance.vw_bank_reconciliation_management_dashboard dashboard
    ON (
        ((dashboard.statement_reference)::text = (bsc.statement_reference)::text)
        AND ((dashboard.bank_account_reference)::text = (bsc.bank_account_reference)::text)
    );

ALTER VIEW finance.vw_bank_reconciliation_audit_management OWNER TO postgres;