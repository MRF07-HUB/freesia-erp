CREATE VIEW finance.vw_accounts_payable_management_summary AS
SELECT count(*) AS total_invoices,
    sum(invoice_amount) AS total_invoice_value,
    sum(total_paid) AS total_paid,
    sum(outstanding_balance) AS total_outstanding,
    count(*) FILTER (WHERE (payment_status = 'PAID'::text)) AS fully_paid_invoices,
    count(*) FILTER (WHERE (payment_status = 'PARTIALLY PAID'::text)) AS partially_paid_invoices,
    count(*) FILTER (WHERE (payment_status = 'UNPAID'::text)) AS unpaid_invoices,
    count(*) FILTER (WHERE ((due_status = 'OVERDUE'::text) AND (outstanding_balance > (0)::numeric))) AS overdue_invoices,
    sum(outstanding_balance) FILTER (WHERE (due_status = 'OVERDUE'::text)) AS overdue_amount,
    round(((sum(total_paid) * 100.0) / NULLIF(sum(invoice_amount), (0)::numeric)), 2) AS payment_completion_rate
FROM finance.vw_accounts_payable_dashboard;

ALTER VIEW finance.vw_accounts_payable_management_summary OWNER TO postgres;