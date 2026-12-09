
CREATE VIEW finance.vw_financial_period_checklist_progress AS
 SELECT fpc.period_closure_id,
    fpc.closure_reference,
    fpc.period_start,
    fpc.period_end,
    fpc.closure_status,
    count(rc.checklist_id) AS total_controls,
    count(*) FILTER (WHERE ((rc.completion_status)::text = 'Completed'::text)) AS completed_controls,
    count(*) FILTER (WHERE ((rc.completion_status)::text = 'Pending'::text)) AS pending_controls,
    count(*) FILTER (WHERE ((rc.completion_status)::text = 'In Progress'::text)) AS in_progress_controls,
    count(*) FILTER (WHERE ((rc.completion_status)::text = 'Requires Attention'::text)) AS attention_required,
    count(*) FILTER (WHERE ((rc.completion_status)::text = 'Not Applicable'::text)) AS not_applicable_controls,
    round(((100.0 * (count(*) FILTER (WHERE ((rc.completion_status)::text = ANY ((ARRAY['Completed'::character varying, 'Not Applicable'::character varying])::text[]))))::numeric) / (NULLIF(count(rc.checklist_id), 0))::numeric), 2) AS completion_percentage
   FROM (finance.financial_period_closures fpc
     LEFT JOIN finance.financial_period_reconciliation_checklist rc ON ((rc.period_closure_id = fpc.period_closure_id)))
  GROUP BY fpc.period_closure_id, fpc.closure_reference, fpc.period_start, fpc.period_end, fpc.closure_status;
