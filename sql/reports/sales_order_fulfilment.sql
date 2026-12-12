
-- FREESIA ERP
-- Sales Order Fulfilment Report
-- Summarises customer orders, order values,
-- production schedules and expected delivery dates.

SELECT
    order_reference,
    customer_name,
    customer_type,
    order_date,
    order_channel,
    order_status,

    expected_production_date,
    expected_delivery_date,

    total_order_lines,
    total_quantity,
    order_value,

    CASE
        WHEN order_status IN ('Delivered', 'Completed')
            THEN 'FULFILLED'
        WHEN order_status IN ('Cancelled', 'Rejected')
            THEN 'CANCELLED'
        WHEN expected_delivery_date < CURRENT_DATE
            THEN 'DELIVERY OVERDUE'
        WHEN expected_production_date < CURRENT_DATE
             AND order_status NOT IN ('Delivered', 'Completed')
            THEN 'PRODUCTION OVERDUE'
        ELSE 'IN PROGRESS'
    END AS fulfilment_status

FROM sales.vw_management_sales_report

ORDER BY
    order_date DESC,
    order_reference;
