
-- FREESIA ERP
-- Accounts Payable Aging Report
-- Tracks supplier invoice balances and overdue payments.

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
        WHEN outstanding_balance <= 0
            THEN 'FULLY PAID'
        WHEN days_past_due > 0
            THEN 'OVERDUE'
        ELSE 'NOT YET DUE'
    END AS payment_status

FROM finance.vw_accounts_payable_aging

ORDER BY
    outstanding_balance DESC,
    days_past_due DESC,
    supplier_name;
