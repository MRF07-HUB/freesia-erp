# FREESIA ERP — Testing and Validation Report

## 1. Introduction

This document summarises the testing activities performed on the FREESIA ERP PostgreSQL database.

Testing focused on business workflow execution, transaction consistency, database controls and structural integrity.

## 2. Procurement Testing

The procurement workflow was tested using purchase requests, purchase orders, goods receipts, supplier invoices and supplier payments.

Key results:
- Purchase orders were created and approved.
- Goods receipts were linked to purchase orders.
- Received quantities were reconciled against ordered quantities.
- Accepted and rejected quantities were tracked.
- Supplier invoices were compared with accepted goods.
- Payment and reversal records were reviewed.

## 3. Inventory Testing

Inventory testing covered opening balances, supplier receipts, production issues, stock batches and quality-related stock controls.

Key results:
- Stock receipts updated inventory.
- Production ingredient issues were recorded.
- Stock movements were reviewed.
- Quarantined stock was separated from available stock.
- Finished-goods quantities were reconciled against production and quality records.

## 4. Production Testing

Production testing covered recipes, production orders, batches, ingredient consumption and quality inspections.

Key results:
- Production recipes were created.
- Production batches were completed.
- Ingredient usage was recorded.
- Stock deductions were checked against usage records.
- Quality inspections recorded passed and rejected quantities.
- Rejected finished goods were quarantined.

## 5. Sales and Payment Testing

Sales testing covered customer orders, order items, invoices and customer payment verification.

Key results:
- Customer orders and invoice records were reviewed.
- Invoice amounts were reconciled against payment records.
- Rejected payments were tested.
- Independent payment verification controls were reviewed.
- Payment status and invoice balances were checked.

## 6. Dispatch Testing

Dispatch testing covered delivery authorisation, verification and delivery completion.

Key results:
- Delivery records were linked to customer orders.
- Authorisation and verification controls were reviewed.
- Delivery status and completion information were checked.

## 7. Finance Testing

Finance testing covered supplier payment controls, bank reconciliation structures and financial-period closing.

Key results:
- Supplier invoice and payment balances were reconciled.
- Payment reversals were reviewed.
- Bank reconciliation matching and closure records were examined.
- Period-close checklist controls were reviewed.
- Outstanding follow-up actions were identified.

## 8. Database Integrity Testing

The following structural checks were performed:

| Test | Result |
|---|---|
| Foreign-key validation | 498 validated |
| Unvalidated foreign keys | 0 |
| Missing primary keys | 0 |
| Invalid indexes | 0 |
| Duplicate table names | 0 |
| Duplicate business references | 0 found |
| Sequence alignment | Passed |
| Exact empty-table assessment | Completed |

## 9. Identified Limitations

Testing also identified areas requiring further development:

- General-ledger records and financial statement support are not yet fully implemented.
- Bank statement source records and transaction evidence require further work.
- Some delivery and inventory supporting evidence tables remain empty.
- Some production order and batch status information requires improved synchronisation.
- A redundant unique-index pair requires review.
- Some business modules have not yet been fully exercised.
- Bank reconciliation matching and closure records were examined, but bank statement source records and bank transaction tables were empty during validation. Therefore, the complete bank reconciliation workflow has not yet been validated end to end.

## 10. Overall Assessment

The project successfully demonstrated the major ERP business workflows and passed the principal database structural validation checks performed.

The identified limitations are documented as future development and improvement areas.

## 11. Conclusion

FREESIA ERP demonstrates practical PostgreSQL database development, business workflow testing, transaction validation, database integrity controls and ERP process integration.