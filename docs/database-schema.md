# FREESIA ERP — Database Schema Documentation

## 1. Overview

FREESIA ERP uses a PostgreSQL relational database organised into six business schemas.

Each schema groups related tables, functions, views and database objects according to business responsibilities.

## 2. Schema Structure

### 2.1 core

Responsible for foundational organisational and access-related records.

Main areas:
- Departments
- Employees
- Organisational units
- System roles
- User accounts

### 2.2 finance

Responsible for financial transactions, supplier accounts and financial controls.

Main areas:
- Supplier invoices and payments
- Customer invoices and payments
- Procurement financial records
- Bank reconciliation structures
- Financial-period closing
- Approval and audit records
- Financial reporting views

### 2.3 hr

Responsible for human resource administration.

Main areas:
- Employee attendance
- Leave requests
- Payroll
- Salary payments

### 2.4 inventory

Responsible for stock and warehouse management.

Main areas:
- Inventory items
- Units of measurement
- Warehouses and storage locations
- Stock balances
- Stock batches
- Stock movements
- Goods receipts
- Inventory valuation
- Quality and stock controls

### 2.5 production

Responsible for food production and manufacturing operations.

Main areas:
- Recipes
- Recipe ingredients
- Production orders
- Production batches
- Ingredient usage
- Quality inspections
- Equipment and maintenance

### 2.6 sales

Responsible for customer sales and delivery operations.

Main areas:
- Customers
- Customer orders
- Order items
- Customer deliveries
- Order modifications
- Delivery tracking
- Customer service records

## 3. Database Relationships

The schemas work together through primary-key and foreign-key relationships.

Examples:

- Employees are associated with departments.
- Purchase orders are associated with suppliers.
- Goods receipts are associated with purchase orders.
- Stock movements are associated with inventory activities.
- Production batches are associated with production orders.
- Production ingredient usage connects production with inventory.
- Customer orders are associated with customers.
- Customer invoices and payments support sales transactions.
- Deliveries are associated with customer orders.

## 4. Database Objects

The project includes:

- Tables
- Primary keys
- Foreign keys
- Unique constraints
- Check constraints
- Indexes
- Sequences
- Views
- Functions
- Triggers

## 5. Database Integrity

The database uses relational constraints and programmed controls to protect data consistency.

Validation completed:
- 498 validated foreign-key constraints.
- No tables without primary keys.
- No invalid indexes found.
- No duplicate business references found in the tested reference columns.
- Sequence alignment check passed.

One redundant unique-index pair was identified on the production batches table and documented for review.

## 5.1 Implementation and Validation Notes

The presence of database tables, functions, views and other structures does not necessarily mean that every business workflow is fully implemented or validated.

The validation process identified the following areas for further development:

- Bank statement source records and bank transaction records were empty during validation.
- General-ledger functionality and financial statement support require further development.
- Production order status synchronisation requires improvement where production batches have been completed.
- Some delivery history and supporting operational evidence records remain incomplete.

These limitations are documented to distinguish implemented database structures from workflows that still require further testing or development.

## 6. Supporting SQL Documentation

The repository includes SQL documentation files covering:

- Column defaults
- Constraints
- Indexes
- Permissions
- Triggers
- Foreign keys

## 7. Conclusion

The FREESIA ERP database is designed to support connected business operations through structured schemas, relational constraints and database programming.

Further development will expand financial accounting, operational evidence and additional business modules.