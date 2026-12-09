CREATE VIEW finance.vw_accounts_payable_dashboard AS
WITH payment_summary AS (
    SELECT supplier_payments.supplier_invoice_id,
        sum(
            CASE
                WHEN ((supplier_payments.payment_status)::text = 'Paid'::text) THEN supplier_payments.payment_amount
                ELSE (0)::numeric
            END
        ) AS total_paid,
        count(*) FILTER (WHERE ((supplier_payments.payment_status)::text = 'Paid'::text)) AS paid_payment_count,
        count(*) FILTER (WHERE ((supplier_payments.payment_status)::text = 'Pending'::text)) AS pending_payment_count
    FROM finance.supplier_payments
    GROUP BY supplier_payments.supplier_invoice_id
)
SELECT si.supplier_invoice_id,
    si.invoice_reference,
    si.supplier_invoice_number,
    s.supplier_name,
    po.purchase_order_reference,
    si.invoice_date,
    si.due_date,
    si.invoice_amount,
    si.verification_status,
    COALESCE(ps.total_paid, (0)::numeric) AS total_paid,
    (si.invoice_amount - COALESCE(ps.total_paid, (0)::numeric)) AS outstanding_balance,
    COALESCE(ps.paid_payment_count, (0)::bigint) AS paid_payment_count,
    COALESCE(ps.pending_payment_count, (0)::bigint) AS pending_payment_count,
    CASE
        WHEN ((si.verification_status)::text <> 'Verified'::text) THEN 'NOT VERIFIED'::text
        WHEN ((si.invoice_amount - COALESCE(ps.total_paid, (0)::numeric)) <= (0)::numeric) THEN 'PAID'::text
        WHEN (COALESCE(ps.total_paid, (0)::numeric) > (0)::numeric) THEN 'PARTIALLY PAID'::text
        ELSE 'UNPAID'::text
    END AS payment_status,
    CASE
        WHEN ((si.invoice_amount - COALESCE(ps.total_paid, (0)::numeric)) <= (0)::numeric) THEN 'SETTLED'::text
        WHEN (si.due_date < CURRENT_DATE) THEN 'OVERDUE'::text
        ELSE 'NOT YET DUE'::text
    END AS due_status,
    s.supplier_id
FROM (
    (
        finance.supplier_invoices si
        JOIN finance.suppliers s ON ((s.supplier_id = si.supplier_id))
    )
    JOIN finance.purchase_orders po ON ((po.purchase_order_id = si.purchase_order_id))
)
LEFT JOIN payment_summary ps ON ((ps.supplier_invoice_id = si.supplier_invoice_id));

ALTER VIEW finance.vw_accounts_payable_dashboard OWNER TO postgres;