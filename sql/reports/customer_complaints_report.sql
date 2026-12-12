-- FREESIA ERP
-- Customer Complaints Report

SELECT
    cc.complaint_id,
    cc.order_id,
    cc.customer_id,
    cc.complaint_category,
    cc.complaint_description,
    cc.complaint_status,
    cc.received_by,
    cc.assigned_to,
    cc.received_at,
    cc.resolved_at,

    CASE
        WHEN cc.resolved_at IS NOT NULL
        THEN ROUND(
            (
                EXTRACT(
                    EPOCH FROM (cc.resolved_at - cc.received_at)
                ) / 3600.0
            )::numeric,
            2
        )
        ELSE NULL
    END AS resolution_hours,

    cc.resolution_details

FROM sales.customer_complaints cc

ORDER BY
    cc.received_at DESC,
    cc.complaint_id DESC;
