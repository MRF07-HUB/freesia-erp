CREATE VIEW inventory.vw_inventory_valuation_report AS
SELECT
    iv.valuation_reference,
    iv.valuation_date,
    i.item_id,
    i.item_code,
    i.item_name,
    cat.category_name,
    w.warehouse_name,
    sl.location_name,
    iv.quantity_valued,
    u.unit_code,
    iv.unit_cost,
    iv.total_value,
    c.currency_code,
    iv.valuation_method,
    iv.valuation_status
FROM inventory.inventory_valuations iv
JOIN inventory.items i
    ON (i.item_id = iv.item_id)
JOIN inventory.item_categories cat
    ON (cat.category_id = i.category_id)
JOIN inventory.storage_locations sl
    ON (sl.storage_location_id = iv.storage_location_id)
JOIN inventory.warehouses w
    ON (w.warehouse_id = sl.warehouse_id)
JOIN inventory.units_of_measure u
    ON (u.unit_id = i.stock_unit_id)
JOIN finance.currencies c
    ON (c.currency_id = iv.currency_id);

ALTER VIEW inventory.vw_inventory_valuation_report OWNER TO postgres;