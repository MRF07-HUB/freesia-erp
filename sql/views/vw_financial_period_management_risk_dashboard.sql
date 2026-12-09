
CREATE VIEW finance.vw_financial_period_management_risk_dashboard AS
 SELECT p.period_closure_id,
    p.closure_reference,
    p.period_start,
    p.period_end,
    p.closure_status,
    count(f.follow_up_id) AS total_follow_ups,
    count(f.follow_up_id) FILTER (WHERE ((f.follow_up_status)::text = ANY ((ARRAY['Open'::character varying, 'In Progress'::character varying])::text[]))) AS total_outstanding_risks,
    count(f.follow_up_id) FILTER (WHERE (((f.priority)::text = 'Critical'::text) AND ((f.follow_up_status)::text = ANY ((ARRAY['Open'::character varying, 'In Progress'::character varying])::text[])))) AS critical_outstanding_risks,
    count(f.follow_up_id) FILTER (WHERE (((f.priority)::text = 'High'::text) AND ((f.follow_up_status)::text = ANY ((ARRAY['Open'::character varying, 'In Progress'::character varying])::text[])))) AS high_outstanding_risks,
    count(f.follow_up_id) FILTER (WHERE (((f.priority)::text = 'Medium'::text) AND ((f.follow_up_status)::text = ANY ((ARRAY['Open'::character varying, 'In Progress'::character varying])::text[])))) AS medium_outstanding_risks,
    count(f.follow_up_id) FILTER (WHERE (((f.priority)::text = 'Low'::text) AND ((f.follow_up_status)::text = ANY ((ARRAY['Open'::character varying, 'In Progress'::character varying])::text[])))) AS low_outstanding_risks,
    count(f.follow_up_id) FILTER (WHERE ((f.follow_up_status)::text = 'Open'::text)) AS open_risks,
    count(f.follow_up_id) FILTER (WHERE ((f.follow_up_status)::text = 'In Progress'::text)) AS risks_under_investigation,
    count(f.follow_up_id) FILTER (WHERE ((f.follow_up_status)::text = 'Deferred'::text)) AS deferred_risks,
    count(f.follow_up_id) FILTER (WHERE ((f.follow_up_status)::text = ANY ((ARRAY['Resolved'::character varying, 'Closed'::character varying])::text[]))) AS resolved_or_closed_risks,
    count(f.follow_up_id) FILTER (WHERE (((f.follow_up_status)::text = ANY ((ARRAY['Open'::character varying, 'In Progress'::character varying])::text[])) AND (f.due_date < CURRENT_DATE))) AS overdue_risks,
    count(f.follow_up_id) FILTER (WHERE (((f.follow_up_status)::text = ANY ((ARRAY['Open'::character varying, 'In Progress'::character varying])::text[])) AND (f.due_date = CURRENT_DATE))) AS risks_due_today,
    count(f.follow_up_id) FILTER (WHERE (((f.follow_up_status)::text = ANY ((ARRAY['Open'::character varying, 'In Progress'::character varying])::text[])) AND (f.due_date > CURRENT_DATE))) AS risks_with_future_deadlines,
    CURRENT_TIMESTAMP AS report_generated_at
   FROM (finance.financial_period_closures p
     LEFT JOIN finance.financial_period_follow_ups f ON ((f.period_closure_id = p.period_closure_id)))
  GROUP BY p.period_closure_id, p.closure_reference, p.period_start, p.period_end, p.closure_status;
