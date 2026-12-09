
CREATE VIEW finance.vw_bank_reconciliation_control_exceptions AS
 SELECT bst.statement_reference,
    bst.bank_transaction_id,
    bst.transaction_reference,
    bst.transaction_amount,
    bst.reconciliation_status AS bank_status,
    m.matching_status AS formal_match_status,
    'BANK STATUS WITHOUT ACTIVE FORMAL MATCH'::text AS exception_type
   FROM (finance.bank_statement_transactions bst
     LEFT JOIN finance.bank_reconciliation_matches m ON ((m.bank_transaction_id = bst.bank_transaction_id)))
  WHERE (((bst.reconciliation_status)::text = 'Matched'::text) AND ((m.reconciliation_match_id IS NULL) OR ((m.matching_status)::text <> 'Matched'::text)) AND (NOT (EXISTS ( SELECT 1
           FROM finance.bank_reconciliation_exceptions e
          WHERE (((e.investigation_status)::text = 'Resolved'::text) AND ((e.bank_transaction_id = bst.bank_transaction_id) OR (e.related_bank_transaction_id = bst.bank_transaction_id)))))))
UNION ALL
 SELECT bst.statement_reference,
    bst.bank_transaction_id,
    bst.transaction_reference,
    bst.transaction_amount,
    bst.reconciliation_status AS bank_status,
    m.matching_status AS formal_match_status,
    'ACTIVE FORMAL MATCH WITH INCONSISTENT BANK STATUS'::text AS exception_type
   FROM (finance.bank_statement_transactions bst
     JOIN finance.bank_reconciliation_matches m ON ((m.bank_transaction_id = bst.bank_transaction_id)))
  WHERE (((m.matching_status)::text = 'Matched'::text) AND ((bst.reconciliation_status)::text <> 'Matched'::text))
UNION ALL
 SELECT bst.statement_reference,
    bst.bank_transaction_id,
    bst.transaction_reference,
    bst.transaction_amount,
    bst.reconciliation_status AS bank_status,
    m.matching_status AS formal_match_status,
    'RELEASED MATCH AWAITING REMATCH'::text AS exception_type
   FROM (finance.bank_statement_transactions bst
     JOIN finance.bank_reconciliation_matches m ON ((m.bank_transaction_id = bst.bank_transaction_id)))
  WHERE ((m.matching_status)::text = 'Reversed'::text)
UNION ALL
 SELECT bst.statement_reference,
    bst.bank_transaction_id,
    bst.transaction_reference,
    bst.transaction_amount,
    bst.reconciliation_status AS bank_status,
    m.matching_status AS formal_match_status,
    'APPROVED CORRECTION AWAITING RECONCILIATION'::text AS exception_type
   FROM ((finance.bank_transaction_corrections bc
     JOIN finance.bank_statement_transactions bst ON ((bst.bank_transaction_id = bc.bank_transaction_id)))
     LEFT JOIN finance.bank_reconciliation_matches m ON ((m.bank_transaction_id = bst.bank_transaction_id)))
  WHERE (((bc.approval_status)::text = 'Approved'::text) AND (((m.matching_status)::text IS DISTINCT FROM 'Matched'::text) OR ((bst.reconciliation_status)::text <> 'Matched'::text)) AND (NOT (EXISTS ( SELECT 1
           FROM finance.bank_reconciliation_exceptions e
          WHERE (((e.investigation_status)::text = 'Resolved'::text) AND ((e.bank_transaction_id = bst.bank_transaction_id) OR (e.related_bank_transaction_id = bst.bank_transaction_id)))))));
