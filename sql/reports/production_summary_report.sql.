
-- FREESIA ERP
-- Production Summary Report
-- Compares planned and actual production quantities,
-- production variances and scheduled dates.

SELECT
    production_order_id,
    order_id,

    planned_quantity,
    actual_quantity,
    quantity_variance,

    production_status,

    planned_start_date,
    planned_completion_date,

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
            THEN 'IN PROGRESS'
        ELSE 'REVIEW REQUIRED'
    END AS production_performance

FROM production.vw_production_summary

ORDER BY
    planned_start_date DESC,
    production_order_id;
