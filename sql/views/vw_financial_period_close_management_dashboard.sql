
CREATE VIEW finance.vw_financial_period_close_management_dashboard AS
 WITH follow_up_summary AS (
         SELECT financial_period_follow_ups.period_closure_id,
            count(*) AS total_follow_ups,
            count(*) FILTER (WHERE ((financial_period_follow_ups.follow_up_status)::text = 'Open'::text)) AS open_follow_ups,
            count(*) FILTER (WHERE ((financial_period_follow_ups.follow_up_status)::text = 'In Progress'::text)) AS in_progress_follow_ups,
            count(*) FILTER (WHERE ((financial_period_follow_ups.follow_up_status)::text = 'Resolved'::text)) AS resolved_follow_ups,
            count(*) FILTER (WHERE ((financial_period_follow_ups.follow_up_status)::text = 'Closed'::text)) AS closed_follow_ups,
            count(*) FILTER (WHERE ((financial_period_follow_ups.follow_up_status)::text = 'Deferred'::text)) AS deferred_follow_ups,
            count(*) FILTER (WHERE (((financial_period_follow_ups.priority)::text = 'Critical'::text) AND ((financial_period_follow_ups.follow_up_status)::text = ANY ((ARRAY['Open'::character varying, 'In Progress'::character varying])::text[])))) AS critical_outstanding,
            count(*) FILTER (WHERE (((financial_period_follow_ups.priority)::text = 'High'::text) AND ((financial_period_follow_ups.follow_up_status)::text = ANY ((ARRAY['Open'::character varying, 'In Progress'::character varying])::text[])))) AS high_outstanding,
            count(*) FILTER (WHERE (((financial_period_follow_ups.follow_up_status)::text = ANY ((ARRAY['Open'::character varying, 'In Progress'::character varying])::text[])) AND (financial_period_follow_ups.due_date < CURRENT_DATE))) AS overdue_follow_ups
           FROM finance.financial_period_follow_ups
          GROUP BY financial_period_follow_ups.period_closure_id
        )
 SELECT p.period_closure_id,
    p.closure_reference,
    p.period_start,
    p.period_end,
    p.closure_status,
    c.total_controls,
    c.completed_controls,
    c.pending_controls,
    c.in_progress_controls,
    c.attention_required,
    c.not_applicable_controls,
    c.completion_percentage,
    COALESCE(f.total_follow_ups, (0)::bigint) AS total_follow_ups,
    COALESCE(f.open_follow_ups, (0)::bigint) AS open_follow_ups,
    COALESCE(f.in_progress_follow_ups, (0)::bigint) AS in_progress_follow_ups,
    COALESCE(f.resolved_follow_ups, (0)::bigint) AS resolved_follow_ups,
    COALESCE(f.closed_follow_ups, (0)::bigint) AS closed_follow_ups,
    COALESCE(f.deferred_follow_ups, (0)::bigint) AS deferred_follow_ups,
    COALESCE(f.critical_outstanding, (0)::bigint) AS critical_outstanding,
    COALESCE(f.high_outstanding, (0)::bigint) AS high_outstanding,
    COALESCE(f.overdue_follow_ups, (0)::bigint) AS overdue_follow_ups,
    CURRENT_TIMESTAMP AS report_generated_at
   FROM ((finance.financial_period_closures p
     LEFT JOIN finance.vw_financial_period_checklist_progress c ON ((c.period_closure_id = p.period_closure_id)))
     LEFT JOIN follow_up_summary f ON ((f.period_closure_id = p.period_closure_id)));
