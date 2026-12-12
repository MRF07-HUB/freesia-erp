-- FREESIA ERP
-- Report 31: Order Audit Trail Analysis
-- Tracks changes made to customer orders,
-- including old and new values, reasons and users.

SELECT
    audit_id,
    order_id,
    action_type,
    field_name,
    old_value,
    new_value,
    change_reason,
    changed_by,
    changed_at,
    modification_id,

    CASE
        WHEN old_value IS DISTINCT FROM new_value
            THEN 'VALUE CHANGED'
        ELSE 'NO VALUE DIFFERENCE'
    END AS change_status,

    CASE
        WHEN change_reason IS NULL
             OR TRIM(change_reason) = ''
            THEN 'REASON NOT PROVIDED'
        ELSE 'REASON RECORDED'
    END AS audit_reason_status

FROM sales.order_audit_log

ORDER BY
    changed_at DESC,
    audit_id DESC;
