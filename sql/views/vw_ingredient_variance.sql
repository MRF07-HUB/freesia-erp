CREATE VIEW production.vw_ingredient_variance AS
SELECT
    io.production_order_id,
    i.item_name,
    io.planned_quantity,
    io.actual_quantity,
    io.unit_id,
    (io.actual_quantity - io.planned_quantity) AS quantity_variance
FROM production.ingredient_usage io
JOIN inventory.items i
    ON (io.item_id = i.item_id);

ALTER VIEW production.vw_ingredient_variance OWNER TO postgres;