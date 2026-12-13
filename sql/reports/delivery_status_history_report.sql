-- FREESIA ERP
-- Report 36: Delivery Status History
-- Tracks delivery status transitions, reasons and
-- employees responsible for each status change.

SELECT
    delivery_status_history_id,
    delivery_id,
    previous_status,
    new_status,
    status_reason,
    changed_by,
    changed_at,

    CASE
        WHEN previous_status IS NOT DISTINCT FROM new_status
            THEN 'NO STATUS CHANGE'
        ELSE 'STATUS TRANSITION'
    END AS transition_status,

    CASE
        WHEN status_reason IS NULL
             OR TRIM(status_reason) = ''
            THEN 'REASON NOT PROVIDED'
        ELSE 'REASON RECORDED'
    END AS reason_status,

    COUNT(*) OVER (
        PARTITION BY delivery_id
    ) AS total_status_changes_for_delivery

FROM sales.delivery_status_history

ORDER BY
    changed_at DESC,
    delivery_status_history_id DESC;
