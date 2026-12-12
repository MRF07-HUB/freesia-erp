-- FREESIA ERP
-- Salary Payment Status Report
-- Includes employee details and payroll payment tracking.

SELECT
    sp.salary_payment_id,
    sp.payroll_id,

    ep.employee_id,
    e.first_name || ' ' || e.last_name AS employee_name,
    e.department_id,
    e.job_title,

    ep.payroll_month,
    ep.net_salary,

    sp.payment_amount,
    sp.payment_date,
    sp.payment_method,
    sp.payment_reference,
    sp.payment_status,
    sp.recorded_by,

    CASE
        WHEN sp.payment_status ILIKE '%reject%'
            THEN 'PAYMENT REJECTED'
        WHEN sp.payment_status ILIKE '%pending%'
            THEN 'PAYMENT PENDING'
        WHEN sp.payment_status ILIKE '%paid%'
          OR sp.payment_status ILIKE '%success%'
            THEN 'PAYMENT COMPLETED'
        ELSE 'REVIEW REQUIRED'
    END AS payment_review_status,

    ROUND(
        (ep.net_salary - sp.payment_amount)::numeric,
        2
    ) AS remaining_payroll_balance,

    sp.created_at

FROM hr.salary_payments sp

LEFT JOIN hr.employee_payroll ep
    ON sp.payroll_id = ep.payroll_id

LEFT JOIN core.employees e
    ON ep.employee_id = e.employee_id

ORDER BY
    sp.payment_date DESC,
    sp.salary_payment_id DESC;
