-- FREESIA ERP
-- Employee Leave Requests Report
-- Includes employee details and leave approval information.

SELECT
    lr.leave_request_id,
    lr.employee_id,

    e.first_name || ' ' || e.last_name AS employee_name,
    e.department_id,
    e.job_title,

    lr.leave_type,
    lr.start_date,
    lr.end_date,

    (lr.end_date - lr.start_date) + 1 AS leave_days,

    lr.reason,
    lr.request_date,
    lr.approval_status,
    lr.approved_by,
    lr.approval_date,
    lr.approval_comments,

    CASE
        WHEN lr.approval_status ILIKE '%pending%'
            THEN 'AWAITING APPROVAL'
        WHEN lr.approval_status ILIKE '%approved%'
            THEN 'APPROVED'
        WHEN lr.approval_status ILIKE '%reject%'
            THEN 'REJECTED'
        ELSE 'REVIEW STATUS'
    END AS leave_review_status,

    lr.created_at

FROM hr.employee_leave_requests lr

LEFT JOIN core.employees e
    ON lr.employee_id = e.employee_id

ORDER BY
    lr.request_date DESC,
    employee_name;
