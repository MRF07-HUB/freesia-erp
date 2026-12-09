
CREATE VIEW finance.vw_finance_management_dashboard AS
 SELECT p.total_purchase_orders,
    p.total_procurement_value,
    a.total_invoices,
    a.total_invoice_value,
    a.total_paid,
    a.total_outstanding,
    a.fully_paid_invoices,
    a.partially_paid_invoices,
    a.unpaid_invoices,
    a.overdue_invoices,
    COALESCE(a.overdue_amount, (0)::numeric) AS overdue_amount,
    a.payment_completion_rate,
    c.required_within_7_days,
    c.required_within_14_days,
    c.required_within_30_days
   FROM ((finance.vw_procurement_management_dashboard p
     CROSS JOIN finance.vw_accounts_payable_management_summary a)
     CROSS JOIN finance.vw_supplier_cash_requirements_forecast c);
