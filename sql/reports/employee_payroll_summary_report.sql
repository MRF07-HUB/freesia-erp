-- FREESIA ERP
-- Employee Payroll Summary
-- Includes employee details and payroll approval information.

SELECT
    ep.payroll_id,
    ep.employee_id,

    e.first_name || ' ' || e.last_name AS employee_name,
    e.department_id,
    e.job_title,

    ep.payroll_month,
    ep.basic_salary,
    ep.allowances,
    ep.deductions,
    ep.gross_salary,
    ep.net_salary,

    ROUND(
        (ep.allowances - ep.deductions)::numeric,
        2
    ) AS net_adjustments,

    ep.prepared_by,
    ep.approved_by,
    ep.approval_status,
    ep.payment_date,

    CASE
        WHEN ep.approval_status ILIKE '%reject%'
            THEN 'REJECTED'
        WHEN ep.approval_status ILIKE '%pending%'
            THEN 'AWAITING APPROVAL'
        WHEN ep.approval_status ILIKE '%approved%'
             AND ep.payment_date IS NULL
            THEN 'APPROVED - PAYMENT PENDING'
        WHEN ep.payment_date IS NOT NULL
            THEN 'PAYMENT RECORDED'
        ELSE 'REVIEW REQUIRED'
    END AS payroll_review_status,

    ep.created_at

FROM hr.employee_payroll ep

LEFT JOIN core.employees e
    ON ep.employee_id = e.employee_id

ORDER BY
    ep.payroll_month DESC,
    employee_name;
