
-- FREESIA ERP
-- Production Quality Performance Report
-- Measures batch inspection, pass rates, rejections,
-- released quantities and quarantine performance.

SELECT
    production_batch_id,
    batch_number,
    production_status,

    quantity_produced,
    inspection_count,
    quantity_inspected,

    quantity_passed,
    quantity_rejected,

    ROUND(
        quantity_passed * 100.0
        / NULLIF(quantity_inspected, 0),
        2
    ) AS quality_pass_rate,

    quantity_released,
    pending_release_requests,
    quantity_in_quarantine,
    quantity_in_usable_storage,

    CASE
        WHEN quantity_inspected = 0
            THEN 'AWAITING INSPECTION'
        WHEN quantity_rejected > 0
            THEN 'QUALITY ISSUES'
        WHEN quantity_passed = quantity_inspected
            THEN 'ALL INSPECTED UNITS PASSED'
        ELSE 'REVIEW REQUIRED'
    END AS quality_status

FROM production.vw_production_quality_performance

ORDER BY
    quantity_rejected DESC,
    batch_number;
