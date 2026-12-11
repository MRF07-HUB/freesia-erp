
-- FREESIA ERP
-- PostgreSQL primary key and unique constraints
-- Extracted from PostgreSQL database dump

-- =====================================================
-- 1. CORE SCHEMA CONSTRAINTS
-- =====================================================

ALTER TABLE ONLY core.system_roles
    ADD CONSTRAINT system_roles_role_name_key UNIQUE (role_name);

ALTER TABLE ONLY core.user_accounts
    ADD CONSTRAINT user_accounts_employee_id_key UNIQUE (employee_id);

ALTER TABLE ONLY core.user_accounts
    ADD CONSTRAINT user_accounts_pkey PRIMARY KEY (user_id);

ALTER TABLE ONLY core.user_accounts
    ADD CONSTRAINT user_accounts_username_key UNIQUE (username);

-- =====================================================
-- 2. CORE TABLE PRIMARY KEY AND UNIQUE CONSTRAINTS
-- =====================================================

ALTER TABLE ONLY core.departments
    ADD CONSTRAINT departments_pkey PRIMARY KEY (department_id);

ALTER TABLE ONLY core.employees
    ADD CONSTRAINT employees_email_key UNIQUE (email);

ALTER TABLE ONLY core.organizational_units
    ADD CONSTRAINT organizational_units_pkey PRIMARY KEY (organizational_unit_id);

ALTER TABLE ONLY core.system_roles
    ADD CONSTRAINT system_roles_pkey PRIMARY KEY (role_id);

-- =====================================================
-- 3. FINANCE PRIMARY KEY AND UNIQUE CONSTRAINTS
-- =====================================================

ALTER TABLE ONLY finance.bank_reconciliations
    ADD CONSTRAINT bank_reconciliations_pkey PRIMARY KEY (bank_reconciliation_id);

ALTER TABLE ONLY finance.bank_reconciliations
    ADD CONSTRAINT bank_reconciliations_reconciliation_reference_key UNIQUE (reconciliation_reference);

ALTER TABLE ONLY finance.bank_statement_closure_cycles
    ADD CONSTRAINT bank_statement_closure_cycles_pkey PRIMARY KEY (closure_cycle_id);

ALTER TABLE ONLY finance.bank_statement_closures
    ADD CONSTRAINT bank_statement_closures_pkey PRIMARY KEY (closure_id);

ALTER TABLE ONLY finance.bank_statement_closures
    ADD CONSTRAINT bank_statement_closures_statement_reference_key UNIQUE (statement_reference);

ALTER TABLE ONLY finance.bank_statement_lines
    ADD CONSTRAINT bank_statement_lines_pkey PRIMARY KEY (statement_line_id);

ALTER TABLE ONLY finance.bank_statement_reopenings
    ADD CONSTRAINT bank_statement_reopenings_pkey PRIMARY KEY (reopening_id);

ALTER TABLE ONLY finance.bank_statement_transactions
    ADD CONSTRAINT bank_statement_transactions_pkey PRIMARY KEY (bank_transaction_id);

ALTER TABLE ONLY finance.bank_statements
    ADD CONSTRAINT bank_statements_pkey PRIMARY KEY (bank_statement_id);

ALTER TABLE ONLY finance.bank_transaction_corrections
    ADD CONSTRAINT bank_transaction_corrections_correction_reference_key UNIQUE (correction_reference);

ALTER TABLE ONLY finance.bank_transaction_corrections
    ADD CONSTRAINT bank_transaction_corrections_pkey PRIMARY KEY (correction_id);

ALTER TABLE ONLY finance.bank_transactions
    ADD CONSTRAINT bank_transactions_pkey PRIMARY KEY (bank_transaction_id);

ALTER TABLE ONLY finance.bank_transactions
    ADD CONSTRAINT bank_transactions_transaction_reference_key UNIQUE (transaction_reference);

-- =====================================================
-- 4. FINANCE PRIMARY KEY AND UNIQUE CONSTRAINTS
-- =====================================================

ALTER TABLE ONLY finance.approval_authorities
    ADD CONSTRAINT approval_authorities_pkey PRIMARY KEY (authority_id);

ALTER TABLE ONLY finance.bank_reconciliation_adjustments
    ADD CONSTRAINT bank_reconciliation_adjustments_adjustment_reference_key UNIQUE (adjustment_reference);

ALTER TABLE ONLY finance.bank_reconciliation_adjustments
    ADD CONSTRAINT bank_reconciliation_adjustments_pkey PRIMARY KEY (adjustment_id);

ALTER TABLE ONLY finance.bank_reconciliation_exceptions
    ADD CONSTRAINT bank_reconciliation_exceptions_exception_reference_key UNIQUE (exception_reference);

ALTER TABLE ONLY finance.bank_reconciliation_exceptions
    ADD CONSTRAINT bank_reconciliation_exceptions_pkey PRIMARY KEY (exception_id);

ALTER TABLE ONLY finance.bank_reconciliation_match_history
    ADD CONSTRAINT bank_reconciliation_match_history_pkey PRIMARY KEY (match_history_id);

ALTER TABLE ONLY finance.bank_reconciliation_matches
    ADD CONSTRAINT bank_reconciliation_matches_bank_transaction_id_key UNIQUE (bank_transaction_id);

ALTER TABLE ONLY finance.bank_reconciliation_matches
    ADD CONSTRAINT bank_reconciliation_matches_pkey PRIMARY KEY (reconciliation_match_id);


-- =====================================================
-- 5. FINANCE CASH AND ACCOUNT CONSTRAINTS
-- =====================================================

ALTER TABLE ONLY finance.cash_deposits
    ADD CONSTRAINT cash_deposits_deposit_reference_key UNIQUE (deposit_reference);

ALTER TABLE ONLY finance.cash_deposits
    ADD CONSTRAINT cash_deposits_pkey PRIMARY KEY (cash_deposit_id);

ALTER TABLE ONLY finance.cash_reconciliation_adjustments
    ADD CONSTRAINT cash_reconciliation_adjustments_adjustment_reference_key UNIQUE (adjustment_reference);

ALTER TABLE ONLY finance.cash_reconciliation_adjustments
    ADD CONSTRAINT cash_reconciliation_adjustments_pkey PRIMARY KEY (adjustment_id);

ALTER TABLE ONLY finance.cash_reconciliations
    ADD CONSTRAINT cash_reconciliations_pkey PRIMARY KEY (reconciliation_id);

ALTER TABLE ONLY finance.cash_reconciliations
    ADD CONSTRAINT cash_reconciliations_reconciliation_date_key UNIQUE (reconciliation_date);

ALTER TABLE ONLY finance.cash_reconciliations
    ADD CONSTRAINT cash_reconciliations_reconciliation_reference_key UNIQUE (reconciliation_reference);

ALTER TABLE ONLY finance.chart_of_accounts
    ADD CONSTRAINT chart_of_accounts_account_code_key UNIQUE (account_code);
ALTER TABLE ONLY finance.chart_of_accounts
    ADD CONSTRAINT chart_of_accounts_pkey PRIMARY KEY (account_id);

ALTER TABLE ONLY finance.company_bank_accounts
    ADD CONSTRAINT company_bank_accounts_pkey PRIMARY KEY (bank_account_id);

ALTER TABLE ONLY finance.currencies
    ADD CONSTRAINT currencies_currency_code_key UNIQUE (currency_code);

ALTER TABLE ONLY finance.currencies
    ADD CONSTRAINT currencies_pkey PRIMARY KEY (currency_id);

ALTER TABLE ONLY finance.customer_account_statements
    ADD CONSTRAINT customer_account_statements_pkey PRIMARY KEY (statement_id);

ALTER TABLE ONLY finance.customer_account_statements
    ADD CONSTRAINT customer_account_statements_statement_reference_key UNIQUE (statement_reference);

ALTER TABLE ONLY finance.customer_invoices
    ADD CONSTRAINT customer_invoices_invoice_reference_key UNIQUE (invoice_reference);

ALTER TABLE ONLY finance.customer_invoices
    ADD CONSTRAINT customer_invoices_pkey PRIMARY KEY (invoice_id);

ALTER TABLE ONLY finance.customer_payment_receipts
    ADD CONSTRAINT customer_payment_receipts_payment_id_key UNIQUE (payment_id);

ALTER TABLE ONLY finance.customer_payment_receipts
    ADD CONSTRAINT customer_payment_receipts_pkey PRIMARY KEY (receipt_id);

ALTER TABLE ONLY finance.customer_payment_receipts
    ADD CONSTRAINT customer_payment_receipts_receipt_reference_key UNIQUE (receipt_reference);

ALTER TABLE ONLY finance.customer_payment_status_history
    ADD CONSTRAINT customer_payment_status_history_pkey PRIMARY KEY (history_id);

ALTER TABLE ONLY finance.customer_payments
    ADD CONSTRAINT customer_payments_payment_reference_key UNIQUE (payment_reference);

ALTER TABLE ONLY finance.customer_payments
    ADD CONSTRAINT customer_payments_pkey PRIMARY KEY (payment_id);

ALTER TABLE ONLY finance.customer_refunds
    ADD CONSTRAINT customer_refunds_pkey PRIMARY KEY (refund_id);

ALTER TABLE ONLY finance.customer_refunds
    ADD CONSTRAINT customer_refunds_refund_reference_key UNIQUE (refund_reference);

ALTER TABLE ONLY finance.exchange_rates
    ADD CONSTRAINT exchange_rates_pkey PRIMARY KEY (exchange_rate_id);

ALTER TABLE ONLY finance.expense_documents
    ADD CONSTRAINT expense_documents_pkey PRIMARY KEY (expense_document_id);

ALTER TABLE ONLY finance.expense_payments
    ADD CONSTRAINT expense_payments_payment_reference_key UNIQUE (payment_reference);

ALTER TABLE ONLY finance.expense_payments
    ADD CONSTRAINT expense_payments_pkey PRIMARY KEY (expense_payment_id);

ALTER TABLE ONLY finance.expense_requests
    ADD CONSTRAINT expense_requests_expense_reference_key UNIQUE (expense_reference);

ALTER TABLE ONLY finance.expense_requests
    ADD CONSTRAINT expense_requests_pkey PRIMARY KEY (expense_request_id);

ALTER TABLE ONLY finance.financial_period_approvals
    ADD CONSTRAINT financial_period_approvals_pkey PRIMARY KEY (period_approval_id);

ALTER TABLE ONLY finance.financial_period_closures
    ADD CONSTRAINT financial_period_closures_closure_reference_key UNIQUE (closure_reference);
ALTER TABLE ONLY finance.financial_period_closures
    ADD CONSTRAINT financial_period_closures_pkey PRIMARY KEY (period_closure_id);

ALTER TABLE ONLY finance.financial_period_control_templates
    ADD CONSTRAINT financial_period_control_templates_control_reference_key UNIQUE (control_reference);

ALTER TABLE ONLY finance.financial_period_control_templates
    ADD CONSTRAINT financial_period_control_templates_pkey PRIMARY KEY (template_id);

ALTER TABLE ONLY finance.financial_period_follow_up_history
    ADD CONSTRAINT financial_period_follow_up_history_pkey PRIMARY KEY (history_id);

ALTER TABLE ONLY finance.financial_period_follow_ups
    ADD CONSTRAINT financial_period_follow_ups_follow_up_reference_key UNIQUE (follow_up_reference);

ALTER TABLE ONLY finance.financial_period_follow_ups
    ADD CONSTRAINT financial_period_follow_ups_pkey PRIMARY KEY (follow_up_id);

ALTER TABLE ONLY finance.financial_period_reconciliation_checklist
    ADD CONSTRAINT financial_period_reconciliation_checklist_pkey PRIMARY KEY (checklist_id);

ALTER TABLE ONLY finance.financial_periods
    ADD CONSTRAINT financial_periods_pkey PRIMARY KEY (financial_period_id);
ALTER TABLE ONLY finance.goods_received_note_items
    ADD CONSTRAINT goods_received_note_items_pkey PRIMARY KEY (grn_item_id);

ALTER TABLE ONLY finance.goods_received_notes
    ADD CONSTRAINT goods_received_notes_grn_reference_key UNIQUE (grn_reference);

ALTER TABLE ONLY finance.goods_received_notes
    ADD CONSTRAINT goods_received_notes_pkey PRIMARY KEY (grn_id);

ALTER TABLE ONLY finance.journal_entries
    ADD CONSTRAINT journal_entries_journal_reference_key UNIQUE (journal_reference);

ALTER TABLE ONLY finance.journal_entries
    ADD CONSTRAINT journal_entries_pkey PRIMARY KEY (journal_entry_id);

ALTER TABLE ONLY finance.journal_entry_lines
    ADD CONSTRAINT journal_entry_lines_pkey PRIMARY KEY (journal_line_id);

ALTER TABLE ONLY finance.journal_reversals
    ADD CONSTRAINT journal_reversals_pkey PRIMARY KEY (reversal_id);

ALTER TABLE ONLY finance.journal_reversals
    ADD CONSTRAINT journal_reversals_reversal_journal_entry_id_key UNIQUE (reversal_journal_entry_id);
ALTER TABLE ONLY finance.payment_evidence
    ADD CONSTRAINT payment_evidence_pkey PRIMARY KEY (evidence_id);

ALTER TABLE ONLY finance.petty_cash_claim_documents
    ADD CONSTRAINT petty_cash_claim_documents_pkey PRIMARY KEY (document_id);

ALTER TABLE ONLY finance.petty_cash_expense_claims
    ADD CONSTRAINT petty_cash_expense_claims_claim_reference_key UNIQUE (claim_reference);

ALTER TABLE ONLY finance.petty_cash_expense_claims
    ADD CONSTRAINT petty_cash_expense_claims_pkey PRIMARY KEY (claim_id);

ALTER TABLE ONLY finance.petty_cash_funds
    ADD CONSTRAINT petty_cash_funds_fund_reference_key UNIQUE (fund_reference);

ALTER TABLE ONLY finance.petty_cash_funds
    ADD CONSTRAINT petty_cash_funds_pkey PRIMARY KEY (petty_cash_fund_id);

ALTER TABLE ONLY finance.petty_cash_replenishments
    ADD CONSTRAINT petty_cash_replenishments_pkey PRIMARY KEY (replenishment_id);

ALTER TABLE ONLY finance.petty_cash_replenishments
    ADD CONSTRAINT petty_cash_replenishments_replenishment_reference_key UNIQUE (replenishment_reference);
ALTER TABLE ONLY finance.petty_cash_transactions
    ADD CONSTRAINT petty_cash_transactions_pkey PRIMARY KEY (petty_cash_transaction_id);

ALTER TABLE ONLY finance.petty_cash_transactions
    ADD CONSTRAINT petty_cash_transactions_transaction_reference_key UNIQUE (transaction_reference);

ALTER TABLE ONLY finance.purchase_order_approvals
    ADD CONSTRAINT purchase_order_approvals_pkey PRIMARY KEY (approval_id);

ALTER TABLE ONLY finance.purchase_order_items
    ADD CONSTRAINT purchase_order_items_pkey PRIMARY KEY (purchase_order_item_id);

ALTER TABLE ONLY finance.purchase_orders
    ADD CONSTRAINT purchase_orders_pkey PRIMARY KEY (purchase_order_id);

ALTER TABLE ONLY finance.purchase_orders
    ADD CONSTRAINT purchase_orders_purchase_order_reference_key UNIQUE (purchase_order_reference);

ALTER TABLE ONLY finance.purchase_request_items
    ADD CONSTRAINT purchase_request_items_pkey PRIMARY KEY (purchase_request_item_id);

ALTER TABLE ONLY finance.purchase_requests
    ADD CONSTRAINT purchase_requests_pkey PRIMARY KEY (purchase_request_id);
ALTER TABLE ONLY finance.purchase_requests
    ADD CONSTRAINT purchase_requests_request_reference_key UNIQUE (request_reference);

ALTER TABLE ONLY finance.supplier_account_reconciliations
    ADD CONSTRAINT supplier_account_reconciliations_pkey PRIMARY KEY (reconciliation_id);

ALTER TABLE ONLY finance.supplier_account_reconciliations
    ADD CONSTRAINT supplier_account_reconciliations_reconciliation_reference_key UNIQUE (reconciliation_reference);

ALTER TABLE ONLY finance.supplier_account_transactions
    ADD CONSTRAINT supplier_account_transactions_pkey PRIMARY KEY (transaction_id);

ALTER TABLE ONLY finance.supplier_account_transactions
    ADD CONSTRAINT supplier_account_transactions_transaction_reference_key UNIQUE (transaction_reference);

ALTER TABLE ONLY finance.supplier_branch_contacts
    ADD CONSTRAINT supplier_branch_contacts_pkey PRIMARY KEY (branch_contact_id);

ALTER TABLE ONLY finance.supplier_branches
    ADD CONSTRAINT supplier_branches_pkey PRIMARY KEY (supplier_branch_id);

ALTER TABLE ONLY finance.supplier_communications
    ADD CONSTRAINT supplier_communications_communication_reference_key UNIQUE (communication_reference);
ALTER TABLE ONLY finance.supplier_communications
    ADD CONSTRAINT supplier_communications_pkey PRIMARY KEY (communication_id);

ALTER TABLE ONLY finance.supplier_contacts
    ADD CONSTRAINT supplier_contacts_pkey PRIMARY KEY (supplier_contact_id);

ALTER TABLE ONLY finance.supplier_contract_items
    ADD CONSTRAINT supplier_contract_items_pkey PRIMARY KEY (contract_item_id);

ALTER TABLE ONLY finance.supplier_contract_renewals
    ADD CONSTRAINT supplier_contract_renewals_pkey PRIMARY KEY (renewal_id);

ALTER TABLE ONLY finance.supplier_contract_renewals
    ADD CONSTRAINT supplier_contract_renewals_renewal_reference_key UNIQUE (renewal_reference);

ALTER TABLE ONLY finance.supplier_contracts
    ADD CONSTRAINT supplier_contracts_contract_reference_key UNIQUE (contract_reference);

ALTER TABLE ONLY finance.supplier_contracts
    ADD CONSTRAINT supplier_contracts_pkey PRIMARY KEY (contract_id);

ALTER TABLE ONLY finance.supplier_corrective_actions
    ADD CONSTRAINT supplier_corrective_actions_issue_reference_key UNIQUE (issue_reference);
ALTER TABLE ONLY finance.supplier_corrective_actions
    ADD CONSTRAINT supplier_corrective_actions_pkey PRIMARY KEY (corrective_action_id);

ALTER TABLE ONLY finance.supplier_credit_note_items
    ADD CONSTRAINT supplier_credit_note_items_pkey PRIMARY KEY (credit_note_item_id);

ALTER TABLE ONLY finance.supplier_credit_notes
    ADD CONSTRAINT supplier_credit_notes_credit_note_reference_key UNIQUE (credit_note_reference);

ALTER TABLE ONLY finance.supplier_credit_notes
    ADD CONSTRAINT supplier_credit_notes_pkey PRIMARY KEY (credit_note_id);

ALTER TABLE ONLY finance.supplier_delivery_inspections
    ADD CONSTRAINT supplier_delivery_inspections_pkey PRIMARY KEY (inspection_id);

ALTER TABLE ONLY finance.supplier_delivery_schedules
    ADD CONSTRAINT supplier_delivery_schedules_pkey PRIMARY KEY (delivery_schedule_id);

ALTER TABLE ONLY finance.supplier_delivery_shortages
    ADD CONSTRAINT supplier_delivery_shortages_pkey PRIMARY KEY (shortage_id);

ALTER TABLE ONLY finance.supplier_documents
    ADD CONSTRAINT supplier_documents_pkey PRIMARY KEY (supplier_document_id);
ALTER TABLE ONLY finance.supplier_evaluations
    ADD CONSTRAINT supplier_evaluations_pkey PRIMARY KEY (evaluation_id);

ALTER TABLE ONLY finance.supplier_invoice_items
    ADD CONSTRAINT supplier_invoice_items_pkey PRIMARY KEY (supplier_invoice_item_id);

ALTER TABLE ONLY finance.supplier_invoices
    ADD CONSTRAINT supplier_invoices_invoice_reference_key UNIQUE (invoice_reference);

ALTER TABLE ONLY finance.supplier_invoices
    ADD CONSTRAINT supplier_invoices_pkey PRIMARY KEY (supplier_invoice_id);

ALTER TABLE ONLY finance.supplier_payment_approvals
    ADD CONSTRAINT supplier_payment_approvals_pkey PRIMARY KEY (approval_id);

ALTER TABLE ONLY finance.supplier_payment_evidence
    ADD CONSTRAINT supplier_payment_evidence_pkey PRIMARY KEY (evidence_id);

ALTER TABLE ONLY finance.supplier_payment_reversal_approvals
    ADD CONSTRAINT supplier_payment_reversal_approvals_pkey PRIMARY KEY (reversal_approval_id);

ALTER TABLE ONLY finance.supplier_payment_reversal_approvals
    ADD CONSTRAINT supplier_payment_reversal_approvals_reversal_id_key UNIQUE (reversal_id);
ALTER TABLE ONLY finance.supplier_payment_reversals
    ADD CONSTRAINT supplier_payment_reversals_pkey PRIMARY KEY (reversal_id);

ALTER TABLE ONLY finance.supplier_payment_reversals
    ADD CONSTRAINT supplier_payment_reversals_reversal_reference_key UNIQUE (reversal_reference);

ALTER TABLE ONLY finance.supplier_payment_reversals
    ADD CONSTRAINT supplier_payment_reversals_supplier_payment_id_key UNIQUE (supplier_payment_id);

ALTER TABLE ONLY finance.supplier_payments
    ADD CONSTRAINT supplier_payments_payment_reference_key UNIQUE (payment_reference);

ALTER TABLE ONLY finance.supplier_payments
    ADD CONSTRAINT supplier_payments_pkey PRIMARY KEY (supplier_payment_id);

ALTER TABLE ONLY finance.supplier_performance_reviews
    ADD CONSTRAINT supplier_performance_reviews_pkey PRIMARY KEY (performance_review_id);

ALTER TABLE ONLY finance.supplier_quotation_items
    ADD CONSTRAINT supplier_quotation_items_pkey PRIMARY KEY (quotation_item_id);

ALTER TABLE ONLY finance.supplier_quotations
    ADD CONSTRAINT supplier_quotations_pkey PRIMARY KEY (quotation_id);
ALTER TABLE ONLY finance.supplier_quotations
    ADD CONSTRAINT supplier_quotations_quotation_reference_key UNIQUE (quotation_reference);

ALTER TABLE ONLY finance.supplier_reconciliation_discrepancies
    ADD CONSTRAINT supplier_reconciliation_discrepancies_pkey PRIMARY KEY (discrepancy_id);

ALTER TABLE ONLY finance.supplier_restrictions
    ADD CONSTRAINT supplier_restrictions_pkey PRIMARY KEY (restriction_id);

ALTER TABLE ONLY finance.supplier_restrictions
    ADD CONSTRAINT supplier_restrictions_restriction_reference_key UNIQUE (restriction_reference);

ALTER TABLE ONLY finance.supplier_risk_assessments
    ADD CONSTRAINT supplier_risk_assessments_assessment_reference_key UNIQUE (assessment_reference);

ALTER TABLE ONLY finance.supplier_risk_assessments
    ADD CONSTRAINT supplier_risk_assessments_pkey PRIMARY KEY (risk_assessment_id);

ALTER TABLE ONLY finance.supplier_selections
    ADD CONSTRAINT supplier_selections_pkey PRIMARY KEY (selection_id);

ALTER TABLE ONLY finance.supplier_selections
    ADD CONSTRAINT supplier_selections_selection_reference_key UNIQUE (selection_reference);
ALTER TABLE ONLY finance.suppliers
    ADD CONSTRAINT suppliers_pkey PRIMARY KEY (supplier_id);

ALTER TABLE ONLY finance.suppliers
    ADD CONSTRAINT suppliers_supplier_reference_key UNIQUE (supplier_reference);

ALTER TABLE ONLY finance.bank_statements
    ADD CONSTRAINT uq_bank_statement_reference UNIQUE (bank_account_id, statement_reference);

ALTER TABLE ONLY finance.bank_statement_transactions
    ADD CONSTRAINT uq_bank_statement_transaction UNIQUE (bank_account_reference, statement_reference, transaction_reference);

ALTER TABLE ONLY finance.exchange_rates
    ADD CONSTRAINT uq_exchange_rate_effective_date UNIQUE (from_currency_id, to_currency_id, effective_date);

ALTER TABLE ONLY finance.financial_period_approvals
    ADD CONSTRAINT uq_financial_period_approval_stage UNIQUE (period_closure_id, approval_stage);

ALTER TABLE ONLY finance.journal_entry_lines
    ADD CONSTRAINT uq_journal_line_number UNIQUE (journal_entry_id, line_number);

ALTER TABLE ONLY finance.financial_period_reconciliation_checklist
    ADD CONSTRAINT uq_period_control UNIQUE (period_closure_id, control_reference);
ALTER TABLE ONLY finance.supplier_selections
    ADD CONSTRAINT uq_purchase_request_quotation_selection UNIQUE (purchase_request_id, quotation_id);

ALTER TABLE ONLY finance.supplier_quotation_items
    ADD CONSTRAINT uq_quotation_request_item UNIQUE (quotation_id, purchase_request_item_id);

ALTER TABLE ONLY finance.bank_statement_closure_cycles
    ADD CONSTRAINT uq_statement_closure_cycle UNIQUE (closure_id, cycle_number);

ALTER TABLE ONLY finance.supplier_branches
    ADD CONSTRAINT uq_supplier_branch_code UNIQUE (supplier_id, branch_code);

ALTER TABLE ONLY finance.supplier_credit_notes
    ADD CONSTRAINT uq_supplier_credit_note_number UNIQUE (supplier_id, credit_note_number);

ALTER TABLE ONLY finance.supplier_invoices
    ADD CONSTRAINT uq_supplier_invoice_number UNIQUE (supplier_id, supplier_invoice_number);

ALTER TABLE ONLY finance.supplier_performance_reviews
    ADD CONSTRAINT uq_supplier_review_period UNIQUE (supplier_id, review_period_start, review_period_end);
-- =====================================================
-- 6. HR PRIMARY KEY AND UNIQUE CONSTRAINTS
-- =====================================================

ALTER TABLE ONLY hr.employee_attendance
    ADD CONSTRAINT employee_attendance_pkey PRIMARY KEY (attendance_id);

ALTER TABLE ONLY hr.employee_leave_requests
    ADD CONSTRAINT employee_leave_requests_pkey PRIMARY KEY (leave_request_id);

ALTER TABLE ONLY hr.employee_payroll
    ADD CONSTRAINT employee_payroll_pkey PRIMARY KEY (payroll_id);

ALTER TABLE ONLY hr.salary_payments
    ADD CONSTRAINT salary_payments_payment_reference_key UNIQUE (payment_reference);

ALTER TABLE ONLY hr.salary_payments
    ADD CONSTRAINT salary_payments_pkey PRIMARY KEY (salary_payment_id);

ALTER TABLE ONLY hr.employee_attendance
    ADD CONSTRAINT uq_employee_attendance_date UNIQUE (employee_id, attendance_date);

ALTER TABLE ONLY hr.employee_payroll
    ADD CONSTRAINT uq_employee_payroll_month UNIQUE (employee_id, payroll_month);
-- =====================================================
-- 7. INVENTORY PRIMARY KEY AND UNIQUE CONSTRAINTS
-- =====================================================

ALTER TABLE ONLY inventory.batch_storage
    ADD CONSTRAINT batch_storage_pkey PRIMARY KEY (batch_storage_id);

ALTER TABLE ONLY inventory.cycle_count_schedules
    ADD CONSTRAINT cycle_count_schedules_pkey PRIMARY KEY (schedule_id);

ALTER TABLE ONLY inventory.cycle_count_schedules
    ADD CONSTRAINT cycle_count_schedules_schedule_reference_key UNIQUE (schedule_reference);

ALTER TABLE ONLY inventory.expired_stock
    ADD CONSTRAINT expired_stock_expiry_reference_key UNIQUE (expiry_reference);

ALTER TABLE ONLY inventory.expired_stock
    ADD CONSTRAINT expired_stock_pkey PRIMARY KEY (expired_stock_id);

ALTER TABLE ONLY inventory.expiry_monitoring
    ADD CONSTRAINT expiry_monitoring_pkey PRIMARY KEY (expiry_monitoring_id);

ALTER TABLE ONLY inventory.goods_receipt_items
    ADD CONSTRAINT goods_receipt_items_pkey PRIMARY KEY (goods_receipt_item_id);

ALTER TABLE ONLY inventory.goods_receipts
    ADD CONSTRAINT goods_receipts_pkey PRIMARY KEY (goods_receipt_id);

ALTER TABLE ONLY inventory.goods_receipts
    ADD CONSTRAINT goods_receipts_receipt_reference_key UNIQUE (receipt_reference);
ALTER TABLE ONLY inventory.inventory_approvals
    ADD CONSTRAINT inventory_approvals_pkey PRIMARY KEY (inventory_approval_id);

ALTER TABLE ONLY inventory.inventory_audit_logs
    ADD CONSTRAINT inventory_audit_logs_pkey PRIMARY KEY (audit_log_id);

ALTER TABLE ONLY inventory.inventory_documents
    ADD CONSTRAINT inventory_documents_document_reference_key UNIQUE (document_reference);

ALTER TABLE ONLY inventory.inventory_documents
    ADD CONSTRAINT inventory_documents_pkey PRIMARY KEY (inventory_document_id);

ALTER TABLE ONLY inventory.inventory_valuations
    ADD CONSTRAINT inventory_valuations_pkey PRIMARY KEY (valuation_id);

ALTER TABLE ONLY inventory.inventory_valuations
    ADD CONSTRAINT inventory_valuations_valuation_reference_key UNIQUE (valuation_reference);

ALTER TABLE ONLY inventory.item_categories
    ADD CONSTRAINT item_categories_category_code_key UNIQUE (category_code);

ALTER TABLE ONLY inventory.item_categories
    ADD CONSTRAINT item_categories_pkey PRIMARY KEY (category_id);

ALTER TABLE ONLY inventory.units_of_measure
    ADD CONSTRAINT units_of_measure_pkey PRIMARY KEY (unit_id);

ALTER TABLE ONLY inventory.units_of_measure
    ADD CONSTRAINT units_of_measure_unit_code_key UNIQUE (unit_code);
ALTER TABLE ONLY inventory.expiry_monitoring
    ADD CONSTRAINT uq_batch_expiry_stage UNIQUE (batch_id, alert_stage);

ALTER TABLE ONLY inventory.batch_storage
    ADD CONSTRAINT uq_batch_storage_location UNIQUE (batch_id, storage_location_id);

ALTER TABLE ONLY inventory.goods_receipt_items
    ADD CONSTRAINT uq_goods_receipt_purchase_item UNIQUE (goods_receipt_id, purchase_order_item_id);

ALTER TABLE ONLY inventory.meal_inventory_mappings
    ADD CONSTRAINT uq_inventory_item_mapping UNIQUE (item_id);

ALTER TABLE ONLY inventory.stock_batches
    ADD CONSTRAINT uq_item_batch_number UNIQUE (item_id, batch_number);

ALTER TABLE ONLY inventory.item_reorder_settings
    ADD CONSTRAINT uq_item_reorder_setting UNIQUE (item_id);

ALTER TABLE ONLY inventory.stock_balances
    ADD CONSTRAINT uq_item_storage_balance UNIQUE (item_id, storage_location_id);

ALTER TABLE ONLY inventory.item_unit_conversions
    ADD CONSTRAINT uq_item_unit_conversion UNIQUE (item_id, from_unit_id, to_unit_id);

ALTER TABLE ONLY inventory.stock_reconciliations
    ADD CONSTRAINT uq_stocktake_reconciliation UNIQUE (stocktake_id);

ALTER TABLE ONLY inventory.unit_conversions
    ADD CONSTRAINT uq_unit_conversion UNIQUE (from_unit_id, to_unit_id);

ALTER TABLE ONLY inventory.storage_locations
    ADD CONSTRAINT uq_warehouse_location UNIQUE (warehouse_id, location_code);
ALTER TABLE ONLY inventory.stock_adjustments
    ADD CONSTRAINT stock_adjustments_adjustment_reference_key UNIQUE (adjustment_reference);

ALTER TABLE ONLY inventory.stock_adjustments
    ADD CONSTRAINT stock_adjustments_pkey PRIMARY KEY (adjustment_id);

ALTER TABLE ONLY inventory.stock_alerts
    ADD CONSTRAINT stock_alerts_alert_reference_key UNIQUE (alert_reference);

ALTER TABLE ONLY inventory.stock_alerts
    ADD CONSTRAINT stock_alerts_pkey PRIMARY KEY (stock_alert_id);

ALTER TABLE ONLY inventory.stock_balances
    ADD CONSTRAINT stock_balances_pkey PRIMARY KEY (stock_balance_id);

ALTER TABLE ONLY inventory.stock_batches
    ADD CONSTRAINT stock_batches_pkey PRIMARY KEY (batch_id);

ALTER TABLE ONLY inventory.stock_issues
    ADD CONSTRAINT stock_issues_issue_reference_key UNIQUE (issue_reference);

ALTER TABLE ONLY inventory.stock_issues
    ADD CONSTRAINT stock_issues_pkey PRIMARY KEY (stock_issue_id);

ALTER TABLE ONLY inventory.stock_movement_approvals
    ADD CONSTRAINT stock_movement_approvals_pkey PRIMARY KEY (movement_approval_id);

ALTER TABLE ONLY inventory.stock_movements
    ADD CONSTRAINT stock_movements_pkey PRIMARY KEY (stock_movement_id);

ALTER TABLE ONLY inventory.stock_receipt_inspections
    ADD CONSTRAINT stock_receipt_inspections_pkey PRIMARY KEY (inspection_id);

ALTER TABLE ONLY inventory.stock_reconciliation_items
    ADD CONSTRAINT stock_reconciliation_items_pkey PRIMARY KEY (reconciliation_item_id);

ALTER TABLE ONLY inventory.stock_reconciliations
    ADD CONSTRAINT stock_reconciliations_pkey PRIMARY KEY (reconciliation_id);

ALTER TABLE ONLY inventory.stock_reconciliations
    ADD CONSTRAINT stock_reconciliations_reconciliation_reference_key UNIQUE (reconciliation_reference);

ALTER TABLE ONLY inventory.stock_replenishment_requests
    ADD CONSTRAINT stock_replenishment_requests_pkey PRIMARY KEY (replenishment_request_id);

ALTER TABLE ONLY inventory.stock_replenishment_requests
    ADD CONSTRAINT stock_replenishment_requests_replenishment_reference_key UNIQUE (replenishment_reference);

ALTER TABLE ONLY inventory.stock_reservations
    ADD CONSTRAINT stock_reservations_pkey PRIMARY KEY (reservation_id);

ALTER TABLE ONLY inventory.meal_inventory_mappings
    ADD CONSTRAINT meal_inventory_mappings_pkey PRIMARY KEY (mapping_id);

ALTER TABLE ONLY inventory.quality_releases
    ADD CONSTRAINT quality_releases_inventory_approval_id_key UNIQUE (inventory_approval_id);

ALTER TABLE ONLY inventory.quality_releases
    ADD CONSTRAINT quality_releases_pkey PRIMARY KEY (quality_release_id);

ALTER TABLE ONLY inventory.quality_releases
    ADD CONSTRAINT quality_releases_stock_movement_id_key UNIQUE (stock_movement_id);

ALTER TABLE ONLY inventory.reorder_history
    ADD CONSTRAINT reorder_history_pkey PRIMARY KEY (reorder_history_id);
ALTER TABLE ONLY inventory.stock_reservations
    ADD CONSTRAINT stock_reservations_reservation_reference_key UNIQUE (reservation_reference);

ALTER TABLE ONLY inventory.stock_returns
    ADD CONSTRAINT stock_returns_pkey PRIMARY KEY (stock_return_id);

ALTER TABLE ONLY inventory.stock_returns
    ADD CONSTRAINT stock_returns_return_reference_key UNIQUE (return_reference);

ALTER TABLE ONLY inventory.stock_transfer_history
    ADD CONSTRAINT stock_transfer_history_pkey PRIMARY KEY (transfer_history_id);

ALTER TABLE ONLY inventory.stock_transfers
    ADD CONSTRAINT stock_transfers_pkey PRIMARY KEY (stock_transfer_id);

ALTER TABLE ONLY inventory.stock_transfers
    ADD CONSTRAINT stock_transfers_transfer_reference_key UNIQUE (transfer_reference);

ALTER TABLE ONLY inventory.stock_wastage
    ADD CONSTRAINT stock_wastage_pkey PRIMARY KEY (wastage_id);

ALTER TABLE ONLY inventory.stock_wastage
    ADD CONSTRAINT stock_wastage_wastage_reference_key UNIQUE (wastage_reference);

ALTER TABLE ONLY inventory.stocktake_items
    ADD CONSTRAINT stocktake_items_pkey PRIMARY KEY (stocktake_item_id);

ALTER TABLE ONLY inventory.stocktakes
    ADD CONSTRAINT stocktakes_pkey PRIMARY KEY (stocktake_id);

ALTER TABLE ONLY inventory.stocktakes
    ADD CONSTRAINT stocktakes_stocktake_reference_key UNIQUE (stocktake_reference);

ALTER TABLE ONLY inventory.storage_locations
    ADD CONSTRAINT storage_locations_pkey PRIMARY KEY (storage_location_id);

ALTER TABLE ONLY inventory.temperature_logs
    ADD CONSTRAINT temperature_logs_pkey PRIMARY KEY (temperature_log_id);

ALTER TABLE ONLY inventory.unit_conversions
    ADD CONSTRAINT unit_conversions_pkey PRIMARY KEY (conversion_id);

ALTER TABLE ONLY inventory.warehouses
    ADD CONSTRAINT warehouses_pkey PRIMARY KEY (warehouse_id);

ALTER TABLE ONLY inventory.warehouses
    ADD CONSTRAINT warehouses_warehouse_code_key UNIQUE (warehouse_code);
ALTER TABLE ONLY inventory.meal_inventory_mappings
    ADD CONSTRAINT uq_mapping_meal_pair UNIQUE (mapping_id, meal_id);

ALTER TABLE ONLY inventory.meal_inventory_mappings
    ADD CONSTRAINT uq_meal_inventory_mapping UNIQUE (meal_id, item_id);

ALTER TABLE ONLY inventory.stock_reconciliation_items
    ADD CONSTRAINT uq_reconciliation_stocktake_item UNIQUE (reconciliation_id, stocktake_item_id);

ALTER TABLE ONLY inventory.stock_batches
    ADD CONSTRAINT uq_stock_batch_item_pair UNIQUE (batch_id, item_id);

ALTER TABLE ONLY inventory.stock_batches
    ADD CONSTRAINT uq_stock_batches_production_batch UNIQUE (production_batch_id);

ALTER TABLE ONLY inventory.stocktake_items
    ADD CONSTRAINT uq_stocktake_item_location UNIQUE (stocktake_id, item_id, storage_location_id);
-- =====================================================
-- 8. PRODUCTION PRIMARY KEY AND UNIQUE CONSTRAINTS
-- =====================================================

ALTER TABLE ONLY production.equipment
    ADD CONSTRAINT equipment_equipment_code_key UNIQUE (equipment_code);

ALTER TABLE ONLY production.equipment
    ADD CONSTRAINT equipment_pkey PRIMARY KEY (equipment_id);

ALTER TABLE ONLY production.equipment_maintenance
    ADD CONSTRAINT equipment_maintenance_pkey PRIMARY KEY (maintenance_id);

ALTER TABLE ONLY production.ingredient_usage
    ADD CONSTRAINT ingredient_usage_pkey PRIMARY KEY (usage_id);

ALTER TABLE ONLY production.production_batches
    ADD CONSTRAINT production_batches_batch_number_key UNIQUE (batch_number);

ALTER TABLE ONLY production.production_batches
    ADD CONSTRAINT production_batches_pkey PRIMARY KEY (production_batch_id);

ALTER TABLE ONLY production.production_orders
    ADD CONSTRAINT production_orders_pkey PRIMARY KEY (production_order_id);

ALTER TABLE ONLY production.quality_inspections
    ADD CONSTRAINT quality_inspections_pkey PRIMARY KEY (inspection_id);

ALTER TABLE ONLY production.recipe_ingredients
    ADD CONSTRAINT recipe_ingredients_pkey PRIMARY KEY (recipe_ingredient_id);

ALTER TABLE ONLY production.recipe_ingredients
    ADD CONSTRAINT recipe_ingredients_recipe_id_item_id_key UNIQUE (recipe_id, item_id);

ALTER TABLE ONLY production.recipes
    ADD CONSTRAINT recipes_meal_id_recipe_version_key UNIQUE (meal_id, recipe_version);

ALTER TABLE ONLY production.recipes
    ADD CONSTRAINT recipes_pkey PRIMARY KEY (recipe_id);

ALTER TABLE ONLY production.production_batches
    ADD CONSTRAINT uq_production_batch_order_pair UNIQUE (production_batch_id, production_order_id);

ALTER TABLE ONLY production.production_batches
    ADD CONSTRAINT uq_production_batches_batch_order UNIQUE (production_batch_id, production_order_id);
-- =====================================================
-- 9. SALES PRIMARY KEY AND UNIQUE CONSTRAINTS
-- =====================================================

ALTER TABLE ONLY sales.customer_addresses
    ADD CONSTRAINT customer_addresses_pkey PRIMARY KEY (address_id);

ALTER TABLE ONLY sales.customer_communications
    ADD CONSTRAINT customer_communications_pkey PRIMARY KEY (communication_id);

ALTER TABLE ONLY sales.customer_complaints
    ADD CONSTRAINT customer_complaints_pkey PRIMARY KEY (complaint_id);

ALTER TABLE ONLY sales.customer_contacts
    ADD CONSTRAINT customer_contacts_pkey PRIMARY KEY (contact_id);

ALTER TABLE ONLY sales.customer_feedback
    ADD CONSTRAINT customer_feedback_pkey PRIMARY KEY (feedback_id);

ALTER TABLE ONLY sales.customer_follow_ups
    ADD CONSTRAINT customer_follow_ups_pkey PRIMARY KEY (follow_up_id);

ALTER TABLE ONLY sales.customer_orders
    ADD CONSTRAINT customer_orders_order_reference_key UNIQUE (order_reference);

ALTER TABLE ONLY sales.customer_orders
    ADD CONSTRAINT customer_orders_pkey PRIMARY KEY (order_id);

ALTER TABLE ONLY sales.customers
    ADD CONSTRAINT customers_pkey PRIMARY KEY (customer_id);

ALTER TABLE ONLY sales.delivery_attempts
    ADD CONSTRAINT delivery_attempts_pkey PRIMARY KEY (delivery_attempt_id);

ALTER TABLE ONLY sales.delivery_confirmations
    ADD CONSTRAINT delivery_confirmations_pkey PRIMARY KEY (confirmation_id);

ALTER TABLE ONLY sales.delivery_expenses
    ADD CONSTRAINT delivery_expenses_pkey PRIMARY KEY (delivery_expense_id);

ALTER TABLE ONLY sales.delivery_packaging
    ADD CONSTRAINT delivery_packaging_pkey PRIMARY KEY (delivery_packaging_id);

ALTER TABLE ONLY sales.delivery_status_history
    ADD CONSTRAINT delivery_status_history_pkey PRIMARY KEY (delivery_status_history_id);

ALTER TABLE ONLY sales.meals
    ADD CONSTRAINT meals_pkey PRIMARY KEY (meal_id);

ALTER TABLE ONLY sales.order_approvals
    ADD CONSTRAINT order_approvals_pkey PRIMARY KEY (approval_id);

ALTER TABLE ONLY sales.order_assignments
    ADD CONSTRAINT order_assignments_pkey PRIMARY KEY (assignment_id);

ALTER TABLE ONLY sales.order_audit_log
    ADD CONSTRAINT order_audit_log_pkey PRIMARY KEY (audit_id);

ALTER TABLE ONLY sales.order_cancellations
    ADD CONSTRAINT order_cancellations_order_id_key UNIQUE (order_id);

ALTER TABLE ONLY sales.order_cancellations
    ADD CONSTRAINT order_cancellations_pkey PRIMARY KEY (cancellation_id);

ALTER TABLE ONLY sales.order_confirmations
    ADD CONSTRAINT order_confirmations_order_id_key UNIQUE (order_id);

ALTER TABLE ONLY sales.order_confirmations
    ADD CONSTRAINT order_confirmations_pkey PRIMARY KEY (confirmation_id);
ALTER TABLE ONLY inventory.item_costs
    ADD CONSTRAINT item_costs_pkey PRIMARY KEY (item_cost_id);

ALTER TABLE ONLY inventory.item_reorder_settings
    ADD CONSTRAINT item_reorder_settings_pkey PRIMARY KEY (reorder_setting_id);

ALTER TABLE ONLY inventory.item_unit_conversions
    ADD CONSTRAINT item_unit_conversions_pkey PRIMARY KEY (item_unit_conversion_id);

ALTER TABLE ONLY inventory.items
    ADD CONSTRAINT items_pkey PRIMARY KEY (item_id);
ALTER TABLE ONLY inventory.items
    ADD CONSTRAINT items_item_code_key UNIQUE (item_code);
