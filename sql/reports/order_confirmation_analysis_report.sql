-- FREESIA ERP
-- Report 37: Order Confirmation Analysis
-- Tracks order confirmations, confirmed amounts,
-- confirmation decisions and recording dates.

SELECT
    confirmation_id,
    order_id,
    confirmed_by,
    confirmation_status,
    confirmed_total,
    confirmation_notes,
    confirmed_at,
    created_at,

    CASE
        WHEN confirmation_status ILIKE '%confirm%'
            THEN 'CONFIRMED'
        WHEN confirmation_status ILIKE '%pending%'
            THEN 'AWAITING CONFIRMATION'
        WHEN confirmation_status ILIKE '%reject%'
            THEN 'REJECTED'
        ELSE 'REQUIRES REVIEW'
    END AS confirmation_review_status,

    CASE
        WHEN confirmed_total > 0
            THEN 'POSITIVE CONFIRMED VALUE'
        WHEN confirmed_total = 0
            THEN 'ZERO CONFIRMED VALUE'
        ELSE 'REVIEW CONFIRMED VALUE'
    END AS confirmed_value_status,

    ROUND(
        (
            EXTRACT(
                EPOCH FROM (confirmed_at - created_at)
            ) / 3600.0
        )::numeric,
        2
    ) AS confirmation_hours

FROM sales.order_confirmations

ORDER BY
    confirmed_at DESC NULLS LAST,
    confirmation_id DESC;
