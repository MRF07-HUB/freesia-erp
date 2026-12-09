CREATE VIEW finance.vw_management_kpi_dashboard AS
 WITH sales_kpis AS (
         SELECT count(*) AS total_orders,
            sum(vw_management_sales_report.order_value) AS total_order_value
           FROM sales.vw_management_sales_report
        ), finance_kpis AS (
         SELECT count(*) AS total_invoices,
            sum(vw_customer_collection_report.invoice_amount) AS total_invoiced,
            sum(vw_customer_collection_report.amount_collected) AS total_collected,
            sum(vw_customer_collection_report.outstanding_balance) AS total_outstanding
           FROM finance.vw_customer_collection_report
        )
 SELECT s.total_orders,
    s.total_order_value,
    f.total_invoices,
    f.total_invoiced,
    f.total_collected,
    f.total_outstanding
   FROM (sales_kpis s
     CROSS JOIN finance_kpis f);