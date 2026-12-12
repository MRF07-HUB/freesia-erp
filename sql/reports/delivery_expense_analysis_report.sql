-- FREESIA ERP
-- Report 30: Delivery Expense Analysis
-- Tracks delivery-related expenses by category,
-- amount, date and recording employee.

SELECT
    delivery_expense_id,
    delivery_id,
    expense_description,
    expense_category,
    expense_amount,
    expense_date,
    recorded_by,
    expense_notes,
    created_at,

    SUM(expense_amount) OVER (
        PARTITION BY delivery_id
    ) AS total_delivery_expenses,

    SUM(expense_amount) OVER (
        PARTITION BY expense_category
    ) AS total_category_expenses,

    CASE
        WHEN expense_amount <= 0
            THEN 'REVIEW EXPENSE'
        WHEN expense_amount > 0
            THEN 'RECORDED EXPENSE'
        ELSE 'UNCLASSIFIED'
    END AS expense_status

FROM sales.delivery_expenses

ORDER BY
    expense_date DESC,
    delivery_expense_id DESC;
