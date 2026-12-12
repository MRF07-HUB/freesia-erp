
-- FREESIA ERP
-- Finance Period Close Status Report
-- Summarises financial period closure progress,
-- outstanding controls and follow-up risks.

SELECT
    closure_reference,
    period_start,
    period_end,
    closure_status,

    total_controls,
    completed_controls,
    pending_controls,
    in_progress_controls,
    attention_required,
    not_applicable_controls,

    completion_percentage,

    total_follow_ups,
    open_follow_ups,
    in_progress_follow_ups,
    resolved_follow_ups,
    closed_follow_ups,
    deferred_follow_ups,

    critical_outstanding,
    high_outstanding,
    overdue_follow_ups,

    CASE
        WHEN critical_outstanding > 0
            THEN 'CRITICAL RISK'
        WHEN overdue_follow_ups > 0
            THEN 'OVERDUE ACTIONS'
        WHEN pending_controls > 0
          OR attention_required > 0
            THEN 'FOLLOW-UP REQUIRED'
        WHEN completion_percentage = 100
            THEN 'FULLY COMPLETED'
        ELSE 'IN PROGRESS'
    END AS closure_risk_status,

    report_generated_at

FROM finance.vw_financial_period_close_management_dashboard

ORDER BY
    period_start DESC,
    closure_reference;
