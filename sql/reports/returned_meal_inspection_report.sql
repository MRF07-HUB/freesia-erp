-- FREESIA ERP
-- Report 28: Returned Meal Inspection
-- Tracks returned product condition, QC findings,
-- temperature records and management decisions.

SELECT
    inspection_id,
    delivery_id,
    inspected_by_qc,
    inspected_by_storekeeper,
    inspection_date,
    product_condition,
    temperature_record,
    inspection_result,
    management_decision,
    decision_by,
    decision_date,
    inspection_notes,

    CASE
        WHEN inspection_result ILIKE '%reject%'
            THEN 'QUALITY FAILURE'
        WHEN inspection_result ILIKE '%pass%'
            THEN 'QUALITY PASSED'
        WHEN inspection_result ILIKE '%pending%'
            THEN 'AWAITING INSPECTION'
        ELSE 'REQUIRES REVIEW'
    END AS quality_status,

    CASE
        WHEN management_decision IS NULL
            THEN 'AWAITING MANAGEMENT DECISION'
        WHEN management_decision ILIKE '%pending%'
            THEN 'DECISION PENDING'
        ELSE 'DECISION RECORDED'
    END AS management_review_status

FROM sales.returned_meal_inspections

ORDER BY
    inspection_date DESC,
    inspection_id DESC;
