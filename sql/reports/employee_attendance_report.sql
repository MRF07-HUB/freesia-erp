-- FREESIA ERP
-- Employee Attendance Report
-- Includes employee details.

SELECT
    ea.attendance_id,
    ea.employee_id,

    e.first_name || ' ' || e.last_name AS employee_name,
    e.department_id,
    e.job_title,

    ea.attendance_date,
    ea.time_in,
    ea.time_out,

    CASE
        WHEN ea.time_in IS NOT NULL
         AND ea.time_out IS NOT NULL
        THEN ROUND(
            (
                EXTRACT(EPOCH FROM (ea.time_out - ea.time_in))
                / 3600.0
            )::numeric,
            2
        )
        ELSE NULL
    END AS hours_worked,

    ea.attendance_status,
    ea.remarks,
    ea.recorded_by,

    CASE
        WHEN ea.attendance_status ILIKE '%absent%'
            THEN 'ABSENT'
        WHEN ea.time_in IS NULL
            THEN 'MISSING TIME IN'
        WHEN ea.time_out IS NULL
            THEN 'MISSING TIME OUT'
        ELSE 'ATTENDANCE RECORDED'
    END AS attendance_review_status,

    ea.created_at

FROM hr.employee_attendance ea

LEFT JOIN core.employees e
    ON ea.employee_id = e.employee_id

ORDER BY
    ea.attendance_date DESC,
    employee_name;
