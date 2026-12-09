CREATE VIEW finance.vw_supplier_accounts_payable AS
 SELECT supplier_id,
    supplier_name,
    count(*) AS total_invoices,
    sum(invoice_amount) AS total_invoice_value,
    sum(total_paid) AS total_paid,
    sum(outstanding_balance) AS outstanding_balance,
    count(*) FILTER (WHERE (payment_status = 'PAID'::text)) AS paid_invoices,
    count(*) FILTER (WHERE (payment_status = 'PARTIALLY PAID'::text)) AS partially_paid_invoices,
    count(*) FILTER (WHERE (payment_status = 'UNPAID'::text)) AS unpaid_invoices,
    count(*) FILTER (WHERE ((due_status = 'OVERDUE'::text) AND (outstanding_balance > (0)::numeric))) AS overdue_invoices
   FROM finance.vw_accounts_payable_dashboard
  GROUP BY supplier_id, supplier_name;