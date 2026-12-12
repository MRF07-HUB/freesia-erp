-- FREESIA ERP
-- Employee Leave Requests Report
-- Summarises leave periods, approval decisions
-- and outstanding leave requests.

SELECT
    leave_request_id,
    employee_id,
    leave_type,

    start_date,
    end_date,

    (end_date - start_date) + 1 AS leave_days,

    reason,
    request_date,
    approval_status,
    approved_by,
    approval_date,
    approval_comments,

    CASE
        WHEN approval_status ILIKE '%pending%'
            THEN 'AWAITING APPROVAL'
        WHEN approval_status ILIKE '%approved%'
            THEN 'APPROVED'
        WHEN approval_status ILIKE '%reject%'
            THEN 'REJECTED'
        ELSE 'REVIEW STATUS'
    END AS leave_review_status,

    created_at

FROM hr.employee_leave_requests

ORDER BY
    request_date DESC,
    employee_id;
