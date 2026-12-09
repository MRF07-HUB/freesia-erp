
CREATE VIEW finance.vw_supplier_payment_planning AS
 SELECT supplier_invoice_id,
    invoice_reference,
    supplier_name,
    invoice_amount,
    total_paid,
    outstanding_balance,
    due_date,
    (due_date - CURRENT_DATE) AS days_until_due,
        CASE
            WHEN (due_date < CURRENT_DATE) THEN 'OVERDUE'::text
            WHEN (due_date = CURRENT_DATE) THEN 'DUE TODAY'::text
            WHEN (due_date <= (CURRENT_DATE + 7)) THEN 'DUE SOON'::text
            WHEN (due_date <= (CURRENT_DATE + 30)) THEN 'UPCOMING'::text
            ELSE 'FUTURE'::text
        END AS payment_priority
   FROM finance.vw_accounts_payable_dashboard
  WHERE (outstanding_balance > (0)::numeric);
