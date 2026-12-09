
CREATE VIEW finance.vw_bank_statement_closure_audit_history AS
 SELECT bsc.closure_id,
    bsc.statement_reference,
    bsc.bank_account_reference,
    1 AS closure_cycle,
    'Original Closure'::text AS closure_event,
    bsc.closure_status AS current_statement_status,
    bsc.total_transactions,
    bsc.matched_transactions,
    bsc.discrepancy_transactions,
    bsc.unmatched_transactions,
    bsc.total_debits,
    bsc.total_credits,
    bsc.net_bank_movement,
    concat_ws(' '::text, e.first_name, e.last_name) AS closed_by_employee,
    bsc.closure_notes,
    bsc.closed_at
   FROM (finance.bank_statement_closures bsc
     JOIN core.employees e ON ((e.employee_id = bsc.closed_by)))
UNION ALL
 SELECT bsc.closure_id,
    bsc.statement_reference,
    bsc.bank_account_reference,
    bcc.cycle_number AS closure_cycle,
    'Reclosure'::text AS closure_event,
    bsc.closure_status AS current_statement_status,
    bcc.total_transactions,
    bcc.matched_transactions,
    bcc.discrepancy_transactions,
    bcc.unmatched_transactions,
    bcc.total_debits,
    bcc.total_credits,
    bcc.net_bank_movement,
    concat_ws(' '::text, e.first_name, e.last_name) AS closed_by_employee,
    bcc.closure_notes,
    bcc.closed_at
   FROM ((finance.bank_statement_closure_cycles bcc
     JOIN finance.bank_statement_closures bsc ON ((bsc.closure_id = bcc.closure_id)))
     JOIN core.employees e ON ((e.employee_id = bcc.closed_by)));

ALTER VIEW finance.vw_bank_statement_closure_audit_history OWNER TO postgres;
