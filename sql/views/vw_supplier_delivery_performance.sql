
CREATE VIEW finance.vw_supplier_delivery_performance AS
 SELECT s.supplier_id,
    s.supplier_name,
    count(DISTINCT po.purchase_order_id) AS orders_received,
    count(DISTINCT po.purchase_order_id) FILTER (WHERE ((gr.receipt_date)::date <= po.expected_delivery_date)) AS on_time_orders,
    count(DISTINCT po.purchase_order_id) FILTER (WHERE ((gr.receipt_date)::date > po.expected_delivery_date)) AS late_orders,
    round((((count(DISTINCT po.purchase_order_id) FILTER (WHERE ((gr.receipt_date)::date <= po.expected_delivery_date)))::numeric * 100.0) / (NULLIF(count(DISTINCT po.purchase_order_id), 0))::numeric), 2) AS on_time_delivery_rate
   FROM ((finance.purchase_orders po
     JOIN finance.suppliers s ON ((s.supplier_id = po.supplier_id)))
     JOIN inventory.goods_receipts gr ON ((gr.purchase_order_id = po.purchase_order_id)))
  WHERE ((gr.posting_status)::text = 'Posted'::text)
  GROUP BY s.supplier_id, s.supplier_name;
