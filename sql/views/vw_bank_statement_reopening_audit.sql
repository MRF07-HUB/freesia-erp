
CREATE VIEW finance.vw_bank_statement_reopening_audit AS
 SELECT br.reopening_id,
    br.statement_reference,
    br.reopening_reason,
    br.approval_status,
    concat_ws(' '::text, requester.first_name, requester.last_name) AS requested_by_employee,
    concat_ws(' '::text, approver.first_name, approver.last_name) AS approved_by_employee,
    br.approval_notes,
    br.requested_at,
    br.approved_at,
    bsc.closure_status AS current_statement_status
   FROM (((finance.bank_statement_reopenings br
     JOIN core.employees requester ON ((requester.employee_id = br.requested_by)))
     LEFT JOIN core.employees approver ON ((approver.employee_id = br.approved_by)))
     JOIN finance.bank_statement_closures bsc ON (((bsc.statement_reference)::text = (br.statement_reference)::text)));

ALTER VIEW finance.vw_bank_statement_reopening_audit OWNER TO postgres;
