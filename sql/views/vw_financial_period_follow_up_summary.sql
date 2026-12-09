
CREATE VIEW finance.vw_financial_period_follow_up_summary AS
 SELECT c.closure_reference,
    f.assigned_to,
    (((e.first_name)::text || ' '::text) || (e.last_name)::text) AS assigned_employee,
    count(*) AS total_follow_ups,
    count(*) FILTER (WHERE ((f.follow_up_status)::text = 'Open'::text)) AS open_follow_ups,
    count(*) FILTER (WHERE ((f.follow_up_status)::text = 'In Progress'::text)) AS in_progress_follow_ups,
    count(*) FILTER (WHERE ((f.follow_up_status)::text = 'Resolved'::text)) AS resolved_follow_ups,
    count(*) FILTER (WHERE ((f.follow_up_status)::text = 'Closed'::text)) AS closed_follow_ups,
    count(*) FILTER (WHERE ((f.priority)::text = 'Critical'::text)) AS critical_issues,
    count(*) FILTER (WHERE ((f.priority)::text = 'High'::text)) AS high_priority_issues,
    count(*) FILTER (WHERE ((f.due_date < CURRENT_DATE) AND ((f.follow_up_status)::text = ANY ((ARRAY['Open'::character varying, 'In Progress'::character varying])::text[])))) AS overdue_follow_ups
   FROM ((finance.financial_period_follow_ups f
     JOIN finance.financial_period_closures c ON ((c.period_closure_id = f.period_closure_id)))
     JOIN core.employees e ON ((e.employee_id = f.assigned_to)))
  GROUP BY c.closure_reference, f.assigned_to, e.first_name, e.last_name;
