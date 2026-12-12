
-- FREESIA ERP
-- Production Ingredient Variance Report
-- Compares planned and actual ingredient consumption
-- to identify production usage differences.

SELECT
    production_order_id,
    item_name,

    planned_quantity,
    actual_quantity,
    quantity_variance,
    unit_id,

    CASE
        WHEN quantity_variance > 0
            THEN 'EXCESS CONSUMPTION'
        WHEN quantity_variance < 0
            THEN 'LOWER THAN PLANNED'
        WHEN quantity_variance = 0
            THEN 'AS PLANNED'
        ELSE 'NOT AVAILABLE'
    END AS consumption_status

FROM production.vw_ingredient_variance

ORDER BY
    ABS(quantity_variance) DESC,
    production_order_id,
    item_name;
