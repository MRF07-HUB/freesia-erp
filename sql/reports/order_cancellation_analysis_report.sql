-- FREESIA ERP
-- Report 27: Order Cancellation Analysis
-- Tracks cancellation reasons, approval decisions
-- and approval turnaround time.

SELECT
    cancellation_id,
    order_id,
    cancellation_reason,
    requested_by,
    approval_status,
    approved_by,
    request_date,
    approval_date,

    CASE
        WHEN approval_date IS NOT NULL
        THEN ROUND(
            (
                EXTRACT(
                    EPOCH FROM (approval_date - request_date)
                ) / 3600.0
            )::numeric,
            2
        )
        ELSE NULL
    END AS approval_hours,

    approval_comments,

    CASE
        WHEN approval_status ILIKE '%reject%'
            THEN 'REJECTED'
        WHEN approval_status ILIKE '%pending%'
            THEN 'AWAITING APPROVAL'
        WHEN approval_status ILIKE '%approved%'
            THEN 'APPROVED'
        ELSE 'REQUIRES REVIEW'
    END AS cancellation_review_status

FROM sales.order_cancellations

ORDER BY
    request_date DESC,
    cancellation_id DESC;
