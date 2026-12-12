
-- FREESIA ERP
-- Management Production Report
-- Gives management an overview of production orders,
-- recipes, planned output and actual production results.

SELECT
    production_order_id,
    order_reference,
    recipe_name,

    planned_quantity,
    actual_quantity,
    quantity_variance,

    production_status,
    actual_completion_date,

    CASE
        WHEN production_status = 'Completed'
             AND quantity_variance = 0
            THEN 'COMPLETED AS PLANNED'
        WHEN production_status = 'Completed'
             AND quantity_variance < 0
            THEN 'PRODUCTION SHORTFALL'
        WHEN production_status = 'Completed'
             AND quantity_variance > 0
            THEN 'PRODUCTION ABOVE PLAN'
        WHEN production_status <> 'Completed'
            THEN 'NOT YET COMPLETED'
        ELSE 'REVIEW REQUIRED'
    END AS management_production_status

FROM production.vw_management_production_report

ORDER BY
    actual_completion_date DESC NULLS LAST,
    production_order_id;
