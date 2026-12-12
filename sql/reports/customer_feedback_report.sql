-- FREESIA ERP
-- Customer Feedback Report
-- Tracks customer ratings, feedback channels and comments.

SELECT
    feedback_id,
    customer_id,
    order_id,
    feedback_channel,
    rating,
    feedback_comments,
    received_by,
    feedback_date,

    CASE
        WHEN rating >= 4 THEN 'POSITIVE'
        WHEN rating = 3 THEN 'NEUTRAL'
        WHEN rating BETWEEN 1 AND 2 THEN 'NEGATIVE'
        ELSE 'UNRATED'
    END AS feedback_category

FROM sales.customer_feedback

ORDER BY
    feedback_date DESC,
    feedback_id DESC;
