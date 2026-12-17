CREATE VIEW inventory.vw_inventory_performance AS
WITH inventory_summary AS (
    SELECT
        sb.item_id,
        sum(sb.quantity_on_hand) AS total_stock,
        sum(sb.quantity_reserved) AS reserved_stock,
        sum(sb.quantity_available) AS available_stock,
        sum(sb.quantity_on_hand) FILTER (
            WHERE (sb.storage_location_id = 7)
        ) AS quarantined_stock
    FROM inventory.stock_balances sb
    GROUP BY sb.item_id
)
SELECT
    i.item_id,
    i.item_code,
    i.item_name,
    i.is_active,
    i.minimum_stock_level,
    COALESCE(s.total_stock, (0)::numeric) AS total_stock,
    COALESCE(s.reserved_stock, (0)::numeric) AS reserved_stock,
    COALESCE(s.available_stock, (0)::numeric) AS available_stock,
    COALESCE(s.quarantined_stock, (0)::numeric) AS quarantined_stock,
    GREATEST(
        (i.minimum_stock_level - COALESCE(s.available_stock, (0)::numeric)),
        (0)::numeric
    ) AS replenishment_quantity,
    CASE
        WHEN (COALESCE(s.available_stock, (0)::numeric) = (0)::numeric)
            THEN 'OUT OF STOCK'::text
        WHEN (COALESCE(s.available_stock, (0)::numeric) < i.minimum_stock_level)
            THEN 'LOW STOCK'::text
        ELSE 'HEALTHY'::text
    END AS stock_status
FROM inventory.items i
LEFT JOIN inventory_summary s
    ON (s.item_id = i.item_id)
WHERE (i.is_active = true);

ALTER VIEW inventory.vw_inventory_performance OWNER TO postgres;
