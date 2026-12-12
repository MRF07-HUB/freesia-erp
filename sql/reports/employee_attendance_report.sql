
-- FREESIA ERP
-- Employee Attendance Report
-- Summarises employee attendance records,
-- attendance status and recorded working hours.

SELECT
    attendance_id,
    employee_id,
    attendance_date,

    time_in,
    time_out,

    CASE
        WHEN time_in IS NOT NULL
         AND time_out IS NOT NULL
        THEN ROUND(
            (
                EXTRACT(EPOCH FROM (time_out - time_in))
                / 3600.0
            )::numeric,
            2
        )
        ELSE NULL
    END AS hours_worked,

    attendance_status,
    remarks,
    recorded_by,
    created_at,

    CASE
        WHEN attendance_status ILIKE '%absent%'
            THEN 'ABSENT'
        WHEN time_in IS NULL
            THEN 'MISSING TIME IN'
        WHEN time_out IS NULL
            THEN 'MISSING TIME OUT'
        ELSE 'ATTENDANCE RECORDED'
    END AS attendance_review_status

FROM hr.employee_attendance

ORDER BY
    attendance_date DESC,
    employee_id;
