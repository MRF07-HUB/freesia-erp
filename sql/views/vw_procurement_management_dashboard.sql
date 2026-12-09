
CREATE VIEW finance.vw_procurement_management_dashboard AS
 SELECT total_purchase_orders,
    total_procurement_value,
    approved_orders,
    fully_received_orders,
    partially_received_orders,
    not_received_orders,
    orders_missing_lines,
    total_rejected_quantity,
    ( SELECT count(*) AS count
           FROM finance.vw_supplier_management_dashboard) AS suppliers_with_delivery_history,
    ( SELECT round(avg(vw_supplier_management_dashboard.acceptance_rate), 2) AS round
           FROM finance.vw_supplier_management_dashboard) AS average_supplier_acceptance_rate,
    ( SELECT round(avg(vw_supplier_management_dashboard.on_time_delivery_rate), 2) AS round
           FROM finance.vw_supplier_management_dashboard
          WHERE (vw_supplier_management_dashboard.on_time_delivery_rate IS NOT NULL)) AS average_on_time_delivery_rate
   FROM finance.vw_procurement_dashboard_summary s;
