CREATE VIEW sales.vw_management_sales_report AS
 WITH order_summary AS (
         SELECT oi.order_id,
            count(oi.order_item_id) AS total_order_lines,
            sum(oi.quantity) AS total_quantity,
            sum(oi.line_total) AS order_value
           FROM sales.order_items oi
          GROUP BY oi.order_id
        )
 SELECT co.order_id,
    co.order_reference,
    c.customer_name,
    c.customer_type,
    co.order_date,
    co.order_channel,
    co.order_status,
    co.expected_production_date,
    co.expected_delivery_date,
    COALESCE(os.total_order_lines, (0)::bigint) AS total_order_lines,
    COALESCE(os.total_quantity, (0)::bigint) AS total_quantity,
    COALESCE(os.order_value, (0)::numeric) AS order_value
   FROM ((sales.customer_orders co
     JOIN sales.customers c ON ((c.customer_id = co.customer_id)))
     LEFT JOIN order_summary os ON ((os.order_id = co.order_id)));