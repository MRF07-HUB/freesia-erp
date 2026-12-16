# FREESIA ERP — Database Schema Overview

## 1. Introduction

FREESIA ERP is built on PostgreSQL 17 and uses a modular relational database architecture to support the operational and financial activities of a Nigerian food production and meal delivery business.

The database is organised into six principal schemas:

- `core`
- `hr`
- `sales`
- `finance`
- `inventory`
- `production`

Each schema represents a distinct business responsibility while maintaining relationships with other parts of the system.

The architecture is designed to support data integrity, controlled business workflows, operational traceability and management reporting.

## 2. Database Architecture

The database uses a relational model with interconnected business entities.

Primary keys identify individual records, while foreign keys establish relationships between related records.

Constraints, indexes, functions, triggers and views support data validation, operational rules and reporting.

### Main Schema Structure

| Schema | Primary Responsibility |
|---|---|
| core | Organisational structure and shared business records |
| hr | Human resource and employee administration |
| sales | Customer orders, order items and deliveries |
| finance | Invoicing, payments, approvals and financial controls |
| inventory | Stock records, procurement receipts and inventory movements |
| production | Recipes, production batches and quality control |

## 3. Schema Responsibilities

### 3.1 Core Schema

The `core` schema provides shared organisational information used throughout the database.

Its responsibilities include:

- Employee records and organisational information.
- Department management.
- Shared business reference records.
- Employee status and organisational relationships.
- Approval authority and supporting organisational controls.

The schema supports consistent identification of employees and departments across business modules.

### 3.2 HR Schema

The `hr` schema supports workforce-related administration.

Its responsibilities include:

- Employee administration.
- Workforce-related records.
- Human resource operational information.
- Employee-related business processes.

It complements the organisational information maintained in the core schema.

### 3.3 Sales Schema

The `sales` schema manages customer-facing business activities.

Its responsibilities include:

- Customer records.
- Customer orders.
- Order items and pricing.
- Order modifications and approval workflows.
- Delivery records.
- Delivery status history.
- Customer order tracking.

Sales records connect customer demand with financial processing, production requirements and delivery operations.

### 3.4 Finance Schema

The `finance` schema supports financial administration and control processes.

Its responsibilities include:

- Customer invoicing.
- Customer payment records.
- Payment verification.
- Supplier invoices and payments.
- Approval workflows.
- Financial control records.
- Financial period-close processes.
- Management financial reporting.

The schema includes controls designed to support independent payment verification and appropriate approval authority.

The project also includes management reporting for financial close reviews and outstanding follow-up actions.

### 3.5 Inventory Schema

The `inventory` schema manages materials, stock movements and inventory control.

Its responsibilities include:

- Inventory item records.
- Stock locations.
- Supplier goods receipts.
- Inventory balances.
- Stock movements.
- Inventory valuation.
- Minimum stock monitoring.
- Quality-hold and quarantine stock.

The schema supports tracking of raw ingredients, packaging materials and finished food products.

It connects procurement activities with production material consumption and finished goods management.

### 3.6 Production Schema

The `production` schema manages food manufacturing and batch operations.

Its responsibilities include:

- Product recipes and specifications.
- Production planning.
- Production batch records.
- Material requirements.
- Actual material consumption.
- Production output.
- Quality inspection.
- Production variance reporting.

The schema connects inventory materials with production activities and finished goods.

## 4. Relationships Between Schemas

The schemas are separate logical business modules, but their data is interconnected.

The following examples illustrate their relationships:

| Business Relationship | Connected Schemas |
|---|---|
| Employee and organisational records | Core, HR |
| Customer orders and invoices | Sales, Finance |
| Customer payments and order processing | Finance, Sales |
| Supplier purchasing and goods receipt | Finance, Inventory |
| Inventory materials and production batches | Inventory, Production |
| Production output and finished goods | Production, Inventory |
| Delivery operations and customer orders | Sales, Core |
| Management controls and approvals | Core, Finance, Sales, Inventory, Production |

These relationships allow information to flow across business processes without treating each department as an isolated system.

## 5. Relational Database Design

The project applies standard relational database principles.

### Primary Keys

Primary keys uniquely identify records within their respective tables.

### Foreign Keys

Foreign keys establish relationships between business entities and help maintain referential integrity.

### Constraints

Database constraints enforce valid data conditions, including required values, permitted statuses and positive transaction quantities or amounts where applicable.

### Indexes

Indexes support efficient retrieval and filtering of operational data.

### Transactions

Transactions support controlled execution of related database operations. They also allow temporary test workflows to be rolled back after verification.

## 6. Business Rules and Database Logic

The database uses SQL and PL/pgSQL to implement selected business rules.

Key implementation features include:

- Database functions.
- Trigger-based validation.
- Controlled status transitions.
- Approval authority validation.
- Payment verification rules.
- Audit history.
- Protection against selected unauthorised record modifications.

These mechanisms demonstrate how business procedures can be supported by database-level logic.

## 7. Views and Management Reporting

Database views provide reporting access to information across business modules.

Examples include:

- Customer collection reporting.
- Management KPI reporting.
- Inventory valuation and stock monitoring.
- Production summaries and variance reporting.
- Sales management reporting.
- Financial period-close monitoring.
- Employee workload and management action reporting.

Views help transform operational records into structured information for management oversight.

## 8. Security and Access Management

The project includes PostgreSQL roles, schema permissions and object privileges.

An application role named `freesia_app` is configured with selected schema access and read privileges, alongside controlled function execution permissions.

Default privileges are also configured for selected future database objects.

These configurations demonstrate database permission management.

However, the project remains a portfolio prototype. Its session-based employee identity and approval mechanisms are not a substitute for robust application authentication and a production security architecture.

## 9. Data Integrity and Auditability

Data integrity is supported through:

- Primary and foreign key constraints.
- Unique constraints.
- Check constraints.
- Database validation functions.
- Trigger-based controls.
- Controlled business workflows.
- Audit and status history records.

These mechanisms help maintain consistency and accountability across business operations.

## 10. Technical Environment

| Component | Technology |
|---|---|
| Database Management System | PostgreSQL 17 |
| Query Language | SQL |
| Procedural Language | PL/pgSQL |
| Database Administration | pgAdmin |
| Database Architecture | Relational, schema-based design |
| Reporting | SQL views and reporting queries |

## 11. Design Limitations and Future Improvements

The current database demonstrates selected operational and financial workflows but is not a complete commercial ERP implementation.

Further development areas include:

- Stronger application-level authentication.
- More comprehensive access-control architecture.
- Complete general-ledger integration.
- Fully substantiated financial reporting.
- Expanded production labour and overhead costing.
- Additional performance and deployment testing.

## 12. Conclusion

The FREESIA ERP database architecture demonstrates how PostgreSQL can support interconnected business operations through modular schemas, relational relationships and database-level business controls.

Its six principal schemas provide a structured foundation for customer management, procurement, inventory, production, finance and organisational administration.

The project demonstrates practical application of relational database design, SQL, PL/pgSQL, data integrity, workflow validation and management reporting.
