
CREATE VIEW finance.vw_supplier_management_dashboard AS
 SELECT q.supplier_id,
    q.supplier_name,
    q.purchase_order_count,
    q.total_purchase_value,
    q.total_ordered,
    q.total_received,
    q.total_accepted,
    q.total_rejected,
    q.acceptance_rate,
    q.supplier_quality_rating,
    COALESCE(d.orders_received, (0)::bigint) AS orders_received,
    COALESCE(d.on_time_orders, (0)::bigint) AS on_time_orders,
    COALESCE(d.late_orders, (0)::bigint) AS late_orders,
    d.on_time_delivery_rate
   FROM (finance.vw_supplier_performance_v2 q
     LEFT JOIN finance.vw_supplier_delivery_performance d ON ((d.supplier_id = q.supplier_id)));
