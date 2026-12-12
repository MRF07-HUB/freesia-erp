
-- FREESIA ERP
-- Supplier Delivery Performance Report
-- Evaluates supplier delivery reliability
-- using on-time and late purchase order deliveries.

SELECT
    supplier_id,
    supplier_name,

    orders_received,
    on_time_orders,
    late_orders,

    on_time_delivery_rate,

    CASE
        WHEN orders_received = 0
            THEN 'NO DELIVERY HISTORY'
        WHEN on_time_delivery_rate >= 95
            THEN 'EXCELLENT'
        WHEN on_time_delivery_rate >= 80
            THEN 'GOOD'
        ELSE 'NEEDS IMPROVEMENT'
    END AS delivery_performance_rating

FROM finance.vw_supplier_delivery_performance

ORDER BY
    on_time_delivery_rate DESC NULLS LAST,
    supplier_name;
