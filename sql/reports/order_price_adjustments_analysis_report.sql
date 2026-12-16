-- FREESIA ERP
-- Report 43: Order Price Adjustments Analysis
-- Reviews order price adjustments, amounts and approval records.

SELECT
    adjustment_id,
    order_id,
    adjustment_type,
    adjustment_description,
    adjustment_amount,
    approved_by,
    adjustment_date,

    CASE
        WHEN adjustment_amount > 0
            THEN 'PRICE INCREASE'
        WHEN adjustment_amount < 0
            THEN 'PRICE REDUCTION'
        WHEN adjustment_amount = 0
            THEN 'NO PRICE CHANGE'
        ELSE 'REQUIRES REVIEW'
    END AS adjustment_direction,

    CASE
        WHEN approved_by IS NOT NULL
            THEN 'APPROVER RECORDED'
        ELSE 'APPROVAL NOT RECORDED'
    END AS approval_record_status,

    COUNT(*) OVER (
        PARTITION BY adjustment_type
    ) AS adjustments_by_type,

    SUM(adjustment_amount) OVER (
        PARTITION BY order_id
    ) AS net_adjustment_per_order,

    SUM(adjustment_amount) OVER () AS total_net_adjustments

FROM sales.order_price_adjustments

ORDER BY
    adjustment_date DESC NULLS LAST,
    adjustment_id DESC;
