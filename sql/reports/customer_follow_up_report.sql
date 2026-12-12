-- FREESIA ERP
-- Customer Follow-up Report
-- Tracks assigned follow-ups, deadlines and completion status.

SELECT
    follow_up_id,
    customer_id,
    order_id,
    communication_id,

    follow_up_subject,
    follow_up_details,

    assigned_to,
    due_date,
    follow_up_status,

    completed_at,
    completion_notes,
    created_at,

    CASE
        WHEN completed_at IS NOT NULL
            THEN 'COMPLETED'
        WHEN due_date < CURRENT_TIMESTAMP
         AND follow_up_status NOT ILIKE '%complete%'
            THEN 'OVERDUE'
        WHEN follow_up_status ILIKE '%pending%'
            THEN 'PENDING'
        ELSE 'REQUIRES REVIEW'
    END AS follow_up_review_status,

    CASE
        WHEN completed_at IS NOT NULL
        THEN ROUND(
            (
                EXTRACT(EPOCH FROM (completed_at - created_at))
                / 3600.0
            )::numeric,
            2
        )
        ELSE NULL
    END AS completion_hours

FROM sales.customer_follow_ups

ORDER BY
    due_date ASC NULLS LAST,
    follow_up_id;
