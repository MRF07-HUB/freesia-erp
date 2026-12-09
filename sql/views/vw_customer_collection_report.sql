
CREATE VIEW finance.vw_customer_collection_report AS
 WITH payment_summary AS (
         SELECT customer_payments.invoice_id,
            sum(customer_payments.payment_amount) FILTER (WHERE ((customer_payments.payment_status)::text = 'Verified'::text)) AS verified_amount,
            sum(customer_payments.payment_amount) FILTER (WHERE ((customer_payments.payment_status)::text = 'Rejected'::text)) AS rejected_amount
           FROM finance.customer_payments
          GROUP BY customer_payments.invoice_id
        )
 SELECT ci.invoice_id,
    ci.invoice_reference,
    ci.order_id,
    c.customer_name,
    ci.invoice_date,
    ci.due_date,
    ci.invoice_amount,
    ci.currency_code,
    COALESCE(ps.verified_amount, (0)::numeric) AS amount_collected,
    COALESCE(ps.rejected_amount, (0)::numeric) AS rejected_payments,
    (ci.invoice_amount - COALESCE(ps.verified_amount, (0)::numeric)) AS outstanding_balance,
    ci.invoice_status
   FROM ((finance.customer_invoices ci
     JOIN sales.customers c ON ((c.customer_id = ci.customer_id)))
     LEFT JOIN payment_summary ps ON ((ps.invoice_id = ci.invoice_id)));
