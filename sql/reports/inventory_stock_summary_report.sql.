
-- FREESIA ERP
-- Inventory Stock Summary Report
-- Summarises stock quantities by item,
-- warehouse and storage location.

SELECT
    item_name,
    unit_code,
    warehouse_name,
    location_name,

    quantity_on_hand,
    quantity_reserved,
    quantity_available,

    CASE
        WHEN quantity_available <= 0
            THEN 'NO AVAILABLE STOCK'
        WHEN quantity_reserved > 0
            THEN 'PARTIALLY RESERVED'
        ELSE 'AVAILABLE'
    END AS stock_availability_status

FROM inventory.vw_stock_summary

ORDER BY
    warehouse_name,
    location_name,
    item_name;
