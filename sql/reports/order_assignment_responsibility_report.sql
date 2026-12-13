-- FREESIA ERP
-- Report 34: Order Assignment & Responsibility Analysis
-- Tracks assigned departments, employees, task deadlines
-- and completion performance.

SELECT
    assignment_id,
    order_id,
    department_id,
    assigned_employee_id,
    assigned_by,
    task_description,
    assignment_status,
    assigned_at,
    due_date,
    completed_at,
    completion_notes,

    CASE
        WHEN completed_at IS NOT NULL
             AND due_date IS NOT NULL
             AND completed_at <= due_date
            THEN 'COMPLETED ON TIME'
        WHEN completed_at IS NOT NULL
             AND due_date IS NOT NULL
             AND completed_at > due_date
            THEN 'COMPLETED LATE'
        WHEN completed_at IS NOT NULL
            THEN 'COMPLETED'
        WHEN due_date < CURRENT_TIMESTAMP
            THEN 'OVERDUE'
        WHEN due_date IS NOT NULL
            THEN 'WITHIN DEADLINE'
        ELSE 'NO DEADLINE SET'
    END AS deadline_performance,

    CASE
        WHEN completed_at IS NOT NULL
        THEN ROUND(
            (
                EXTRACT(
                    EPOCH FROM (completed_at - assigned_at)
                ) / 3600.0
            )::numeric,
            2
        )
        ELSE NULL
    END AS completion_hours,

    COUNT(*) OVER (
        PARTITION BY assigned_employee_id
    ) AS employee_assignment_count

FROM sales.order_assignments

ORDER BY
    assigned_at DESC,
    assignment_id DESC;
