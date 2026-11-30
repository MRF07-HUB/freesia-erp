# FREESIA ERP — Project Case Study

## 1. Project Background

FREESIA ERP is an independent PostgreSQL portfolio project built around a Nigerian food production, restaurant and meal delivery business.

The project explores how a relational database can support interconnected business activities, including customer orders, procurement, inventory management, food production, finance, employee administration and management reporting.

The objective was to move beyond isolated SQL exercises and develop a practical database system that models business processes, data integrity and internal controls.

## 2. Business Challenges Addressed

The business scenario presented several operational challenges:

- Maintaining accurate stock records for ingredients, packaging and finished goods.
- Coordinating customer orders with payment, production and delivery.
- Tracking supplier purchases and goods received.
- Monitoring production material consumption and product quality.
- Preventing unauthorised financial and operational changes.
- Maintaining reliable records of approvals and business activities.
- Providing management with useful operational and financial information.

The project addresses these challenges through structured database design and controlled business workflows.

## 3. Database Architecture

The database was developed using PostgreSQL 17 and organised into six principal business schemas.

| Schema | Business Function |
|---|---|
| Core | Shared organisational records, employees and departments |
| HR | Workforce administration |
| Sales | Customers, orders, order items and deliveries |
| Finance | Invoices, payments, approvals and financial controls |
| Inventory | Stock records, receipts, movements and valuation |
| Production | Recipes, batches, material consumption and quality control |

The modular structure separates business responsibilities while maintaining relationships between the different operational areas.

## 4. Solutions Implemented

### 4.1 Sales and Customer Order Management

The sales module models customer records, orders, order items, modifications and deliveries.

Implemented capabilities include:

- Customer and order records.
- Order item quantities and pricing.
- Controlled order modifications.
- Approval of selected modification requests.
- Delivery status tracking.
- Delivery status history.

Database validation rules help protect completed transactions from unauthorised changes.

### 4.2 Procurement and Inventory Management

The inventory and procurement workflows model how materials enter, move through and leave the business.

Implemented capabilities include:

- Inventory item records.
- Supplier purchasing workflows.
- Goods receipt records.
- Stock movement tracking.
- Inventory valuation.
- Minimum stock monitoring.
- Quarantine and quality-hold locations.

The project includes ingredients such as rice, chicken and cooking oil, as well as packaging materials and finished food products.

### 4.3 Production Management

The production module models food preparation using defined recipes and production batches.

Implemented capabilities include:

- Standard production recipes.
- Production batch records.
- Planned and actual material consumption.
- Production output tracking.
- Quality inspection results.
- Quarantine of rejected or non-conforming output.
- Production variance reporting.

A frozen jollof rice production workflow was used to demonstrate recipe-based material requirements, batch processing and quality inspection.

### 4.4 Finance and Payment Controls

The finance module explores customer invoicing, payment recording, independent verification and approval workflows.

Implemented capabilities include:

- Customer invoices.
- Customer payment records.
- Payment verification.
- Supplier invoice and payment tracking.
- Approval authority validation.
- Financial period-close controls.
- Management follow-up reporting.

A key design principle is separation of duties: the employee recording a customer payment must not also independently verify that same payment.

### 4.5 Governance and Audit Trail

Database functions, triggers, constraints and audit records support controlled business operations.

Examples include:

- Validation of employee approval authority.
- Controlled business status transitions.
- Independent payment verification.
- Protection against unauthorised modifications.
- Tracking of operational status changes.
- Recording of approval and verification activities.

These controls demonstrate how database-level rules can help enforce business procedures.

## 5. End-to-End Workflow Testing

Selected business workflows were tested using synthetic demonstration records.

### Customer Order to Delivery

The testing covered:

1. Customer order processing.
2. Customer invoice generation.
3. Payment recording.
4. Independent payment verification.
5. Invoice payment status update.
6. Delivery authorisation.
7. Delivery status progression.
8. Delivery history recording.

A test workflow demonstrated the progression from a pending delivery through dispatch and transit to delivered status.

The delivery workflow test was performed within a transaction and rolled back after verification. The temporary delivery and its associated history records were therefore not retained as permanent operational transactions.

### Payment Verification

Testing confirmed that the system's payment verification controls distinguish between the employee recording a payment and the independent verifier.

Invalid verification attempts were rejected by the applicable business rules.

### Order Modification

Testing covered controlled order item modifications, approval of permitted changes and protection of generated line totals from direct unauthorised updates.

## 6. Financial Period-Close Demonstration

The project includes a November 2026 financial period-close workflow.

The close record demonstrated:

| Control Measure | Result |
|---|---:|
| Mandatory controls | 16 |
| Controls completed and reviewed | 16 |
| Completion rate | 100% |
| Follow-up actions | 7 |
| Critical follow-ups | 3 |
| High-priority follow-ups | 3 |
| Medium-priority follow-ups | 1 |

The close workflow was formally closed on 28 November 2026.

Importantly, completing the mandatory close controls did not mean every financial issue had been resolved. Outstanding follow-up actions remained separately tracked, including sales reconciliation, supplier liabilities, inventory valuation, production costing and general-ledger readiness.

This demonstrates the distinction between completing a control review and achieving full financial statement readiness.

## 7. Management Reporting

The project includes management reporting across key business functions.

Examples include:

- Customer collection reporting.
- Management KPI reporting.
- Inventory valuation and stock monitoring.
- Production summaries and variance reporting.
- Sales management reporting.
- Employee workload and management action reporting.
- Financial close and risk monitoring.

These reports demonstrate how database views can transform operational records into information useful for business oversight.

## 8. Quality Assurance Approach

Testing focused on the integrity of business rules and selected operational workflows.

The approach included:

- Testing valid and invalid database operations.
- Checking foreign key and constraint behaviour.
- Testing controlled workflow transitions.
- Testing payment separation-of-duties rules.
- Testing approval authority validation.
- Reviewing audit history.
- Testing selected reporting views.
- Using transactions and rollbacks for temporary end-to-end tests.

The purpose was to establish that selected controls behaved as designed, rather than claim that every possible production scenario had been fully tested.

## 9. Technical Implementation

**Database:** PostgreSQL 17

**Query language:** SQL

**Procedural language:** PL/pgSQL

**Development environment:** pgAdmin

Key technical concepts applied:

- Relational database design.
- Primary and foreign keys.
- Constraints and indexes.
- Database functions and triggers.
- Views and reporting queries.
- Transaction management.
- Role and privilege configuration.
- Audit trail design.
- Business workflow validation.
- Data integrity controls.

## 10. Project Limitations and Future Development

FREESIA ERP is an independent portfolio prototype, not a fully deployed commercial ERP platform.

Some areas require further development before production use:

- Stronger authentication and employee identity management.
- More comprehensive application-level security.
- Complete general-ledger integration.
- Fully substantiated financial statements.
- More comprehensive production labour and overhead costing.
- Additional operational testing and deployment controls.

The database demonstrates selected business controls, but database permissions and session-based employee identity mechanisms should not be mistaken for a complete production security architecture.

## 11. Professional Skills Demonstrated

This project demonstrates practical experience and learning in:

- PostgreSQL database development.
- Advanced SQL and PL/pgSQL.
- Relational database architecture.
- Business process modelling.
- ERP workflow design.
- Inventory and warehouse management concepts.
- Procurement and production operations.
- Financial controls and reporting.
- Data integrity and audit trails.
- Management information systems.

## 12. Conclusion

FREESIA ERP demonstrates how PostgreSQL and SQL can be applied to interconnected business operations.

The project brings together database architecture, operational workflows, inventory management, production processes, finance controls and management reporting in one practical portfolio system.

It represents the application of database skills to business problems, with particular attention to data integrity, accountability, workflow control and operational visibility.