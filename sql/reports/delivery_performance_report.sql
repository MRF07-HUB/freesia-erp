-- FREESIA ERP
-- Delivery Performance Report
-- Tracks delivery attempts, failures and follow-up actions.

SELECT
    delivery_attempt_id,
    delivery_id,
    attempt_number,
    attempt_date,
    attempt_status,

    failure_reason,
    handled_by,

    next_action,
    next_action_date,
    attempt_notes,

    CASE
        WHEN attempt_status ILIKE '%success%'
          OR attempt_status ILIKE '%delivered%'
            THEN 'SUCCESSFUL ATTEMPT'
        WHEN attempt_status ILIKE '%fail%'
          OR attempt_status ILIKE '%unsuccessful%'
            THEN 'FAILED ATTEMPT'
        WHEN attempt_status ILIKE '%pending%'
            THEN 'PENDING ATTEMPT'
        ELSE 'REVIEW REQUIRED'
    END AS delivery_review_status

FROM sales.delivery_attempts

ORDER BY
    attempt_date DESC,
    delivery_id,
    attempt_number;
