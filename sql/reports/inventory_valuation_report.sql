
-- FREESIA ERP
-- Inventory Valuation Report
-- Reports inventory quantities, unit costs and
-- total stock values by item, warehouse and location.

SELECT
    valuation_reference,
    valuation_date,

    item_code,
    item_name,
    category_name,

    warehouse_name,
    location_name,

    quantity_valued,
    unit_code,
    unit_cost,
    total_value,
    currency_code,

    valuation_method,
    valuation_status

FROM inventory.vw_inventory_valuation_report

ORDER BY
    total_value DESC,
    item_name,
    warehouse_name;
