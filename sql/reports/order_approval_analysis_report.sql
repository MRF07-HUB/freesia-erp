-- FREESIA ERP
-- Report 33: Order Approval Analysis
-- Tracks order approval requests, approvers,
-- decisions and approval turnaround time.

SELECT
    approval_id,
    order_id,
    approval_type,
    requested_by,
    approver_id,
    approval_status,
    request_reason,
    approval_comments,
    requested_at,
    decided_at,

    CASE
        WHEN decided_at IS NOT NULL
        THEN ROUND(
            (
                EXTRACT(
                    EPOCH FROM (decided_at - requested_at)
                ) / 3600.0
            )::numeric,
            2
        )
        ELSE NULL
    END AS approval_hours,

    CASE
        WHEN approval_status ILIKE '%reject%'
            THEN 'REJECTED'
        WHEN approval_status ILIKE '%pending%'
            THEN 'AWAITING APPROVAL'
        WHEN approval_status ILIKE '%approved%'
            THEN 'APPROVED'
        ELSE 'REQUIRES REVIEW'
    END AS approval_review_status,

    CASE
        WHEN request_reason IS NULL
             OR TRIM(request_reason) = ''
            THEN 'REASON NOT PROVIDED'
        ELSE 'REASON RECORDED'
    END AS request_reason_status

FROM sales.order_approvals

ORDER BY
    requested_at DESC,
    approval_id DESC;
