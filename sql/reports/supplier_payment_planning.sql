
-- FREESIA ERP
-- Supplier Payment Planning Report
-- Helps finance prioritise supplier payments
-- using outstanding balances and due dates.

SELECT
    invoice_reference,
    supplier_name,

    invoice_amount,
    total_paid,
    outstanding_balance,

    due_date,
    days_until_due,
    payment_priority,

    CASE
        WHEN outstanding_balance <= 0
            THEN 'FULLY PAID'
        WHEN days_until_due < 0
            THEN 'OVERDUE'
        WHEN days_until_due = 0
            THEN 'DUE TODAY'
        WHEN days_until_due <= 7
            THEN 'DUE WITHIN 7 DAYS'
        ELSE 'NOT YET DUE'
    END AS payment_status

FROM finance.vw_supplier_payment_planning

ORDER BY
    outstanding_balance DESC,
    days_until_due ASC,
    supplier_name;
