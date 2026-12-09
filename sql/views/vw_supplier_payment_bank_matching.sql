CREATE VIEW finance.vw_supplier_payment_bank_matching AS
 SELECT bst.bank_transaction_id,
    bst.statement_reference,
    bst.transaction_reference AS bank_reference,
    bst.transaction_date,
    bst.transaction_amount AS bank_amount,
    sp.supplier_payment_id,
    sp.payment_reference AS erp_payment_reference,
    sp.payment_amount AS erp_amount,
    sp.payment_status,
        CASE
            WHEN (sp.supplier_payment_id IS NULL) THEN 'NO ERP PAYMENT'::text
            WHEN ((sp.payment_status)::text = 'Reversed'::text) THEN 'REVERSED PAYMENT'::text
            WHEN (bst.transaction_amount <> sp.payment_amount) THEN 'AMOUNT MISMATCH'::text
            WHEN ((bst.transaction_amount = sp.payment_amount) AND ((sp.payment_status)::text = 'Paid'::text)) THEN 'EXACT MATCH'::text
            ELSE 'STATUS REVIEW REQUIRED'::text
        END AS matching_result
   FROM (finance.bank_statement_transactions bst
     LEFT JOIN finance.supplier_payments sp ON ((((sp.payment_reference)::text = (bst.transaction_reference)::text) OR ((sp.payment_reference)::text = ('SPAY-'::text || replace((bst.transaction_reference)::text, 'BANK-TRF-'::text, 'DEMO-'::text))))));