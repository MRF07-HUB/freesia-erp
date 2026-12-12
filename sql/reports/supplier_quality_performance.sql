
-- FREESIA ERP
-- Supplier Quality Performance Report
-- Measures supplier acceptance rates separately by unit of measure.
-- Only posted goods receipts are included.

WITH receipt_summary AS (
    SELECT
        gri.purchase_order_item_id,
        SUM(gri.received_quantity) AS total_received,
        SUM(gri.accepted_quantity) AS total_accepted,
        SUM(gri.rejected_quantity) AS total_rejected
    FROM inventory.goods_receipt_items gri
    JOIN inventory.goods_receipts gr
        ON gr.goods_receipt_id = gri.goods_receipt_id
    WHERE gr.posting_status::text = 'Posted'
    GROUP BY gri.purchase_order_item_id
)

SELECT
    po.supplier_id,
    s.supplier_name,
    poi.unit_of_measure,
    COUNT(DISTINCT po.purchase_order_id) AS purchase_order_count,
    COUNT(poi.purchase_order_item_id) AS purchase_order_line_count,
    SUM(poi.ordered_quantity) AS total_ordered,
    SUM(COALESCE(rs.total_received, 0)) AS total_received,
    SUM(COALESCE(rs.total_accepted, 0)) AS total_accepted,
    SUM(COALESCE(rs.total_rejected, 0)) AS total_rejected,

    ROUND(
        (
            SUM(COALESCE(rs.total_accepted, 0)) * 100.0
            / NULLIF(SUM(COALESCE(rs.total_received, 0)), 0)
        )::numeric,
        2
    ) AS acceptance_rate,

    CASE
        WHEN SUM(COALESCE(rs.total_received, 0)) = 0
            THEN 'NO DELIVERY HISTORY'
        WHEN (
            SUM(COALESCE(rs.total_accepted, 0)) * 100.0
            / NULLIF(SUM(COALESCE(rs.total_received, 0)), 0)
        ) >= 99
            THEN 'EXCELLENT'
        WHEN (
            SUM(COALESCE(rs.total_accepted, 0)) * 100.0
            / NULLIF(SUM(COALESCE(rs.total_received, 0)), 0)
        ) >= 97
            THEN 'GOOD'
        ELSE 'NEEDS IMPROVEMENT'
    END AS supplier_quality_rating

FROM finance.purchase_order_items poi
JOIN finance.purchase_orders po
    ON po.purchase_order_id = poi.purchase_order_id
JOIN finance.suppliers s
    ON s.supplier_id = po.supplier_id
LEFT JOIN receipt_summary rs
    ON rs.purchase_order_item_id = poi.purchase_order_item_id

GROUP BY
    po.supplier_id,
    s.supplier_name,
    poi.unit_of_measure

ORDER BY
    s.supplier_name,
    poi.unit_of_measure;
