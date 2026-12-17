
-- FREESIA ERP
-- Accounts Payable Aging Report
-- Tracks outstanding supplier invoice balances and overdue payments.

SELECT
    invoice_reference,
    supplier_name,
    invoice_date,
    due_date,
    invoice_amount,
    total_paid,
    outstanding_balance,
    days_past_due,
    aging_category,

    CASE
        WHEN days_past_due > 0
            THEN 'OVERDUE'
        WHEN days_past_due = 0
            THEN 'DUE TODAY'
        ELSE 'NOT YET DUE'
    END AS payment_status

FROM finance.vw_accounts_payable_aging

ORDER BY
    outstanding_balance DESC,
    days_past_due DESC,
    supplier_name;
