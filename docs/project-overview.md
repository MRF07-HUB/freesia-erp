# FREESIA ERP — Project Overview

## 1. Introduction

FREESIA ERP is a relational database project developed using PostgreSQL 17 to support the business operations of a food production, catering and meal delivery company.

The project demonstrates how database systems can manage interconnected business processes, maintain data integrity, support operational controls and provide reliable business information.

## 2. Business Objectives

The system is designed to support:

- Procurement and supplier management.
- Purchase orders and goods receipt.
- Inventory and stock management.
- Food production and recipe management.
- Quality control and quarantine management.
- Customer orders and invoicing.
- Customer payment verification.
- Dispatch and delivery tracking.
- Supplier payments and accounts payable.
- Financial controls and period closing.
- Human resource administration.

## 3. Database Architecture

The database is organised into six schemas:

| Schema | Main Responsibility |
|---|---|
| core | Employees, departments, organisational units and system roles |
| finance | Invoices, payments, suppliers, financial controls and reconciliation |
| hr | Employee administration and HR operations |
| inventory | Stock, warehouses, receipts, movements and valuation |
| production | Recipes, production orders, batches and quality control |
| sales | Customers, orders, invoices-related sales records and deliveries |

## 4. Technology Stack

- PostgreSQL 17
- pgAdmin 4
- SQL
- PL/pgSQL
- GitHub for version control and project presentation

## 5. Business Workflow

The system supports an integrated business workflow:

1. Procurement — Purchase requests, approvals and purchase orders.
2. Inventory — Goods receipt, stock balances and stock movements.
3. Production — Recipe-based production and batch processing.
4. Quality Control — Inspection, approval and quarantine.
5. Sales — Customer orders, invoices and payment verification.
6. Dispatch — Delivery authorisation and delivery tracking.
7. Finance — Supplier payment controls, reconciliation and period closing.

## 6. Database Design and Controls

The project incorporates:

- Primary and foreign-key constraints.
- Unique constraints and indexes.
- Database views and reporting queries.
- Functions and triggers.
- Role-based access structures.
- Transaction validation and approval controls.
- Audit and history structures.

## 7. Project Status

The core business workflows have been tested, and the database has undergone structural validation.

The project also identifies areas for future development, including fuller general-ledger implementation, bank statement processing, payroll and additional operational documentation.

## 8. Project Repository

GitHub: https://github.com/MRF07-HUB/freesia-erp

## 9. Project Goal

The goal of FREESIA ERP is to demonstrate practical SQL, PostgreSQL database management, ERP workflow design, business process controls and reporting capabilities through a realistic business database project.