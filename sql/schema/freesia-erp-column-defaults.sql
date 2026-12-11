
-- FREESIA ERP
-- PostgreSQL column default definitions
-- Extracted from PostgreSQL database dump

ALTER TABLE ONLY finance.approval_authorities
    ALTER COLUMN authority_id SET DEFAULT nextval('finance.approval_authorities_authority_id_seq'::regclass);

ALTER TABLE ONLY finance.bank_reconciliation_exceptions
    ALTER COLUMN exception_id SET DEFAULT nextval('finance.bank_reconciliation_exceptions_exception_id_seq'::regclass);

ALTER TABLE ONLY finance.bank_reconciliation_match_history
    ALTER COLUMN match_history_id SET DEFAULT nextval('finance.bank_reconciliation_match_history_match_history_id_seq'::regclass);

ALTER TABLE ONLY finance.bank_reconciliation_matches
    ALTER COLUMN reconciliation_match_id SET DEFAULT nextval('finance.bank_reconciliation_matches_reconciliation_match_id_seq'::regclass);

ALTER TABLE ONLY finance.bank_statement_closure_cycles
    ALTER COLUMN closure_cycle_id SET DEFAULT nextval('finance.bank_statement_closure_cycles_closure_cycle_id_seq'::regclass);

ALTER TABLE ONLY finance.bank_statement_closures
    ALTER COLUMN closure_id SET DEFAULT nextval('finance.bank_statement_closures_closure_id_seq'::regclass);

ALTER TABLE ONLY finance.bank_statement_reopenings
    ALTER COLUMN reopening_id SET DEFAULT nextval('finance.bank_statement_reopenings_reopening_id_seq'::regclass);

ALTER TABLE ONLY finance.bank_statement_transactions
    ALTER COLUMN bank_transaction_id SET DEFAULT nextval('finance.bank_statement_transactions_bank_transaction_id_seq'::regclass);

ALTER TABLE ONLY finance.bank_transaction_corrections
    ALTER COLUMN correction_id SET DEFAULT nextval('finance.bank_transaction_corrections_correction_id_seq'::regclass);

ALTER TABLE ONLY finance.customer_payment_status_history
    ALTER COLUMN history_id SET DEFAULT nextval('finance.customer_payment_status_history_history_id_seq'::regclass);

ALTER TABLE ONLY finance.financial_period_approvals
    ALTER COLUMN period_approval_id SET DEFAULT nextval('finance.financial_period_approvals_period_approval_id_seq'::regclass);

ALTER TABLE ONLY finance.financial_period_closures
    ALTER COLUMN period_closure_id SET DEFAULT nextval('finance.financial_period_closures_period_closure_id_seq'::regclass);

ALTER TABLE ONLY finance.financial_period_control_templates
    ALTER COLUMN template_id SET DEFAULT nextval('finance.financial_period_control_templates_template_id_seq'::regclass);

ALTER TABLE ONLY finance.financial_period_follow_up_history
    ALTER COLUMN history_id SET DEFAULT nextval('finance.financial_period_follow_up_history_history_id_seq'::regclass);

ALTER TABLE ONLY finance.financial_period_follow_ups
    ALTER COLUMN follow_up_id SET DEFAULT nextval('finance.financial_period_follow_ups_follow_up_id_seq'::regclass);

ALTER TABLE ONLY finance.financial_period_reconciliation_checklist
    ALTER COLUMN checklist_id SET DEFAULT nextval('finance.financial_period_reconciliation_checklist_checklist_id_seq'::regclass);

ALTER TABLE ONLY finance.supplier_payment_reversal_approvals
    ALTER COLUMN reversal_approval_id SET DEFAULT nextval('finance.supplier_payment_reversal_approvals_reversal_approval_id_seq'::regclass);

ALTER TABLE ONLY finance.supplier_payment_reversals
    ALTER COLUMN reversal_id SET DEFAULT nextval('finance.supplier_payment_reversals_reversal_id_seq'::regclass);

ALTER TABLE ONLY inventory.meal_inventory_mappings
    ALTER COLUMN mapping_id SET DEFAULT nextval('inventory.meal_inventory_mappings_mapping_id_seq'::regclass);

ALTER TABLE ONLY production.production_batches
    ALTER COLUMN production_batch_id SET DEFAULT nextval('production.production_batches_production_batch_id_seq'::regclass);
