-- FREESIA ERP
-- Report 46: Order Tags Analysis
-- Reviews available order tags and their activation status.

SELECT
    tag_id,
    tag_name,
    tag_description,
    is_active,
    created_at,

    CASE
        WHEN is_active = TRUE
            THEN 'ACTIVE TAG'
        WHEN is_active = FALSE
            THEN 'INACTIVE TAG'
        ELSE 'REQUIRES REVIEW'
    END AS tag_status,

    CASE
        WHEN tag_name IS NULL
          OR TRIM(tag_name) = ''
            THEN 'TAG NAME MISSING'
        ELSE 'TAG NAME PROVIDED'
    END AS tag_name_status,

    COUNT(*) OVER (
        PARTITION BY is_active
    ) AS tags_by_status,

    COUNT(*) OVER () AS total_tags

FROM sales.order_tags

ORDER BY
    is_active DESC NULLS LAST,
    tag_name ASC;
