-- FREESIA ERP
-- Employee Payroll Summary
-- Summarises employee salary components,
-- payroll approval and payment status.

SELECT
    payroll_id,
    employee_id,
    payroll_month,

    basic_salary,
    allowances,
    deductions,
    gross_salary,
    net_salary,

    ROUND(
        (allowances - deductions)::numeric,
        2
    ) AS net_adjustments,

    prepared_by,
    approved_by,
    approval_status,
    payment_date,

    CASE
        WHEN approval_status ILIKE '%reject%'
            THEN 'REJECTED'
        WHEN approval_status ILIKE '%pending%'
            THEN 'AWAITING APPROVAL'
        WHEN approval_status ILIKE '%approved%'
             AND payment_date IS NULL
            THEN 'APPROVED - PAYMENT PENDING'
        WHEN payment_date IS NOT NULL
            THEN 'PAYMENT RECORDED'
        ELSE 'REVIEW REQUIRED'
    END AS payroll_review_status,

    created_at

FROM hr.employee_payroll

ORDER BY
    payroll_month DESC,
    employee_id;
