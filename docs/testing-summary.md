# FREESIA ERP — Quality Assurance and Testing Summary

## 1. Introduction

This document summarises selected quality assurance activities performed on the FREESIA ERP PostgreSQL database.

Testing focused on database integrity, business rule enforcement, operational workflow validation, transaction behaviour and management reporting.

The project uses synthetic demonstration data and is an independent portfolio prototype.

## 2. Testing Environment

| Component | Configuration |
|---|---|
| Database | FREESIA_ERP |
| Database Management System | PostgreSQL 17 |
| Procedural Language | PL/pgSQL |
| Administration Tool | pgAdmin |
| Testing Approach | SQL-based functional and workflow testing |

## 3. Testing Objectives

The testing activities were designed to:

- Check selected relational database constraints.
- Validate business workflow rules.
- Confirm that selected invalid operations are rejected.
- Test approval and verification controls.
- Review operational audit history.
- Validate selected reporting views.
- Demonstrate transaction rollback for temporary tests.

## 4. Functional Testing Areas

### 4.1 Sales and Order Management

Selected tests covered:

- Customer order records.
- Order item quantities and pricing.
- Controlled order modifications.
- Approval of permitted modification requests.
- Protection of generated line totals.
- Delivery workflow validation.

A modification test demonstrated a quantity change from 6 to 7 and a corresponding line total change from ₦210,000 to ₦245,000.

Direct unauthorised modification of protected pricing data was rejected by the applicable database rules.

### 4.2 Customer Invoicing and Payment Verification

Selected tests covered:

- Customer invoice creation.
- Payment recording.
- Independent payment verification.
- Invoice payment status updates.
- Separation of duties.

The testing included a case where an employee attempted to verify a payment they had recorded. The database control rejected the same-employee verification attempt.

A separate end-to-end test demonstrated an invoice of ₦280,000 and a matching customer payment independently verified by another employee.

### 4.3 Delivery Workflow

A temporary delivery test covered the following progression:

1. Pending
2. Ready for Dispatch
3. Dispatched
4. In Transit
5. Delivered

The test also examined delivery authorisation, verification and delivery status history.

The completed delivery record was protected against subsequent operational modification.

The temporary delivery workflow test was executed within a transaction and rolled back after verification. Temporary delivery records and associated history were not retained.

### 4.4 Inventory Management

Selected testing and review covered:

- Inventory item records.
- Stock balances.
- Stock movement records.
- Quality-hold locations.
- Inventory valuation reporting.
- Minimum stock monitoring.

The project includes separate handling of available and quarantined stock.

### 4.5 Production Management

Selected production testing covered:

- Approved production recipes.
- Production batch records.
- Planned and actual material consumption.
- Production output.
- Quality inspection results.
- Rejected and quarantined output.

A demonstration batch included quality inspection results of six passed units and one rejected unit.

This represents an 85.71% pass rate for that specific test batch.

### 4.6 Financial Period-Close Controls

The November 2026 period-close workflow was reviewed.

| Measure | Result |
|---|---:|
| Mandatory controls | 16 |
| Controls completed and reviewed | 16 |
| Completion rate | 100% |
| Follow-up actions | 7 |
| Critical follow-ups | 3 |
| High-priority follow-ups | 3 |
| Medium-priority follow-ups | 1 |

The close was formally recorded as closed on 28 November 2026.

Outstanding follow-up actions remained separately tracked after closure. The completion of mandatory controls should not be interpreted as confirmation that all financial reporting matters were resolved.

## 5. Reporting Validation

Selected reporting views were executed and reviewed across the following areas:

- Management close reporting.
- Employee workload reporting.
- Management action lists.
- Management risk reporting.
- Risk by business control.

Other reporting areas include sales, inventory, production and customer collections.

The objective was to confirm that selected views returned structured information for management review.

## 6. Database Integrity and Business Rule Testing

The project uses PostgreSQL database mechanisms to enforce selected rules.

Testing and review covered:

- Primary key and foreign key relationships.
- Unique and check constraints.
- Controlled workflow transitions.
- Trigger-based validation.
- Approval authority checks.
- Independent payment verification.
- Audit history recording.
- Protection against selected unauthorised modifications.

Invalid operations were tested where appropriate to confirm that the applicable database rules rejected them.

## 7. Testing Results Summary

| Testing Area | Result |
|---|---|
| Order modification controls | Selected tests passed |
| Payment separation of duties | Selected tests passed |
| Invoice and payment workflow | Demonstrated |
| Delivery status progression | Demonstrated |
| Completed delivery protection | Tested |
| Inventory and quarantine controls | Reviewed |
| Production quality inspection | Demonstrated |
| Financial period-close controls | 16 of 16 completed and reviewed |
| Management reporting views | Selected views tested |

These results describe the specific tests performed. They do not constitute complete certification of every database object or possible business scenario.

## 8. Testing Limitations

The quality assurance work has several limitations:

- Testing covers selected workflows rather than every possible scenario.
- Demonstration records are synthetic.
- The end-to-end delivery test was rolled back after verification.
- Complete general-ledger integration has not been established.
- Full financial statements have not been substantiated.
- Production labour and overhead costing require further development.
- Production deployment and security testing remain outstanding.

## 9. Security Considerations

The database includes roles, schema permissions, selected function privileges and workflow validation.

However, the current prototype uses session-based employee identity mechanisms that are not equivalent to strong application authentication.

Further security development is required before any real commercial deployment.

## 10. Conclusion

The FREESIA ERP quality assurance activities demonstrate practical testing of PostgreSQL database constraints, business rules, financial controls, operational workflows and management reporting.

The results provide evidence of selected working database controls and highlight areas requiring further development.

The testing approach supports the project's objective of demonstrating practical SQL, PostgreSQL and ERP database management skills.
