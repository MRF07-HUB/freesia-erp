-- FREESIA ERP
-- Report 39: Order Source Analysis
-- Analyses where customer orders originate and how they are recorded.

SELECT
    order_source_id,
    order_id,
    source_channel,
    referral_details,
    recorded_by,
    recorded_at,

    CASE
        WHEN source_channel ILIKE '%website%'
            THEN 'ONLINE'
        WHEN source_channel ILIKE '%social%'
            THEN 'SOCIAL MEDIA'
        WHEN source_channel ILIKE '%phone%'
            THEN 'DIRECT PHONE'
        WHEN source_channel ILIKE '%walk%'
            THEN 'WALK-IN'
        WHEN source_channel ILIKE '%referral%'
            THEN 'REFERRAL'
        WHEN source_channel ILIKE '%whatsapp%'
            THEN 'MESSAGING'
        ELSE 'OTHER / REVIEW'
    END AS source_category,

    CASE
        WHEN referral_details IS NOT NULL
         AND TRIM(referral_details) <> ''
            THEN 'REFERRAL DETAILS PROVIDED'
        ELSE 'NO REFERRAL DETAILS'
    END AS referral_detail_status,

    COUNT(*) OVER (
        PARTITION BY source_channel
    ) AS orders_from_source,

    COUNT(*) OVER () AS total_recorded_orders

FROM sales.order_sources

ORDER BY
    recorded_at DESC NULLS LAST,
    order_source_id DESC;
