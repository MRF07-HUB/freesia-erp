
-- FREESIA ERP
-- Database permissions and default privileges
-- Application role: freesia_app

-- =====================================================
-- 1. SCHEMA USAGE PERMISSIONS
-- =====================================================

GRANT USAGE ON SCHEMA core TO freesia_app;
GRANT USAGE ON SCHEMA finance TO freesia_app;
GRANT USAGE ON SCHEMA hr TO freesia_app;
GRANT USAGE ON SCHEMA inventory TO freesia_app;
GRANT USAGE ON SCHEMA production TO freesia_app;
GRANT USAGE ON SCHEMA sales TO freesia_app;


-- =====================================================
-- 2. FUNCTION PERMISSIONS
-- =====================================================

REVOKE ALL ON FUNCTION finance.log_customer_payment_status_change() FROM PUBLIC;

REVOKE ALL ON FUNCTION finance.reverse_customer_payment(
    p_payment_id integer,
    p_reversed_by integer,
    p_reversal_reason text
) FROM PUBLIC;

GRANT ALL ON FUNCTION finance.reverse_customer_payment(
    p_payment_id integer,
    p_reversed_by integer,
    p_reversal_reason text
) TO freesia_app;

REVOKE ALL ON FUNCTION finance.verify_customer_payment(
    p_payment_id integer,
    p_verified_by integer,
    p_verification_note text
) FROM PUBLIC;

GRANT ALL ON FUNCTION finance.verify_customer_payment(
    p_payment_id integer,
    p_verified_by integer,
    p_verification_note text
) TO freesia_app;

REVOKE ALL ON FUNCTION sales.apply_order_item_modification(
    p_modification_id integer,
    p_order_item_id integer,
    p_changed_by integer,
    p_change_reason text,
    p_changes jsonb
) FROM PUBLIC;

GRANT ALL ON FUNCTION sales.apply_order_item_modification(
    p_modification_id integer,
    p_order_item_id integer,
    p_changed_by integer,
    p_change_reason text,
    p_changes jsonb
) TO freesia_app;

REVOKE ALL ON FUNCTION sales.log_delivery_status_change() FROM PUBLIC;


-- =====================================================
-- 3. CORE TABLE PERMISSIONS
-- =====================================================

GRANT SELECT ON TABLE core.departments TO freesia_app;
GRANT SELECT ON TABLE core.employees TO freesia_app;
GRANT SELECT ON TABLE core.organizational_units TO freesia_app;
GRANT SELECT ON TABLE core.system_roles TO freesia_app;
GRANT SELECT ON TABLE core.user_accounts TO freesia_app;


-- =====================================================
-- 4. FINANCE TABLE PERMISSIONS
-- =====================================================

GRANT SELECT ON TABLE finance.cash_deposits TO freesia_app;
GRANT SELECT ON TABLE finance.cash_reconciliation_adjustments TO freesia_app;
GRANT SELECT ON TABLE finance.cash_reconciliations TO freesia_app;
GRANT SELECT ON TABLE finance.chart_of_accounts TO freesia_app;
GRANT SELECT ON TABLE finance.company_bank_accounts TO freesia_app;
GRANT SELECT ON TABLE finance.currencies TO freesia_app;
GRANT SELECT ON TABLE finance.customer_account_statements TO freesia_app;
GRANT SELECT ON TABLE finance.customer_invoices TO freesia_app;
GRANT SELECT ON TABLE finance.customer_payment_receipts TO freesia_app;
GRANT SELECT ON TABLE finance.customer_payments TO freesia_app;
GRANT SELECT ON TABLE finance.customer_refunds TO freesia_app;
GRANT SELECT ON TABLE finance.exchange_rates TO freesia_app;
GRANT SELECT ON TABLE finance.expense_documents TO freesia_app;
GRANT SELECT ON TABLE finance.expense_payments TO freesia_app;
GRANT SELECT ON TABLE finance.expense_requests TO freesia_app;
GRANT SELECT ON TABLE finance.financial_period_approvals TO freesia_app;
GRANT SELECT ON TABLE finance.financial_period_closures TO freesia_app;
GRANT SELECT ON TABLE finance.financial_period_control_templates TO freesia_app;
GRANT SELECT ON TABLE finance.financial_period_follow_up_history TO freesia_app;
GRANT SELECT ON TABLE finance.financial_period_follow_ups TO freesia_app;
GRANT SELECT ON TABLE finance.financial_period_reconciliation_checklist TO freesia_app;
GRANT SELECT ON TABLE finance.financial_periods TO freesia_app;
GRANT SELECT ON TABLE finance.goods_received_note_items TO freesia_app;
GRANT SELECT ON TABLE finance.goods_received_notes TO freesia_app;
GRANT SELECT ON TABLE finance.journal_entries TO freesia_app;
GRANT SELECT ON TABLE finance.journal_entry_lines TO freesia_app;
GRANT SELECT ON TABLE finance.journal_reversals TO freesia_app;
GRANT SELECT ON TABLE finance.payment_evidence TO freesia_app;
GRANT SELECT ON TABLE finance.petty_cash_claim_documents TO freesia_app;
GRANT SELECT ON TABLE finance.petty_cash_expense_claims TO freesia_app;
GRANT SELECT ON TABLE finance.petty_cash_funds TO freesia_app;
GRANT SELECT ON TABLE finance.petty_cash_replenishments TO freesia_app;
GRANT SELECT ON TABLE finance.petty_cash_transactions TO freesia_app;


-- =====================================================
-- 5. REMAINING FINANCE TABLE PERMISSIONS
-- =====================================================

GRANT SELECT ON TABLE finance.purchase_order_approvals TO freesia_app;
GRANT SELECT ON TABLE finance.purchase_order_items TO freesia_app;
GRANT SELECT ON TABLE finance.purchase_orders TO freesia_app;
GRANT SELECT ON TABLE finance.purchase_request_items TO freesia_app;
GRANT SELECT ON TABLE finance.purchase_requests TO freesia_app;
GRANT SELECT ON TABLE finance.supplier_account_reconciliations TO freesia_app;
GRANT SELECT ON TABLE finance.supplier_account_transactions TO freesia_app;
GRANT SELECT ON TABLE finance.supplier_branch_contacts TO freesia_app;
GRANT SELECT ON TABLE finance.supplier_branches TO freesia_app;
GRANT SELECT ON TABLE finance.supplier_communications TO freesia_app;
GRANT SELECT ON TABLE finance.supplier_contacts TO freesia_app;
GRANT SELECT ON TABLE finance.supplier_contract_items TO freesia_app;
GRANT SELECT ON TABLE finance.supplier_contract_renewals TO freesia_app;
GRANT SELECT ON TABLE finance.supplier_contracts TO freesia_app;
GRANT SELECT ON TABLE finance.supplier_corrective_actions TO freesia_app;
GRANT SELECT ON TABLE finance.supplier_credit_note_items TO freesia_app;
GRANT SELECT ON TABLE finance.supplier_credit_notes TO freesia_app;
GRANT SELECT ON TABLE finance.supplier_delivery_inspections TO freesia_app;
GRANT SELECT ON TABLE finance.supplier_delivery_schedules TO freesia_app;
GRANT SELECT ON TABLE finance.supplier_delivery_shortages TO freesia_app;
GRANT SELECT ON TABLE finance.supplier_documents TO freesia_app;
GRANT SELECT ON TABLE finance.supplier_evaluations TO freesia_app;
GRANT SELECT ON TABLE finance.supplier_invoice_items TO freesia_app;
GRANT SELECT ON TABLE finance.supplier_invoices TO freesia_app;
GRANT SELECT ON TABLE finance.supplier_payment_approvals TO freesia_app;
GRANT SELECT ON TABLE finance.supplier_payment_evidence TO freesia_app;
GRANT SELECT ON TABLE finance.supplier_payment_reversal_approvals TO freesia_app;
GRANT SELECT ON TABLE finance.supplier_payment_reversals TO freesia_app;
GRANT SELECT ON TABLE finance.supplier_payments TO freesia_app;
GRANT SELECT ON TABLE finance.supplier_performance_reviews TO freesia_app;
GRANT SELECT ON TABLE finance.supplier_quotation_items TO freesia_app;
GRANT SELECT ON TABLE finance.supplier_quotations TO freesia_app;
GRANT SELECT ON TABLE finance.supplier_reconciliation_discrepancies TO freesia_app;
GRANT SELECT ON TABLE finance.supplier_restrictions TO freesia_app;
GRANT SELECT ON TABLE finance.supplier_risk_assessments TO freesia_app;
GRANT SELECT ON TABLE finance.supplier_selections TO freesia_app;
GRANT SELECT ON TABLE finance.suppliers TO freesia_app;



-- =====================================================
-- 6. FINANCE REPORTING VIEW PERMISSIONS
-- =====================================================

GRANT SELECT ON TABLE finance.vw_accounts_payable_dashboard TO freesia_app;
GRANT SELECT ON TABLE finance.vw_accounts_payable_aging TO freesia_app;
GRANT SELECT ON TABLE finance.vw_accounts_payable_aging_summary TO freesia_app;
GRANT SELECT ON TABLE finance.vw_accounts_payable_management_summary TO freesia_app;
GRANT SELECT ON TABLE finance.vw_bank_reconciliation_management_dashboard TO freesia_app;
GRANT SELECT ON TABLE finance.vw_bank_reconciliation_audit_management TO freesia_app;
GRANT SELECT ON TABLE finance.vw_bank_reconciliation_control_exceptions TO freesia_app;
GRANT SELECT ON TABLE finance.vw_bank_reconciliation_control_summary TO freesia_app;
GRANT SELECT ON TABLE finance.vw_bank_reconciliation_detail TO freesia_app;
GRANT SELECT ON TABLE finance.vw_bank_reconciliation_exception_register TO freesia_app;
GRANT SELECT ON TABLE finance.vw_bank_reconciliation_readiness TO freesia_app;
GRANT SELECT ON TABLE finance.vw_bank_reconciliation_financial_control_dashboard TO freesia_app;
GRANT SELECT ON TABLE finance.vw_bank_reconciliation_lifecycle_audit TO freesia_app;
GRANT SELECT ON TABLE finance.vw_bank_reconciliation_summary TO freesia_app;
GRANT SELECT ON TABLE finance.vw_bank_statement_closure_audit_history TO freesia_app;
GRANT SELECT ON TABLE finance.vw_bank_statement_reopening_audit TO freesia_app;
GRANT SELECT ON TABLE finance.vw_bank_transaction_correction_audit TO freesia_app;
GRANT SELECT ON TABLE finance.vw_customer_collection_report TO freesia_app;
GRANT SELECT ON TABLE finance.vw_procurement_performance TO freesia_app;
GRANT SELECT ON TABLE finance.vw_procurement_dashboard_summary TO freesia_app;
GRANT SELECT ON TABLE finance.vw_supplier_delivery_performance TO freesia_app;
GRANT SELECT ON TABLE finance.vw_supplier_performance_v2 TO freesia_app;
GRANT SELECT ON TABLE finance.vw_supplier_management_dashboard TO freesia_app;
GRANT SELECT ON TABLE finance.vw_procurement_management_dashboard TO freesia_app;
GRANT SELECT ON TABLE finance.vw_supplier_payment_planning TO freesia_app;
GRANT SELECT ON TABLE finance.vw_supplier_cash_requirements_forecast TO freesia_app;
GRANT SELECT ON TABLE finance.vw_finance_management_dashboard TO freesia_app;
GRANT SELECT ON TABLE finance.vw_financial_period_bank_reconciliation TO freesia_app;
GRANT SELECT ON TABLE finance.vw_financial_period_checklist_progress TO freesia_app;
GRANT SELECT ON TABLE finance.vw_financial_period_close_management_dashboard TO freesia_app;
GRANT SELECT ON TABLE finance.vw_financial_period_control_audit TO freesia_app;
GRANT SELECT ON TABLE finance.vw_financial_period_follow_up_details TO freesia_app;
GRANT SELECT ON TABLE finance.vw_financial_period_follow_up_employee_dashboard TO freesia_app;
GRANT SELECT ON TABLE finance.vw_financial_period_follow_up_summary TO freesia_app;
GRANT SELECT ON TABLE finance.vw_financial_period_management_action_list TO freesia_app;
GRANT SELECT ON TABLE finance.vw_financial_period_management_risk_dashboard TO freesia_app;
GRANT SELECT ON TABLE finance.vw_financial_period_risk_by_control_dashboard TO freesia_app;


-- =====================================================
-- 7. ADDITIONAL FINANCE VIEW PERMISSIONS
-- =====================================================

GRANT SELECT ON TABLE finance.vw_management_kpi_dashboard TO freesia_app;
GRANT SELECT ON TABLE finance.vw_supplier_accounts_payable TO freesia_app;
GRANT SELECT ON TABLE finance.vw_supplier_payment_bank_matching TO freesia_app;
GRANT SELECT ON TABLE finance.vw_supplier_performance TO freesia_app;


-- =====================================================
-- 8. SALES TABLE AND VIEW PERMISSIONS
-- =====================================================

GRANT SELECT ON TABLE sales.customer_orders TO freesia_app;
GRANT SELECT ON TABLE sales.order_items TO freesia_app;
GRANT SELECT ON TABLE sales.vw_management_sales_report TO freesia_app;


-- =====================================================
-- 9. HR TABLE PERMISSIONS
-- =====================================================

GRANT SELECT ON TABLE hr.employee_attendance TO freesia_app;
GRANT SELECT ON TABLE hr.employee_leave_requests TO freesia_app;
GRANT SELECT ON TABLE hr.employee_payroll TO freesia_app;
GRANT SELECT ON TABLE hr.salary_payments TO freesia_app;


-- =====================================================
-- 10. INVENTORY TABLE PERMISSIONS
-- =====================================================

GRANT SELECT ON TABLE inventory.batch_storage TO freesia_app;
GRANT SELECT ON TABLE inventory.cycle_count_schedules TO freesia_app;
GRANT SELECT ON TABLE inventory.expired_stock TO freesia_app;
GRANT SELECT ON TABLE inventory.expiry_monitoring TO freesia_app;
GRANT SELECT ON TABLE inventory.inventory_approvals TO freesia_app;
GRANT SELECT ON TABLE inventory.inventory_audit_logs TO freesia_app;
GRANT SELECT ON TABLE inventory.inventory_documents TO freesia_app;
GRANT SELECT ON TABLE inventory.inventory_valuations TO freesia_app;
GRANT SELECT ON TABLE inventory.item_categories TO freesia_app;
GRANT SELECT ON TABLE inventory.item_costs TO freesia_app;
GRANT SELECT ON TABLE inventory.item_reorder_settings TO freesia_app;
GRANT SELECT ON TABLE inventory.item_unit_conversions TO freesia_app;
GRANT SELECT ON TABLE inventory.items TO freesia_app;
GRANT SELECT ON TABLE inventory.meal_inventory_mappings TO freesia_app;
GRANT SELECT ON TABLE inventory.quality_releases TO freesia_app;
GRANT SELECT ON TABLE inventory.reorder_history TO freesia_app;
GRANT SELECT ON TABLE inventory.stock_adjustments TO freesia_app;
GRANT SELECT ON TABLE inventory.stock_alerts TO freesia_app;
GRANT SELECT ON TABLE inventory.stock_balances TO freesia_app;
GRANT SELECT ON TABLE inventory.stock_batches TO freesia_app;
GRANT SELECT ON TABLE inventory.stock_issues TO freesia_app;
GRANT SELECT ON TABLE inventory.stock_movement_approvals TO freesia_app;
GRANT SELECT ON TABLE inventory.stock_movements TO freesia_app;
GRANT SELECT ON TABLE inventory.stock_receipt_inspections TO freesia_app;
GRANT SELECT ON TABLE inventory.stock_reconciliation_items TO freesia_app;
GRANT SELECT ON TABLE inventory.stock_reconciliations TO freesia_app;
GRANT SELECT ON TABLE inventory.stock_replenishment_requests TO freesia_app;
GRANT SELECT ON TABLE inventory.stock_reservations TO freesia_app;
GRANT SELECT ON TABLE inventory.stock_returns TO freesia_app;
GRANT SELECT ON TABLE inventory.stock_transfer_history TO freesia_app;
GRANT SELECT ON TABLE inventory.stock_transfers TO freesia_app;
GRANT SELECT ON TABLE inventory.stock_wastage TO freesia_app;
GRANT SELECT ON TABLE inventory.stocktake_items TO freesia_app;
GRANT SELECT ON TABLE inventory.stocktakes TO freesia_app;
GRANT SELECT ON TABLE inventory.storage_locations TO freesia_app;
GRANT SELECT ON TABLE inventory.temperature_logs TO freesia_app;
GRANT SELECT ON TABLE inventory.unit_conversions TO freesia_app;
GRANT SELECT ON TABLE inventory.units_of_measure TO freesia_app;


-- =====================================================
-- 11. INVENTORY REPORTING VIEW PERMISSIONS
-- =====================================================

GRANT SELECT ON TABLE inventory.vw_inventory_performance TO freesia_app;
GRANT SELECT ON TABLE inventory.warehouses TO freesia_app;
GRANT SELECT ON TABLE inventory.vw_inventory_valuation_report TO freesia_app;
GRANT SELECT ON TABLE inventory.vw_inventory_valuation_summary TO freesia_app;
GRANT SELECT ON TABLE inventory.vw_low_stock TO freesia_app;
GRANT SELECT ON TABLE inventory.vw_stock_summary TO freesia_app;


-- =====================================================
-- 12. PRODUCTION TABLE PERMISSIONS
-- =====================================================

GRANT SELECT ON TABLE production.equipment TO freesia_app;
GRANT SELECT ON TABLE production.equipment_maintenance TO freesia_app;
GRANT SELECT ON TABLE production.ingredient_usage TO freesia_app;
GRANT SELECT ON TABLE production.production_batches TO freesia_app;
GRANT SELECT ON TABLE production.production_orders TO freesia_app;
GRANT SELECT ON TABLE production.quality_inspections TO freesia_app;
GRANT SELECT ON TABLE production.recipe_ingredients TO freesia_app;
GRANT SELECT ON TABLE production.recipes TO freesia_app;


-- =====================================================
-- 13. PRODUCTION REPORTING VIEW PERMISSIONS
-- =====================================================

GRANT SELECT ON TABLE production.vw_ingredient_variance TO freesia_app;
GRANT SELECT ON TABLE production.vw_management_production_report TO freesia_app;
GRANT SELECT ON TABLE production.vw_production_quality_performance TO freesia_app;
GRANT SELECT ON TABLE production.vw_production_summary TO freesia_app;

-- =====================================================
-- 14. REMAINING SALES TABLE PERMISSIONS
-- =====================================================

GRANT SELECT ON TABLE sales.customer_addresses TO freesia_app;
GRANT SELECT ON TABLE sales.customer_communications TO freesia_app;
GRANT SELECT ON TABLE sales.customer_complaints TO freesia_app;
GRANT SELECT ON TABLE sales.customer_contacts TO freesia_app;
GRANT SELECT ON TABLE sales.customer_feedback TO freesia_app;
GRANT SELECT ON TABLE sales.customer_follow_ups TO freesia_app;
GRANT SELECT ON TABLE sales.delivery_attempts TO freesia_app;
GRANT SELECT ON TABLE sales.delivery_confirmations TO freesia_app;
GRANT SELECT ON TABLE sales.delivery_expenses TO freesia_app;
GRANT SELECT ON TABLE sales.delivery_packaging TO freesia_app;
GRANT SELECT ON TABLE sales.delivery_status_history TO freesia_app;
GRANT SELECT ON TABLE sales.meals TO freesia_app;
GRANT SELECT ON TABLE sales.order_approvals TO freesia_app;
GRANT SELECT ON TABLE sales.order_assignments TO freesia_app;
GRANT SELECT ON TABLE sales.order_audit_log TO freesia_app;
GRANT SELECT ON TABLE sales.order_cancellations TO freesia_app;
GRANT SELECT ON TABLE sales.order_confirmations TO freesia_app;
GRANT SELECT ON TABLE sales.order_deliveries TO freesia_app;
GRANT SELECT ON TABLE sales.order_delivery_addresses TO freesia_app;
GRANT SELECT ON TABLE sales.order_documents TO freesia_app;
GRANT SELECT ON TABLE sales.order_internal_notes TO freesia_app;
GRANT SELECT ON TABLE sales.order_item_customisations TO freesia_app;
GRANT SELECT ON TABLE sales.order_modification_requests TO freesia_app;
GRANT SELECT ON TABLE sales.order_price_adjustments TO freesia_app;
GRANT SELECT ON TABLE sales.order_priorities TO freesia_app;
GRANT SELECT ON TABLE sales.order_sources TO freesia_app;
GRANT SELECT ON TABLE sales.order_status_history TO freesia_app;
GRANT SELECT ON TABLE sales.order_tag_assignments TO freesia_app;
GRANT SELECT ON TABLE sales.order_tags TO freesia_app;
GRANT SELECT ON TABLE sales.returned_meal_inspections TO freesia_app;


-- =====================================================
-- 15. DEFAULT TABLE PERMISSIONS
-- =====================================================

ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA core
GRANT SELECT ON TABLES TO freesia_app;

ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA finance
GRANT SELECT ON TABLES TO freesia_app;

ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA hr
GRANT SELECT ON TABLES TO freesia_app;

ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA inventory
GRANT SELECT ON TABLES TO freesia_app;

ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA production
GRANT SELECT ON TABLES TO freesia_app;

ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA sales
GRANT SELECT ON TABLES TO freesia_app;








