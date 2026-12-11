CREATE VIEW production.vw_management_production_report AS
SELECT
    po.production_order_id,
    co.order_reference,
    r.recipe_name,
    po.planned_quantity,
    po.actual_quantity,
    po.production_status,
    (po.actual_quantity - po.planned_quantity) AS quantity_variance,
    po.actual_completion_date
FROM production.production_orders po
JOIN sales.customer_orders co
    ON (co.order_id = po.order_id)
JOIN production.recipes r
    ON (r.recipe_id = po.recipe_id);

ALTER VIEW production.vw_management_production_report OWNER TO postgres;