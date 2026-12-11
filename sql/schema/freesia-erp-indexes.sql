-- FREESIA ERP
-- PostgreSQL index definitions
-- Extracted from PostgreSQL database dump

-- =====================================================
-- 1. FINANCE SCHEMA INDEXES
-- =====================================================

CREATE INDEX idx_customer_payment_history_payment
ON finance.customer_payment_status_history
USING btree (payment_id, changed_at DESC);

CREATE INDEX idx_follow_up_history_followup_changed
ON finance.financial_period_follow_up_history
USING btree (follow_up_id, changed_at DESC);

CREATE INDEX idx_period_followups_assignee_status
ON finance.financial_period_follow_ups
USING btree (assigned_to, follow_up_status);

CREATE INDEX idx_period_followups_closure
ON finance.financial_period_follow_ups
USING btree (period_closure_id);

CREATE INDEX idx_period_followups_due_date
ON finance.financial_period_follow_ups
USING btree (due_date)
WHERE ((follow_up_status)::text = ANY
((ARRAY['Open'::character varying, 'In Progress'::character varying])::text[]));

CREATE UNIQUE INDEX uq_approval_authority_global
ON finance.approval_authorities
USING btree (employee_id, approval_stage)
WHERE (period_closure_id IS NULL);

CREATE UNIQUE INDEX uq_approval_authority_period
ON finance.approval_authorities
USING btree (employee_id, approval_stage, period_closure_id)
WHERE (period_closure_id IS NOT NULL);
-- =====================================================
-- 2. INVENTORY SCHEMA INDEXES
-- =====================================================

CREATE INDEX idx_quality_releases_inspection
ON inventory.quality_releases USING btree (inspection_id);

CREATE INDEX idx_quality_releases_production_batch
ON inventory.quality_releases USING btree (production_batch_id);

CREATE INDEX idx_quality_releases_status
ON inventory.quality_releases USING btree (release_status);

CREATE INDEX idx_quality_releases_stock_batch
ON inventory.quality_releases USING btree (stock_batch_id);

CREATE INDEX idx_quality_releases_submitted_at
ON inventory.quality_releases USING btree (submitted_at);

CREATE INDEX idx_stock_movements_batch_item
ON inventory.stock_movements USING btree (batch_id, item_id);

CREATE UNIQUE INDEX uq_active_default_meal_mapping
ON inventory.meal_inventory_mappings
USING btree (meal_id)
WHERE ((is_default = true) AND (is_active = true));

CREATE UNIQUE INDEX uq_inventory_approval_quality_release
ON inventory.inventory_approvals
USING btree (reference_type, reference_id)
WHERE ((reference_type)::text = 'Quality Release'::text);
-- =====================================================
-- 3. PRODUCTION SCHEMA INDEXES
-- =====================================================

CREATE INDEX idx_ingredient_usage_batch
ON production.ingredient_usage USING btree (production_batch_id);

CREATE INDEX idx_production_batches_date
ON production.production_batches USING btree (production_date);

CREATE INDEX idx_production_batches_item
ON production.production_batches USING btree (finished_item_id);

CREATE INDEX idx_production_batches_order
ON production.production_batches USING btree (production_order_id);

CREATE INDEX idx_production_batches_recipe
ON production.production_batches USING btree (recipe_id);

CREATE INDEX idx_production_batches_status
ON production.production_batches USING btree (production_status);

CREATE INDEX idx_quality_inspections_batch
ON production.quality_inspections USING btree (production_batch_id);
-- =====================================================
-- 4. SALES SCHEMA INDEXES
-- =====================================================

CREATE INDEX idx_order_audit_modification
ON sales.order_audit_log USING btree (modification_id)
WHERE (modification_id IS NOT NULL);

CREATE INDEX idx_order_items_modification
ON sales.order_items USING btree (modification_id)
WHERE (modification_id IS NOT NULL);