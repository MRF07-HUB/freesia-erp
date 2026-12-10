CREATE VIEW inventory.vw_inventory_valuation_summary AS
SELECT
    count(*) AS total_valued_items,
    sum(total_value) AS total_inventory_value,
    currency_code,
    valuation_method,
    valuation_status
FROM inventory.vw_inventory_valuation_report
GROUP BY
    currency_code,
    valuation_method,
    valuation_status;

ALTER VIEW inventory.vw_inventory_valuation_summary OWNER TO postgres;