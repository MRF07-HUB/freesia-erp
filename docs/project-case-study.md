# FREESIA ERP – PostgreSQL Database & ERP Portfolio Project

## 1. Project Overview

FREESIA ERP is an independent PostgreSQL-based ERP portfolio prototype designed around the business operations of a Nigerian food production and meal-delivery company.

The project demonstrates how relational database technology can organise business information, support operational workflows and provide structured reporting across different departments.

**Technology stack**
- PostgreSQL 17
- SQL
- pgAdmin 4
- GitHub

## 2. Business Problem

Food production and meal-delivery businesses manage several connected activities, including procurement, inventory, production, quality control, customer orders, delivery and financial records.

When these activities are managed using disconnected records, it can become difficult to maintain consistent information, monitor stock movements, track business transactions and prepare management reports.

FREESIA ERP was designed as a database prototype to demonstrate how these business activities can be organised within a connected relational database.

## 3. Database Architecture

The database is organised into six schemas:

| Schema | Business purpose |
|---|---|
| Core | Departments, employees, roles and accounts |
| Finance | Financial controls, invoices, payments and accounting records |
| HR | Employee attendance, leave and payroll |
| Inventory | Stock, warehouses, receipts and inventory movements |
| Production | Recipes, production orders, ingredient usage and quality |
| Sales | Customers, orders, invoices and delivery activities |

The schemas use relational database structures and table relationships to organise information across business functions.

## 4. Key Features Developed

### Procurement and Supplier Management
- Purchase requests and approvals.
- Purchase orders and supplier records.
- Goods receipt and inspection.
- Supplier delivery and quality reporting.

### Inventory Management
- Stock balances and inventory movements.
- Warehouse and storage-location controls.
- Available stock and quarantine tracking.
- Inventory valuation and stock reporting.

### Production Management
- Product recipes and production batches.
- Ingredient usage and stock deduction.
- Finished-goods receipt.
- Production quality inspections.

### Sales and Customer Operations
- Customer records and orders.
- Order processing and invoicing.
- Customer payment verification.
- Delivery and order-management records.

### Finance and Reporting
- Supplier invoices and payments.
- Customer invoice and collection reporting.
- Financial period-closing controls.
- Management reporting and reconciliation controls.

## 5. SQL and Database Implementation

The project involved developing and working with:

- Relational database tables.
- Primary keys and foreign-key constraints.
- Database views.
- SQL functions.
- Database triggers.
- Reporting queries.
- Workflow and transaction controls.

A collection of 46 SQL reporting scripts was developed across procurement, inventory, production, finance, HR, sales and management reporting.

## 6. Testing and Validation

The project included testing of selected business workflows, database objects and reporting queries.

The database validation exercise recorded:
- 498 validated foreign-key constraints.
- Zero unvalidated foreign-key constraints.
- Zero tables without primary keys.
- Zero invalid indexes.
- Successful sequence-alignment checks.

Selected workflows included procurement approvals, goods receipt, inventory updates, production batches, quality inspections, customer orders, invoicing and payment controls.

Some reporting queries returned zero rows because their underlying tables contained no test records. Successful execution confirms query execution, not populated business results for every report.

## 7. Project Outcomes and Learning

Through this project, I developed practical experience in:

- PostgreSQL database design.
- SQL querying and reporting.
- Relational data modelling.
- Database constraints and relationships.
- Views, functions and triggers.
- Business workflow modelling.
- Database testing and validation.
- Technical documentation.
- Using GitHub to maintain a technical portfolio.

The project also strengthened my understanding of how database systems can support procurement, inventory, production, sales and financial operations.

## 8. Limitations and Future Improvements

FREESIA ERP remains an independent portfolio prototype and is not deployed for live commercial operations.

Further development areas include:
- More complete general-ledger and financial statement functionality.
- Expanded bank reconciliation testing using populated statement data.
- Production order status synchronisation.
- More complete delivery and operational evidence.
- Expanded HR and payroll workflows.
- Additional populated test scenarios and reporting validation.

## 9. Project Repository

**GitHub:** https://github.com/MRF07-HUB/freesia-erp

**Project status:** Independent portfolio prototype using synthetic/test data. Not a deployed commercial ERP system.
