
CREATE VIEW finance.vw_financial_period_bank_reconciliation AS
 SELECT fpc.period_closure_id,
    fpc.closure_reference,
    rc.checklist_id,
    rc.control_reference,
    rc.control_name,
    count(DISTINCT r.statement_reference) AS statements_in_period,
    count(DISTINCT r.statement_reference) FILTER (WHERE (r.reconciliation_readiness = 'READY FOR CLOSURE'::text)) AS ready_statements,
    count(DISTINCT r.statement_reference) FILTER (WHERE (r.reconciliation_readiness <> 'READY FOR CLOSURE'::text)) AS statements_requiring_review,
        CASE
            WHEN (count(DISTINCT r.statement_reference) = 0) THEN 'NO STATEMENTS FOUND'::text
            WHEN (count(DISTINCT r.statement_reference) FILTER (WHERE (r.reconciliation_readiness <> 'READY FOR CLOSURE'::text)) > 0) THEN 'REQUIRES REVIEW'::text
            ELSE 'READY FOR REVIEW'::text
        END AS bank_control_result
   FROM ((finance.financial_period_closures fpc
     JOIN finance.financial_period_reconciliation_checklist rc ON (((rc.period_closure_id = fpc.period_closure_id) AND ((rc.control_reference)::text = 'MEC-001'::text))))
     LEFT JOIN finance.vw_bank_reconciliation_readiness r ON (((r.statement_reference)::text IN ( SELECT DISTINCT bst.statement_reference
           FROM finance.bank_statement_transactions bst
          WHERE ((bst.transaction_date >= fpc.period_start) AND (bst.transaction_date <= fpc.period_end))))))
  GROUP BY fpc.period_closure_id, fpc.closure_reference, rc.checklist_id, rc.control_reference, rc.control_name;
