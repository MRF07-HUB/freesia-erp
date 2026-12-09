
CREATE VIEW finance.vw_supplier_cash_requirements_forecast AS
 SELECT COALESCE(sum(outstanding_balance) FILTER (WHERE (due_date <= (CURRENT_DATE + 7))), (0)::numeric) AS required_within_7_days,
    COALESCE(sum(outstanding_balance) FILTER (WHERE (due_date <= (CURRENT_DATE + 14))), (0)::numeric) AS required_within_14_days,
    COALESCE(sum(outstanding_balance) FILTER (WHERE (due_date <= (CURRENT_DATE + 30))), (0)::numeric) AS required_within_30_days,
    COALESCE(sum(outstanding_balance), (0)::numeric) AS total_outstanding_supplier_liabilities
   FROM finance.vw_supplier_payment_planning;
