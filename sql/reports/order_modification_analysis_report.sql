-- FREESIA ERP
-- Report 29: Order Modification Analysis
-- Tracks customer and employee modification requests,
-- additional charges and approval decisions.

SELECT
    modification_id,
    order_id,
    requested_by_customer,
    modification_description,
    additional_amount,
    approval_status,
    requested_by_employee,
    reviewed_by,
    request_date,
    review_date,

    CASE
        WHEN review_date IS NOT NULL
        THEN ROUND(
            (
                EXTRACT(
                    EPOCH FROM (review_date - request_date)
                ) / 3600.0
            )::numeric,
            2
        )
        ELSE NULL
    END AS review_hours,

    review_comments,
    approved_fields,

    CASE
        WHEN approval_status ILIKE '%reject%'
            THEN 'REJECTED'
        WHEN approval_status ILIKE '%pending%'
            THEN 'AWAITING APPROVAL'
        WHEN approval_status ILIKE '%approved%'
            THEN 'APPROVED'
        ELSE 'REQUIRES REVIEW'
    END AS modification_review_status,

    CASE
        WHEN requested_by_customer = TRUE
            THEN 'CUSTOMER REQUEST'
        WHEN requested_by_customer = FALSE
            THEN 'EMPLOYEE REQUEST'
        ELSE 'UNKNOWN REQUEST SOURCE'
    END AS request_source

FROM sales.order_modification_requests

ORDER BY
    request_date DESC,
    modification_id DESC;
