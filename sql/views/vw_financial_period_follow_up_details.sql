
CREATE VIEW finance.vw_financial_period_follow_up_details AS
 SELECT f.follow_up_reference,
    c.closure_reference,
    f.control_reference,
    f.issue_title,
    f.issue_description,
    f.priority,
    f.follow_up_status,
    (((assigned.first_name)::text || ' '::text) || (assigned.last_name)::text) AS assigned_employee,
    (((raised.first_name)::text || ' '::text) || (raised.last_name)::text) AS raised_by_employee,
    f.due_date,
        CASE
            WHEN ((f.follow_up_status)::text = ANY ((ARRAY['Resolved'::character varying, 'Closed'::character varying])::text[])) THEN 'Completed'::text
            WHEN (f.due_date < CURRENT_DATE) THEN 'Overdue'::text
            WHEN (f.due_date = CURRENT_DATE) THEN 'Due Today'::text
            ELSE 'On Schedule'::text
        END AS deadline_status,
    f.resolution_notes,
    f.resolution_evidence_reference,
    f.resolved_at,
    f.created_at,
    f.updated_at
   FROM (((finance.financial_period_follow_ups f
     JOIN finance.financial_period_closures c ON ((c.period_closure_id = f.period_closure_id)))
     JOIN core.employees assigned ON ((assigned.employee_id = f.assigned_to)))
     JOIN core.employees raised ON ((raised.employee_id = f.raised_by)));
