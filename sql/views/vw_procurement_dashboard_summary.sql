
CREATE VIEW finance.vw_procurement_dashboard_summary AS
 SELECT count(*) AS total_purchase_orders,
    sum(order_total) AS total_procurement_value,
    count(*) FILTER (WHERE ((purchase_order_status)::text = 'Approved'::text)) AS approved_orders,
    count(*) FILTER (WHERE (delivery_status = 'FULLY RECEIVED'::text)) AS fully_received_orders,
    count(*) FILTER (WHERE (delivery_status = 'PARTIALLY RECEIVED'::text)) AS partially_received_orders,
    count(*) FILTER (WHERE (delivery_status = 'NOT RECEIVED'::text)) AS not_received_orders,
    count(*) FILTER (WHERE (delivery_status = 'MISSING ORDER LINES'::text)) AS orders_missing_lines,
    sum(total_rejected) AS total_rejected_quantity
   FROM finance.vw_procurement_performance;
