CREATE VIEW inventory.vw_low_stock AS
SELECT
    item_name,
    item_code,
    minimum_stock_level,
    stock_quantity,
    stock_unit
FROM (
    SELECT
        i.item_name,
        i.item_code,
        i.minimum_stock_level,
        sb.quantity_available AS stock_quantity,
        u.unit_code AS stock_unit
    FROM inventory.items i
    JOIN inventory.stock_balances sb
        ON (i.item_id = sb.item_id)
    JOIN inventory.units_of_measure u
        ON (i.stock_unit_id = u.unit_id)
) stock
WHERE (stock_quantity <= minimum_stock_level);

ALTER VIEW inventory.vw_low_stock OWNER TO postgres;