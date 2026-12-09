CREATE VIEW finance.vw_accounts_payable_aging AS
SELECT supplier_invoice_id,
    invoice_reference,
    supplier_name,
    invoice_date,
    due_date,
    invoice_amount,
    total_paid,
    outstanding_balance,
    (CURRENT_DATE - due_date) AS days_past_due,
    CASE
        WHEN (outstanding_balance <= (0)::numeric) THEN 'SETTLED'::text
        WHEN (due_date >= CURRENT_DATE) THEN 'CURRENT'::text
        WHEN (((CURRENT_DATE - due_date) >= 1) AND ((CURRENT_DATE - due_date) <= 30)) THEN '1-30 DAYS'::text
        WHEN (((CURRENT_DATE - due_date) >= 31) AND ((CURRENT_DATE - due_date) <= 60)) THEN '31-60 DAYS'::text
        WHEN (((CURRENT_DATE - due_date) >= 61) AND ((CURRENT_DATE - due_date) <= 90)) THEN '61-90 DAYS'::text
        ELSE 'OVER 90 DAYS'::text
    END AS aging_category
FROM finance.vw_accounts_payable_dashboard
WHERE (outstanding_balance > (0)::numeric);

ALTER VIEW finance.vw_accounts_payable_aging OWNER TO postgres;