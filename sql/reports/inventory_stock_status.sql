
-- FREESIA ERP
-- Inventory Stock Status Report
-- Identifies items at or below their minimum stock levels.

SELECT
    item_name,
    item_code,
    minimum_stock_level,
    stock_quantity,
    stock_unit,

    GREATEST(
        minimum_stock_level - stock_quantity,
        0
    ) AS stock_shortage,

    CASE
        WHEN stock_quantity <= 0
            THEN 'OUT OF STOCK'
        WHEN stock_quantity < minimum_stock_level
            THEN 'LOW STOCK'
        ELSE 'MINIMUM STOCK'
    END AS stock_alert

FROM inventory.vw_low_stock

ORDER BY
    stock_quantity ASC,
    item_name;
