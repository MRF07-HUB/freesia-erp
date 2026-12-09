
CREATE VIEW finance.vw_bank_reconciliation_exception_register AS
 SELECT bre.exception_id,
    bre.exception_reference,
    bre.exception_type,
    bre.exception_description,
    bst.statement_reference,
    bst.transaction_reference AS bank_reference,
    bst.transaction_amount AS bank_amount,
    bst.transaction_date,
    sp.payment_reference AS erp_payment_reference,
    sp.payment_status AS erp_payment_status,
    returned.transaction_reference AS return_bank_reference,
    returned.transaction_amount AS returned_amount,
    returned.reconciliation_status AS return_reconciliation_status,
    bre.investigation_status,
    bre.investigation_notes,
    bre.resolution_action,
    concat(assigned.first_name, ' ', assigned.last_name) AS assigned_officer,
    concat(resolver.first_name, ' ', resolver.last_name) AS resolved_by_officer,
    bre.created_at,
    bre.resolved_at
   FROM (((((finance.bank_reconciliation_exceptions bre
     JOIN finance.bank_statement_transactions bst ON ((bst.bank_transaction_id = bre.bank_transaction_id)))
     LEFT JOIN finance.supplier_payments sp ON (((sp.payment_reference)::text = ('SPAY-'::text || replace((bst.transaction_reference)::text, 'BANK-TRF-'::text, 'DEMO-'::text)))))
     LEFT JOIN finance.bank_statement_transactions returned ON ((returned.bank_transaction_id = bre.related_bank_transaction_id)))
     LEFT JOIN core.employees assigned ON ((assigned.employee_id = bre.assigned_to)))
     LEFT JOIN core.employees resolver ON ((resolver.employee_id = bre.resolved_by)));
