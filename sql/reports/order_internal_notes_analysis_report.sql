-- FREESIA ERP
-- Report 40: Order Internal Notes Analysis
-- Reviews internal order notes, categories and confidentiality.

SELECT
    note_id,
    order_id,
    note_category,
    note_content,
    created_by,
    created_at,
    is_confidential,

    CASE
        WHEN is_confidential = TRUE
            THEN 'CONFIDENTIAL'
        WHEN is_confidential = FALSE
            THEN 'NON-CONFIDENTIAL'
        ELSE 'REQUIRES REVIEW'
    END AS confidentiality_status,

    CASE
        WHEN note_content IS NULL
          OR TRIM(note_content) = ''
            THEN 'EMPTY NOTE'
        ELSE 'CONTENT PROVIDED'
    END AS note_content_status,

    COUNT(*) OVER (
        PARTITION BY note_category
    ) AS notes_in_category,

    COUNT(*) OVER (
        PARTITION BY order_id
    ) AS notes_for_order

FROM sales.order_internal_notes

ORDER BY
    created_at DESC NULLS LAST,
    note_id DESC;
