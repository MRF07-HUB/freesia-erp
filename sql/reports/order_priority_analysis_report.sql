-- FREESIA ERP
-- Report 38: Order Priority Analysis
-- Reviews order priority levels, reasons and review activity.

SELECT
    priority_id,
    order_id,
    priority_level,
    priority_reason,
    assigned_by,
    assigned_at,
    reviewed_by,
    review_date,

    CASE
        WHEN priority_level ILIKE '%urgent%'
          OR priority_level ILIKE '%critical%'
            THEN 'HIGH PRIORITY'
        WHEN priority_level ILIKE '%high%'
            THEN 'ELEVATED PRIORITY'
        WHEN priority_level ILIKE '%normal%'
          OR priority_level ILIKE '%medium%'
            THEN 'STANDARD PRIORITY'
        WHEN priority_level ILIKE '%low%'
            THEN 'LOW PRIORITY'
        ELSE 'REQUIRES REVIEW'
    END AS priority_category,

    CASE
        WHEN reviewed_by IS NOT NULL
         AND review_date IS NOT NULL
            THEN 'REVIEWED'
        WHEN reviewed_by IS NULL
         AND review_date IS NULL
            THEN 'AWAITING REVIEW'
        ELSE 'INCOMPLETE REVIEW RECORD'
    END AS review_status,

    ROUND(
        (
            EXTRACT(
                EPOCH FROM (review_date - assigned_at)
            ) / 3600.0
        )::numeric,
        2
    ) AS review_hours

FROM sales.order_priorities

ORDER BY
    assigned_at DESC NULLS LAST,
    priority_id DESC;
