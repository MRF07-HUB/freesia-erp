
CREATE VIEW finance.vw_financial_period_control_audit AS
 SELECT fpc.closure_reference,
    fpc.period_start,
    fpc.period_end,
    fpc.closure_status,
    rc.checklist_id,
    rc.control_reference,
    rc.control_name,
    rc.completion_status,
    rc.review_status,
    preparer.employee_id AS preparer_id,
    (((preparer.first_name)::text || ' '::text) || (preparer.last_name)::text) AS prepared_by,
    rc.completed_at,
    rc.completion_notes,
    rc.evidence_reference,
    reviewer.employee_id AS reviewer_id,
    (((reviewer.first_name)::text || ' '::text) || (reviewer.last_name)::text) AS reviewed_by,
    rc.reviewed_at,
        CASE
            WHEN ((rc.completion_status)::text <> 'Completed'::text) THEN 'NOT COMPLETED'::text
            WHEN ((rc.review_status)::text = 'Pending'::text) THEN 'AWAITING REVIEW'::text
            WHEN ((rc.review_status)::text = 'Approved'::text) THEN 'REVIEW APPROVED'::text
            WHEN ((rc.review_status)::text = 'Rejected'::text) THEN 'REVIEW REJECTED'::text
            ELSE 'REVIEW STATUS UNKNOWN'::text
        END AS control_audit_result
   FROM (((finance.financial_period_closures fpc
     JOIN finance.financial_period_reconciliation_checklist rc ON ((rc.period_closure_id = fpc.period_closure_id)))
     LEFT JOIN core.employees preparer ON ((preparer.employee_id = rc.completed_by)))
     LEFT JOIN core.employees reviewer ON ((reviewer.employee_id = rc.reviewed_by)));
