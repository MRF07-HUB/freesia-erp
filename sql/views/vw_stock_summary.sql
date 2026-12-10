CREATE VIEW inventory.vw_stock_summary AS
SELECT
    i.item_name,
    u.unit_code,
    w.warehouse_name,
    sl.location_name,
    sb.quantity_on_hand,
    sb.quantity_reserved,
    sb.quantity_available
FROM inventory.stock_balances sb
JOIN inventory.items i
    ON (sb.item_id = i.item_id)
JOIN inventory.units_of_measure u
    ON (i.stock_unit_id = u.unit_id)
JOIN inventory.storage_locations sl
    ON (sb.storage_location_id = sl.storage_location_id)
JOIN inventory.warehouses w
    ON (sl.warehouse_id = w.warehouse_id);

ALTER VIEW inventory.vw_stock_summary OWNER TO postgres;