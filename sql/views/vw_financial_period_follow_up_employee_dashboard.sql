
CREATE VIEW finance.vw_financial_period_follow_up_employee_dashboard AS
 SELECT f.period_closure_id,
    p.closure_reference,
    f.assigned_to AS employee_id,
    e.first_name,
    e.last_name,
    count(*) AS total_assigned_follow_ups,
    count(*) FILTER (WHERE ((f.follow_up_status)::text = 'Open'::text)) AS open_follow_ups,
    count(*) FILTER (WHERE ((f.follow_up_status)::text = 'In Progress'::text)) AS in_progress_follow_ups,
    count(*) FILTER (WHERE ((f.follow_up_status)::text = 'Resolved'::text)) AS resolved_follow_ups,
    count(*) FILTER (WHERE ((f.follow_up_status)::text = 'Closed'::text)) AS closed_follow_ups,
    count(*) FILTER (WHERE ((f.follow_up_status)::text = 'Deferred'::text)) AS deferred_follow_ups,
    count(*) FILTER (WHERE (((f.priority)::text = 'Critical'::text) AND ((f.follow_up_status)::text = ANY ((ARRAY['Open'::character varying, 'In Progress'::character varying])::text[])))) AS critical_outstanding,
    count(*) FILTER (WHERE (((f.priority)::text = 'High'::text) AND ((f.follow_up_status)::text = ANY ((ARRAY['Open'::character varying, 'In Progress'::character varying])::text[])))) AS high_outstanding,
    count(*) FILTER (WHERE (((f.follow_up_status)::text = ANY ((ARRAY['Open'::character varying, 'In Progress'::character varying])::text[])) AND (f.due_date < CURRENT_DATE))) AS overdue_follow_ups,
    min(f.due_date) FILTER (WHERE (((f.follow_up_status)::text = ANY ((ARRAY['Open'::character varying, 'In Progress'::character varying])::text[])) AND (f.due_date >= CURRENT_DATE))) AS next_due_date,
    CURRENT_TIMESTAMP AS report_generated_at
   FROM ((finance.financial_period_follow_ups f
     JOIN finance.financial_period_closures p ON ((p.period_closure_id = f.period_closure_id)))
     JOIN core.employees e ON ((e.employee_id = f.assigned_to)))
  GROUP BY f.period_closure_id, p.closure_reference, f.assigned_to, e.first_name, e.last_name;
