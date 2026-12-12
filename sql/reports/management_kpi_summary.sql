
-- FREESIA ERP
-- Management KPI Summary Report
-- Provides management with a high-level view
-- of sales orders, invoicing and customer collections.

SELECT
    total_orders,
    total_order_value,

    total_invoices,
    total_invoiced,
    total_collected,
    total_outstanding,

    ROUND(
        total_collected * 100.0
        / NULLIF(total_invoiced, 0),
        2
    ) AS collection_rate,

    ROUND(
        total_outstanding * 100.0
        / NULLIF(total_invoiced, 0),
        2
    ) AS outstanding_rate

FROM finance.vw_management_kpi_dashboard;
