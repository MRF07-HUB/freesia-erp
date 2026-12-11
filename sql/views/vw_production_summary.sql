CREATE VIEW production.vw_production_summary AS
SELECT
    production_order_id,
    order_id,
    planned_quantity,
    actual_quantity,
    production_status,
    (actual_quantity - planned_quantity) AS quantity_variance,
    planned_start_date,
    planned_completion_date
FROM production.production_orders;

ALTER VIEW production.vw_production_summary OWNER TO postgres;