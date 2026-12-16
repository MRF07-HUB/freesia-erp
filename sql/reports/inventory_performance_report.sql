
-- FREESIA ERP
-- Inventory Performance Report
-- Reviews stock availability, reservations,
-- quarantine quantities and replenishment requirements.

SELECT
    item_id,
    item_code,
    item_name,
    is_active,

    minimum_stock_level,
    total_stock,
    reserved_stock,
    available_stock,
    quarantined_stock,
    replenishment_quantity,

    stock_status,

    CASE
        WHEN NOT is_active
            THEN 'INACTIVE ITEM'
        WHEN available_stock <= 0
            THEN 'NO AVAILABLE STOCK'
        WHEN replenishment_quantity > 0
            THEN 'REPLENISHMENT REQUIRED'
        WHEN quarantined_stock > 0
            THEN 'QUALITY HOLD'
        ELSE 'STOCK AVAILABLE'
    END AS inventory_alert

FROM inventory.vw_inventory_performance

ORDER BY
    replenishment_quantity DESC,
    available_stock ASC,
    item_name;
