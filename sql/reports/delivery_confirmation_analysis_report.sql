-- FREESIA ERP
-- Report 35: Delivery Confirmation Analysis
-- Tracks delivery confirmation sources, references,
-- confirmation dates and recorded evidence.

SELECT
    confirmation_id,
    delivery_id,
    confirmation_source,
    confirmed_by_name,
    confirmation_reference,
    confirmation_date,
    confirmation_notes,
    recorded_by,

    CASE
        WHEN confirmation_reference IS NOT NULL
             AND TRIM(confirmation_reference) <> ''
            THEN 'REFERENCE PROVIDED'
        ELSE 'REFERENCE MISSING'
    END AS reference_status,

    CASE
        WHEN confirmed_by_name IS NOT NULL
             AND TRIM(confirmed_by_name) <> ''
            THEN 'CONFIRMED BY PERSON'
        ELSE 'CONFIRMER NOT RECORDED'
    END AS confirmer_status,

    COUNT(*) OVER (
        PARTITION BY delivery_id
    ) AS confirmations_for_delivery

FROM sales.delivery_confirmations

ORDER BY
    confirmation_date DESC,
    confirmation_id DESC;
