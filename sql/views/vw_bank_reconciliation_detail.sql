
CREATE VIEW finance.vw_bank_reconciliation_detail AS
 SELECT bst.bank_transaction_id,
    bst.statement_reference,
    bst.transaction_reference AS bank_reference,
    bst.transaction_date,
    bst.transaction_type,
    bst.transaction_amount,
    bst.reconciliation_status,
    sp.payment_reference AS erp_payment_reference,
    sp.payment_status AS erp_payment_status,
    brm.reconciliation_match_id,
    brm.matching_status AS payment_matching_status,
    brm.matched_amount,
    bre.exception_reference,
    bre.investigation_status AS exception_status,
        CASE
            WHEN (brm.reconciliation_match_id IS NOT NULL) THEN 'ERP PAYMENT MATCHED'::text
            WHEN (bre.exception_id IS NOT NULL) THEN 'EXCEPTION TRACKED'::text
            ELSE 'REVIEW REQUIRED'::text
        END AS reconciliation_result
   FROM (((finance.bank_statement_transactions bst
     LEFT JOIN finance.bank_reconciliation_matches brm ON ((brm.bank_transaction_id = bst.bank_transaction_id)))
     LEFT JOIN finance.supplier_payments sp ON ((sp.supplier_payment_id = brm.supplier_payment_id)))
     LEFT JOIN finance.bank_reconciliation_exceptions bre ON (((bre.bank_transaction_id = bst.bank_transaction_id) OR (bre.related_bank_transaction_id = bst.bank_transaction_id))));
