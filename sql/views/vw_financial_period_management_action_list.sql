
CREATE VIEW finance.vw_financial_period_management_action_list AS
 SELECT f.follow_up_id,
    f.follow_up_reference,
    p.closure_reference,
    p.period_start,
    p.period_end,
    f.control_reference,
    f.issue_title,
    f.issue_description,
    f.priority,
    f.follow_up_status,
    f.assigned_to AS assigned_employee_id,
    assigned.first_name AS assigned_employee_first_name,
    assigned.last_name AS assigned_employee_last_name,
    f.raised_by AS raised_by_employee_id,
    raised.first_name AS raised_by_first_name,
    raised.last_name AS raised_by_last_name,
    f.due_date,
        CASE
            WHEN (f.due_date IS NULL) THEN 'No Deadline'::text
            WHEN ((f.follow_up_status)::text = 'Deferred'::text) THEN 'Deferred'::text
            WHEN ((f.follow_up_status)::text = ANY ((ARRAY['Resolved'::character varying, 'Closed'::character varying])::text[])) THEN 'Completed'::text
            WHEN (f.due_date < CURRENT_DATE) THEN 'Overdue'::text
            WHEN (f.due_date = CURRENT_DATE) THEN 'Due Today'::text
            ELSE 'On Schedule'::text
        END AS deadline_status,
    f.resolution_notes,
    f.resolution_evidence_reference,
    f.reopening_reason,
    f.created_at,
    f.updated_at
   FROM (((finance.financial_period_follow_ups f
     JOIN finance.financial_period_closures p ON ((p.period_closure_id = f.period_closure_id)))
     LEFT JOIN core.employees assigned ON ((assigned.employee_id = f.assigned_to)))
     LEFT JOIN core.employees raised ON ((raised.employee_id = f.raised_by)))
  WHERE ((f.follow_up_status)::text = ANY ((ARRAY['Open'::character varying, 'In Progress'::character varying, 'Deferred'::character varying])::text[]));
