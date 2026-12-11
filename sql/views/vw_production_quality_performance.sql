CREATE VIEW production.vw_production_quality_performance AS
WITH quality_summary AS (
    SELECT
        quality_inspections.production_batch_id,
        count(quality_inspections.inspection_id) AS inspection_count,
        sum(quality_inspections.quantity_inspected) AS total_inspected,
        sum(quality_inspections.quantity_passed) AS total_passed,
        sum(quality_inspections.quantity_rejected) AS total_rejected
    FROM production.quality_inspections
    GROUP BY quality_inspections.production_batch_id
),
release_summary AS (
    SELECT
        quality_releases.production_batch_id,
        sum(
            CASE
                WHEN ((quality_releases.release_status)::text = 'Released'::text)
                    THEN quality_releases.requested_quantity
                ELSE (0)::numeric
            END
        ) AS total_released,
        count(*) FILTER (
            WHERE ((quality_releases.release_status)::text = 'Pending'::text)
        ) AS pending_release_requests
    FROM inventory.quality_releases
    GROUP BY quality_releases.production_batch_id
),
storage_summary AS (
    SELECT
        sb.production_batch_id,
        sum(
            CASE
                WHEN (bs.storage_location_id = 7) THEN bs.quantity_stored
                ELSE (0)::numeric
            END
        ) AS quarantined_quantity,
        sum(
            CASE
                WHEN (bs.storage_location_id = 3) THEN bs.quantity_stored
                ELSE (0)::numeric
            END
        ) AS usable_storage_quantity
    FROM inventory.stock_batches sb
    JOIN inventory.batch_storage bs
        ON (bs.batch_id = sb.batch_id)
    GROUP BY sb.production_batch_id
)
SELECT
    pb.production_batch_id,
    pb.batch_number,
    pb.production_status,
    pb.actual_quantity AS quantity_produced,
    COALESCE(qs.inspection_count, (0)::bigint) AS inspection_count,
    COALESCE(qs.total_inspected, (0)::numeric) AS quantity_inspected,
    COALESCE(qs.total_passed, (0)::numeric) AS quantity_passed,
    COALESCE(qs.total_rejected, (0)::numeric) AS quantity_rejected,
    COALESCE(rs.total_released, (0)::numeric) AS quantity_released,
    COALESCE(rs.pending_release_requests, (0)::bigint) AS pending_release_requests,
    COALESCE(ss.quarantined_quantity, (0)::numeric) AS quantity_in_quarantine,
    COALESCE(ss.usable_storage_quantity, (0)::numeric) AS quantity_in_usable_storage
FROM production.production_batches pb
LEFT JOIN quality_summary qs
    ON (qs.production_batch_id = pb.production_batch_id)
LEFT JOIN release_summary rs
    ON (rs.production_batch_id = pb.production_batch_id)
LEFT JOIN storage_summary ss
    ON (ss.production_batch_id = pb.production_batch_id);

ALTER VIEW production.vw_production_quality_performance OWNER TO postgres;