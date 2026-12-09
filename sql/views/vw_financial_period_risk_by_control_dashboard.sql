
CREATE VIEW finance.vw_financial_period_risk_by_control_dashboard AS
 SELECT p.period_closure_id,
    p.closure_reference,
    f.control_reference,
    count(*) AS total_follow_ups,
    count(*) FILTER (WHERE ((f.follow_up_status)::text = ANY ((ARRAY['Open'::character varying, 'In Progress'::character varying])::text[]))) AS outstanding_issues,
    count(*) FILTER (WHERE (((f.priority)::text = 'Critical'::text) AND ((f.follow_up_status)::text = ANY ((ARRAY['Open'::character varying, 'In Progress'::character varying])::text[])))) AS critical_issues,
    count(*) FILTER (WHERE (((f.priority)::text = 'High'::text) AND ((f.follow_up_status)::text = ANY ((ARRAY['Open'::character varying, 'In Progress'::character varying])::text[])))) AS high_issues,
    count(*) FILTER (WHERE (((f.priority)::text = 'Medium'::text) AND ((f.follow_up_status)::text = ANY ((ARRAY['Open'::character varying, 'In Progress'::character varying])::text[])))) AS medium_issues,
    count(*) FILTER (WHERE (((f.priority)::text = 'Low'::text) AND ((f.follow_up_status)::text = ANY ((ARRAY['Open'::character varying, 'In Progress'::character varying])::text[])))) AS low_issues,
    count(*) FILTER (WHERE ((f.follow_up_status)::text = 'In Progress'::text)) AS issues_under_investigation,
    count(*) FILTER (WHERE (((f.follow_up_status)::text = ANY ((ARRAY['Open'::character varying, 'In Progress'::character varying])::text[])) AND (f.due_date < CURRENT_DATE))) AS overdue_issues,
    count(*) FILTER (WHERE ((f.follow_up_status)::text = ANY ((ARRAY['Resolved'::character varying, 'Closed'::character varying])::text[]))) AS resolved_or_closed_issues,
    round(((100.0 * (count(*) FILTER (WHERE ((f.follow_up_status)::text = ANY ((ARRAY['Open'::character varying, 'In Progress'::character varying])::text[]))))::numeric) / (NULLIF(count(*), 0))::numeric), 2) AS outstanding_issue_percentage
   FROM (finance.financial_period_follow_ups f
     JOIN finance.financial_period_closures p ON ((p.period_closure_id = f.period_closure_id)))
  GROUP BY p.period_closure_id, p.closure_reference, f.control_reference;
