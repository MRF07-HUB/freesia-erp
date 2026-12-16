-- FREESIA ERP
-- Report 45: Order Tag Assignments Analysis
-- Reviews order tag assignments and assignment activity.

SELECT
    order_tag_assignment_id,
    order_id,
    tag_id,
    assigned_by,
    assigned_at,

    COUNT(*) OVER (
        PARTITION BY order_id
    ) AS tags_assigned_to_order,

    COUNT(*) OVER (
        PARTITION BY tag_id
    ) AS orders_using_tag,

    COUNT(*) OVER (
        PARTITION BY assigned_by
    ) AS assignments_by_employee,

    COUNT(*) OVER () AS total_tag_assignments

FROM sales.order_tag_assignments

ORDER BY
    assigned_at DESC NULLS LAST,
    order_tag_assignment_id DESC;
