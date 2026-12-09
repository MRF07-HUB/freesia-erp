CREATE VIEW finance.vw_accounts_payable_aging_summary AS
SELECT count(*) AS outstanding_invoice_count,
    COALESCE(sum(outstanding_balance), (0)::numeric) AS total_outstanding,
    COALESCE(sum(outstanding_balance) FILTER (WHERE (aging_category = 'CURRENT'::text)), (0)::numeric) AS current_amount,
    COALESCE(sum(outstanding_balance) FILTER (WHERE (aging_category = '1-30 DAYS'::text)), (0)::numeric) AS overdue_1_30_days,
    COALESCE(sum(outstanding_balance) FILTER (WHERE (aging_category = '31-60 DAYS'::text)), (0)::numeric) AS overdue_31_60_days,
    COALESCE(sum(outstanding_balance) FILTER (WHERE (aging_category = '61-90 DAYS'::text)), (0)::numeric) AS overdue_61_90_days,
    COALESCE(sum(outstanding_balance) FILTER (WHERE (aging_category = 'OVER 90 DAYS'::text)), (0)::numeric) AS overdue_over_90_days
FROM finance.vw_accounts_payable_aging;

ALTER VIEW finance.vw_accounts_payable_aging_summary OWNER TO postgres;