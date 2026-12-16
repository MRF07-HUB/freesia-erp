-- FREESIA ERP
-- Report 44: Order Item Customisations Analysis
-- Reviews customised order items, additional quantities,
-- additional prices and approval records.

SELECT
    customisation_id,
    order_item_id,
    customisation_description,
    additional_quantity,
    additional_unit,
    additional_price,
    approved_by,
    created_at,

    CASE
        WHEN additional_quantity > 0
            THEN 'ADDITIONAL QUANTITY'
        WHEN additional_quantity = 0
            THEN 'NO QUANTITY CHANGE'
        WHEN additional_quantity < 0
            THEN 'QUANTITY REDUCTION'
        ELSE 'REQUIRES REVIEW'
    END AS quantity_adjustment_status,

    CASE
        WHEN additional_price > 0
            THEN 'ADDITIONAL CHARGE'
        WHEN additional_price = 0
            THEN 'NO ADDITIONAL CHARGE'
        WHEN additional_price < 0
            THEN 'PRICE REDUCTION'
        ELSE 'REQUIRES REVIEW'
    END AS price_adjustment_status,

    CASE
        WHEN approved_by IS NOT NULL
            THEN 'APPROVER RECORDED'
        ELSE 'APPROVAL NOT RECORDED'
    END AS approval_record_status,

    COUNT(*) OVER (
        PARTITION BY order_item_id
    ) AS customisations_per_order_item,

    SUM(COALESCE(additional_price, 0)) OVER (
        PARTITION BY order_item_id
    ) AS total_additional_price_per_item

FROM sales.order_item_customisations

ORDER BY
    created_at DESC NULLS LAST,
    customisation_id DESC;
