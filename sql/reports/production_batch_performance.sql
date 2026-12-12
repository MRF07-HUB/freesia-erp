
-- FREESIA ERP
-- Production Batch Performance Report
-- Combines production output, quality inspection,
-- release and storage performance.

SELECT
    pb.production_batch_id,
    pb.batch_number,
    co.order_reference,
    r.recipe_name,

    pb.planned_quantity,
    pb.actual_quantity AS quantity_produced,

    pb.actual_quantity - pb.planned_quantity
        AS quantity_variance,

    pb.production_status,

    COALESCE(q.inspection_count, 0)
        AS inspection_count,

    COALESCE(q.quantity_inspected, 0)
        AS quantity_inspected,

    COALESCE(q.quantity_passed, 0)
        AS quantity_passed,

    COALESCE(q.quantity_rejected, 0)
        AS quantity_rejected,

    COALESCE(q.quantity_released, 0)
        AS quantity_released,

    COALESCE(q.pending_release_requests, 0)
        AS pending_release_requests,

    COALESCE(q.quantity_in_quarantine, 0)
        AS quantity_in_quarantine,

    COALESCE(q.quantity_in_usable_storage, 0)
        AS quantity_in_usable_storage,

    pb.production_date,
    pb.completed_at

FROM production.production_batches pb

LEFT JOIN production.production_orders po
    ON po.production_order_id = pb.production_order_id

LEFT JOIN sales.customer_orders co
    ON co.order_id = po.order_id

LEFT JOIN production.recipes r
    ON r.recipe_id = pb.recipe_id

LEFT JOIN production.vw_production_quality_performance q
    ON q.production_batch_id = pb.production_batch_id

ORDER BY
    pb.production_date DESC,
    pb.batch_number;
