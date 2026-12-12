
-- FREESIA ERP
-- Customer Collection Report
-- Tracks customer invoices, collections,
-- rejected payments and outstanding balances.

SELECT
    invoice_reference,
    order_id,
    customer_name,
    invoice_date,
    due_date,

    invoice_amount,
    currency_code,
    amount_collected,
    rejected_payments,
    outstanding_balance,
    invoice_status,

    CASE
        WHEN outstanding_balance <= 0
            THEN 'FULLY COLLECTED'
        WHEN due_date < CURRENT_DATE
            THEN 'COLLECTION OVERDUE'
        WHEN amount_collected > 0
            THEN 'PARTIALLY COLLECTED'
        ELSE 'AWAITING PAYMENT'
    END AS collection_status

FROM finance.vw_customer_collection_report

ORDER BY
    outstanding_balance DESC,
    due_date,
    customer_name;
