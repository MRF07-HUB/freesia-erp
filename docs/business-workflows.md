# FREESIA ERP — Business Workflow Documentation

## 1. Introduction

This document describes the major business workflows supported by FREESIA ERP and how the database connects the different departments.

## 2. Procurement Workflow

**Purpose:** Control purchasing activities and supplier transactions.

Main activities:
1. Create purchase requests.
2. Review and approve purchase requests.
3. Obtain supplier quotations where applicable.
4. Select suppliers.
5. Create purchase orders.
6. Receive goods against purchase orders.
7. Record accepted and rejected quantities.
8. Process supplier invoices and payments.

**Key controls:**
- Purchase approvals.
- Supplier records.
- Purchase-order references.
- Goods-received reconciliation.
- Supplier invoice and payment tracking.

## 3. Inventory Workflow

**Purpose:** Maintain accurate stock records and control inventory movements.

Main activities:
1. Record opening stock.
2. Receive goods from suppliers.
3. Update stock balances.
4. Record stock issues for production.
5. Transfer stock between storage locations.
6. Record quality holds and quarantine.
7. Monitor inventory quantities and valuation.

**Key controls:**
- Stock movement records.
- Warehouse and storage-location tracking.
- Stock batch management.
- Quality release controls.
- Inventory valuation records.

## 4. Production Workflow

**Purpose:** Manage food production using recipes and production batches.

Main activities:
1. Define production recipes.
2. Create production orders.
3. Create production batches.
4. Record ingredient usage.
5. Deduct ingredients from inventory.
6. Record completed production quantities.
7. Inspect finished products.
8. Release approved products or quarantine rejected products.

**Key controls:**
- Recipe definitions.
- Production batch references.
- Ingredient usage records.
- Production quality inspections.
- Quarantine and release controls.

## 5. Sales and Customer Payment Workflow

**Purpose:** Manage customer orders, invoicing and payment verification.

Main activities:
1. Register customers.
2. Create customer orders.
3. Record order items.
4. Generate customer invoices.
5. Record customer payments.
6. Verify customer payments.
7. Update invoice payment status.

**Key controls:**
- Unique order and invoice references.
- Payment verification.
- Independent payment verification.
- Payment history and status tracking.

## 6. Dispatch and Delivery Workflow

**Purpose:** Control the movement of completed orders to customers.

Main activities:
1. Prepare orders for dispatch.
2. Authorise dispatch.
3. Assign delivery information.
4. Record dispatch details.
5. Update delivery status.
6. Confirm delivery completion.

**Key controls:**
- Delivery authorisation.
- Independent verification.
- Delivery references.
- Delivery status tracking.
- Delivery confirmation requirements.

## 7. Finance Workflow

**Purpose:** Support financial control, supplier payments and period closing.

Main activities:
1. Review supplier invoices.
2. Record supplier payments.
3. Track outstanding supplier liabilities.
4. Review customer receivables.
5. Review bank reconciliation records and matching controls.
6. Review financial-period checklists.
7. Record and monitor outstanding follow-up actions.
8. Complete management review and period-close approvals.

**Key controls:**
- Supplier payment approval and reversal controls.
- Customer payment and receivables tracking.
- Bank reconciliation matching, exception and correction controls.
- Financial-period checklists.
- Management review and approval.
- Outstanding action tracking.

**Implementation note:** Bank reconciliation matching and closure test records were reviewed. However, bank statement source records and bank transaction tables were empty during the documented validation. General-ledger and financial statement support also require further implementation.

## 8. Departmental Responsibilities

The system supports coordination across:
- Management
- Procurement
- Inventory and Store
- Production
- Quality Control
- Customer Service
- Dispatch
- Finance
- Human Resources

## 9. Workflow Integration

The workflows are connected rather than operating independently.

For example:

A purchase order supports goods receipt, goods receipt updates inventory, inventory supplies production, production creates finished goods, sales generates customer demand, dispatch fulfils orders, and finance supports payment and period-close controls.

## 10. Conclusion

FREESIA ERP demonstrates how PostgreSQL can support integrated business operations through relational database design, SQL queries, stored functions, triggers, constraints and reporting structures.

The workflows have been tested, with identified limitations documented for future improvement.