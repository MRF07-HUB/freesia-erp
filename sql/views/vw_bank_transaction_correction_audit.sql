
CREATE VIEW finance.vw_bank_transaction_correction_audit AS
 SELECT bc.correction_id,
    bc.correction_reference,
    bst.statement_reference,
    bst.transaction_reference AS current_transaction_reference,
    bc.correction_reason,
    bc.original_transaction_reference,
    bc.proposed_transaction_reference,
    bc.original_transaction_date,
    bc.proposed_transaction_date,
    bc.original_transaction_amount,
    bc.proposed_transaction_amount,
    bc.original_transaction_description,
    bc.proposed_transaction_description,
    bc.approval_status,
    concat_ws(' '::text, requester.first_name, requester.last_name) AS requested_by_employee,
    concat_ws(' '::text, approver.first_name, approver.last_name) AS approved_by_employee,
    bc.approval_notes,
    bc.requested_at,
    bc.approved_at,
    bst.reconciliation_status AS current_reconciliation_status
   FROM (((finance.bank_transaction_corrections bc
     JOIN finance.bank_statement_transactions bst ON ((bst.bank_transaction_id = bc.bank_transaction_id)))
     JOIN core.employees requester ON ((requester.employee_id = bc.requested_by)))
     LEFT JOIN core.employees approver ON ((approver.employee_id = bc.approved_by)));
