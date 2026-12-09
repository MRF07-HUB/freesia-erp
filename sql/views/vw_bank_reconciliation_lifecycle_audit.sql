
CREATE VIEW finance.vw_bank_reconciliation_lifecycle_audit AS
 SELECT bst.statement_reference,
    bst.bank_account_reference,
    bst.bank_transaction_id,
    bst.transaction_reference,
    bst.transaction_date,
    bst.transaction_type,
    bst.transaction_amount,
    bst.reconciliation_status AS bank_reconciliation_status,
    m.reconciliation_match_id,
    m.supplier_payment_id,
    m.matched_amount,
    m.matching_status AS active_match_status,
    concat_ws(' '::text, active_officer.first_name, active_officer.last_name) AS active_matching_officer,
    m.matched_at AS active_match_date,
    m.matching_notes AS active_match_notes,
    h.match_history_id,
    h.history_action,
    h.matching_status AS historical_match_status,
    concat_ws(' '::text, original_officer.first_name, original_officer.last_name) AS original_matching_officer,
    concat_ws(' '::text, action_officer.first_name, action_officer.last_name) AS history_action_officer,
    h.action_reason,
    h.action_at AS history_action_date,
    bc.correction_reference,
    bc.approval_status AS correction_approval_status,
    concat_ws(' '::text, requester.first_name, requester.last_name) AS correction_requested_by,
    concat_ws(' '::text, approver.first_name, approver.last_name) AS correction_approved_by,
    bc.correction_reason,
    bc.approval_notes,
    bc.approved_at AS correction_approval_date
   FROM ((((((((finance.bank_statement_transactions bst
     LEFT JOIN finance.bank_reconciliation_matches m ON ((m.bank_transaction_id = bst.bank_transaction_id)))
     LEFT JOIN finance.bank_reconciliation_match_history h ON ((h.bank_transaction_id = bst.bank_transaction_id)))
     LEFT JOIN core.employees active_officer ON ((active_officer.employee_id = m.matched_by)))
     LEFT JOIN core.employees original_officer ON ((original_officer.employee_id = h.originally_matched_by)))
     LEFT JOIN core.employees action_officer ON ((action_officer.employee_id = h.action_by)))
     LEFT JOIN finance.bank_transaction_corrections bc ON ((bc.bank_transaction_id = bst.bank_transaction_id)))
     LEFT JOIN core.employees requester ON ((requester.employee_id = bc.requested_by)))
     LEFT JOIN core.employees approver ON ((approver.employee_id = bc.approved_by)));

ALTER VIEW finance.vw_bank_reconciliation_lifecycle_audit OWNER TO postgres;
