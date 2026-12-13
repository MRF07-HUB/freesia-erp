-- FREESIA ERP
-- Report 41: Order Documents Analysis
-- Reviews uploaded order documents, document types and availability.

SELECT
    document_id,
    order_id,
    document_name,
    document_type,
    file_location,
    uploaded_by,
    uploaded_at,
    document_description,
    is_active,

    CASE
        WHEN is_active = TRUE
            THEN 'ACTIVE DOCUMENT'
        WHEN is_active = FALSE
            THEN 'INACTIVE DOCUMENT'
        ELSE 'REQUIRES REVIEW'
    END AS document_status,

    CASE
        WHEN file_location IS NULL
          OR TRIM(file_location) = ''
            THEN 'FILE LOCATION MISSING'
        ELSE 'FILE LOCATION PROVIDED'
    END AS file_location_status,

    CASE
        WHEN document_name IS NULL
          OR TRIM(document_name) = ''
            THEN 'DOCUMENT NAME MISSING'
        ELSE 'DOCUMENT NAME PROVIDED'
    END AS document_name_status,

    COUNT(*) OVER (
        PARTITION BY document_type
    ) AS documents_by_type,

    COUNT(*) OVER (
        PARTITION BY order_id
    ) AS documents_for_order

FROM sales.order_documents

ORDER BY
    uploaded_at DESC NULLS LAST,
    document_id DESC;
