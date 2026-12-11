-- FREESIA ERP
-- PostgreSQL trigger definitions
-- Extracted from PostgreSQL database dump

-- =====================================================
-- 1. FINANCE SCHEMA TRIGGERS
-- =====================================================

CREATE TRIGGER trg_apply_approved_bank_transaction_correction
AFTER UPDATE ON finance.bank_transaction_corrections
FOR EACH ROW
WHEN (((new.approval_status)::text = 'Approved'::text))
EXECUTE FUNCTION finance.apply_approved_bank_transaction_correction();

CREATE TRIGGER trg_apply_financial_period_approval_status
AFTER UPDATE OF approval_status ON finance.financial_period_approvals
FOR EACH ROW
EXECUTE FUNCTION finance.apply_financial_period_approval_status();

CREATE TRIGGER trg_archive_bank_reconciliation_match
BEFORE UPDATE ON finance.bank_reconciliation_matches
FOR EACH ROW
EXECUTE FUNCTION finance.archive_bank_reconciliation_match();

CREATE TRIGGER trg_complete_bank_statement_reclosure
AFTER INSERT ON finance.bank_statement_closure_cycles
FOR EACH ROW
EXECUTE FUNCTION finance.complete_bank_statement_reclosure();

CREATE TRIGGER trg_follow_up_resolution_timestamp
BEFORE UPDATE OF follow_up_status ON finance.financial_period_follow_ups
FOR EACH ROW
EXECUTE FUNCTION finance.set_follow_up_resolution_timestamp();

CREATE TRIGGER trg_follow_up_updated_at
BEFORE UPDATE ON finance.financial_period_follow_ups
FOR EACH ROW
EXECUTE FUNCTION finance.set_follow_up_updated_at();

CREATE TRIGGER trg_guard_bank_reconciliation_match_status
BEFORE UPDATE OF matching_status ON finance.bank_reconciliation_matches
FOR EACH ROW
EXECUTE FUNCTION finance.guard_bank_reconciliation_match_status();

CREATE TRIGGER trg_log_customer_payment_status_change
AFTER UPDATE OF payment_status ON finance.customer_payments
FOR EACH ROW
EXECUTE FUNCTION finance.log_customer_payment_status_change();

CREATE TRIGGER trg_log_follow_up_status_change
AFTER UPDATE OF follow_up_status ON finance.financial_period_follow_ups
FOR EACH ROW
EXECUTE FUNCTION finance.log_follow_up_status_change();

CREATE TRIGGER trg_process_approved_bank_statement_reopening
AFTER UPDATE ON finance.bank_statement_reopenings
FOR EACH ROW
WHEN (((new.approval_status)::text = 'Approved'::text))
EXECUTE FUNCTION finance.process_approved_bank_statement_reopening();
CREATE TRIGGER trg_process_approved_supplier_payment_reversal
AFTER INSERT ON finance.supplier_payment_reversal_approvals
FOR EACH ROW
EXECUTE FUNCTION finance.process_approved_supplier_payment_reversal();

CREATE TRIGGER trg_protect_bank_reconciliation_match_audit_fields
BEFORE UPDATE ON finance.bank_reconciliation_matches
FOR EACH ROW
EXECUTE FUNCTION finance.protect_bank_reconciliation_match_audit_fields();

CREATE TRIGGER trg_protect_bank_reconciliation_match_deletion
BEFORE DELETE ON finance.bank_reconciliation_matches
FOR EACH ROW
EXECUTE FUNCTION finance.protect_bank_reconciliation_match_deletion();

CREATE TRIGGER trg_protect_bank_reconciliation_match_history
BEFORE DELETE OR UPDATE ON finance.bank_reconciliation_match_history
FOR EACH ROW
EXECUTE FUNCTION finance.protect_bank_reconciliation_match_history();

CREATE TRIGGER trg_protect_bank_reconciliation_match_identity
BEFORE UPDATE ON finance.bank_reconciliation_matches
FOR EACH ROW
EXECUTE FUNCTION finance.protect_bank_reconciliation_match_identity();

CREATE TRIGGER trg_protect_bank_statement_closure
BEFORE DELETE OR UPDATE ON finance.bank_statement_closures
FOR EACH ROW
EXECUTE FUNCTION finance.protect_bank_statement_closure();

CREATE TRIGGER trg_protect_bank_statement_closure_cycle
BEFORE DELETE OR UPDATE ON finance.bank_statement_closure_cycles
FOR EACH ROW
EXECUTE FUNCTION finance.protect_bank_statement_closure_cycle();

CREATE TRIGGER trg_protect_bank_statement_reopening_audit
BEFORE DELETE OR UPDATE ON finance.bank_statement_reopenings
FOR EACH ROW
EXECUTE FUNCTION finance.protect_bank_statement_reopening_audit();

CREATE TRIGGER trg_protect_bank_transaction_correction_audit
BEFORE DELETE OR UPDATE ON finance.bank_transaction_corrections
FOR EACH ROW
EXECUTE FUNCTION finance.protect_bank_transaction_correction_audit();

CREATE TRIGGER trg_protect_bank_transaction_deletion
BEFORE DELETE ON finance.bank_statement_transactions
FOR EACH ROW
EXECUTE FUNCTION finance.protect_bank_transaction_deletion();
CREATE TRIGGER trg_protect_completed_period_checklist
BEFORE UPDATE ON finance.financial_period_reconciliation_checklist
FOR EACH ROW
EXECUTE FUNCTION finance.protect_completed_period_checklist();

CREATE TRIGGER trg_protect_customer_invoice
BEFORE UPDATE ON finance.customer_invoices
FOR EACH ROW
EXECUTE FUNCTION finance.protect_customer_invoice();

CREATE TRIGGER trg_protect_customer_payment_verification
BEFORE UPDATE ON finance.customer_payments
FOR EACH ROW
EXECUTE FUNCTION finance.protect_customer_payment_verification();

CREATE TRIGGER trg_protect_financial_period_closure
BEFORE UPDATE OF closure_status ON finance.financial_period_closures
FOR EACH ROW
EXECUTE FUNCTION finance.protect_financial_period_closure();

CREATE TRIGGER trg_protect_follow_up_resolution_timestamp
BEFORE UPDATE OF follow_up_status, resolved_at ON finance.financial_period_follow_ups
FOR EACH ROW
EXECUTE FUNCTION finance.protect_follow_up_resolution_timestamp();

CREATE TRIGGER trg_protect_paid_payment_approvals
BEFORE DELETE OR UPDATE ON finance.supplier_payment_approvals
FOR EACH ROW
EXECUTE FUNCTION finance.protect_paid_payment_audit_records();

CREATE TRIGGER trg_protect_paid_payment_evidence
BEFORE DELETE OR UPDATE ON finance.supplier_payment_evidence
FOR EACH ROW
EXECUTE FUNCTION finance.protect_paid_payment_audit_records();

CREATE TRIGGER trg_protect_period_control_review_decision
BEFORE UPDATE ON finance.financial_period_reconciliation_checklist
FOR EACH ROW
EXECUTE FUNCTION finance.protect_period_control_review_decision();

CREATE TRIGGER trg_protect_reconciled_bank_transaction
BEFORE UPDATE ON finance.bank_statement_transactions
FOR EACH ROW
EXECUTE FUNCTION finance.protect_reconciled_bank_transaction();

CREATE TRIGGER trg_protect_supplier_payment_reversal_approval
BEFORE DELETE OR UPDATE ON finance.supplier_payment_reversal_approvals
FOR EACH ROW
EXECUTE FUNCTION finance.protect_supplier_payment_reversal_approval();
CREATE TRIGGER trg_protect_supplier_payment_reversal_request
BEFORE DELETE OR UPDATE ON finance.supplier_payment_reversals
FOR EACH ROW
EXECUTE FUNCTION finance.protect_supplier_payment_reversal_request();

CREATE TRIGGER trg_recalculate_customer_invoice_status
AFTER UPDATE OF payment_status ON finance.customer_payments
FOR EACH ROW
WHEN (((old.payment_status)::text IS DISTINCT FROM (new.payment_status)::text))
EXECUTE FUNCTION finance.recalculate_customer_invoice_status();

CREATE TRIGGER trg_sync_approved_payment_details
AFTER INSERT OR UPDATE ON finance.supplier_payment_approvals
FOR EACH ROW
EXECUTE FUNCTION finance.sync_approved_payment_details();

CREATE TRIGGER trg_validate_approval_authority
BEFORE INSERT OR UPDATE ON finance.approval_authorities
FOR EACH ROW
EXECUTE FUNCTION finance.validate_approval_authority();

CREATE TRIGGER trg_validate_bank_reconciliation_match
BEFORE INSERT OR UPDATE ON finance.bank_reconciliation_matches
FOR EACH ROW
EXECUTE FUNCTION finance.validate_bank_reconciliation_match();

CREATE TRIGGER trg_validate_bank_statement_closure
BEFORE INSERT ON finance.bank_statement_closures
FOR EACH ROW
EXECUTE FUNCTION finance.validate_bank_statement_closure();

CREATE TRIGGER trg_validate_bank_statement_closure_cycle
BEFORE INSERT ON finance.bank_statement_closure_cycles
FOR EACH ROW
EXECUTE FUNCTION finance.validate_bank_statement_closure_cycle();

CREATE TRIGGER trg_validate_bank_statement_reopening
BEFORE INSERT OR UPDATE ON finance.bank_statement_reopenings
FOR EACH ROW
EXECUTE FUNCTION finance.validate_bank_statement_reopening();

CREATE TRIGGER trg_validate_bank_statement_reopening_status
BEFORE UPDATE OF closure_status ON finance.bank_statement_closures
FOR EACH ROW
EXECUTE FUNCTION finance.validate_bank_statement_reopening_status();

CREATE TRIGGER trg_validate_bank_statement_transaction_insert
BEFORE INSERT ON finance.bank_statement_transactions
FOR EACH ROW
EXECUTE FUNCTION finance.validate_bank_statement_transaction_insert();