-- FREESIA ERP
-- Report 32: Order Status History
-- Tracks order status transitions, reasons and
-- the employees responsible for each change.

SELECT
    status_history_id,
    order_id,
    previous_status,
    new_status,
    change_reason,
    changed_by,
    changed_at,

    CASE
        WHEN previous_status IS NOT DISTINCT FROM new_status
            THEN 'NO STATUS CHANGE'
        ELSE 'STATUS TRANSITION'
    END AS transition_status,

    CASE
        WHEN change_reason IS NULL
             OR TRIM(change_reason) = ''
            THEN 'REASON NOT PROVIDED'
        ELSE 'REASON RECORDED'
    END AS reason_status,

    COUNT(*) OVER (
        PARTITION BY order_id
    ) AS total_status_changes_for_order

FROM sales.order_status_history

ORDER BY
    changed_at DESC,
    status_history_id DESC;
