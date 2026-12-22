# FREESIA ERP — Restaurant Operations & Food Production Management System

## Project Overview

FREESIA ERP is an independent PostgreSQL-based ERP portfolio project designed to model the operational and financial workflows of a Nigerian food production and meal delivery business.

The project explores how relational database design, SQL, business rules, workflow controls, audit trails and management reporting can support business operations.

It covers procurement, inventory, food production, customer orders, delivery, financial controls, human resources and management reporting.

Project Status: Independent portfolio prototype built with synthetic and test data. It is not a deployed commercial ERP system or an official company system.

## Technology Stack

* PostgreSQL 17
* SQL
* pgAdmin 4
* Relational database design
* Views and reporting
* Functions and triggers
* Constraints and foreign keys
* Transaction and workflow controls

## Business Modules

Module	Key Areas
Core	Departments, employees, organizational structure, roles and accounts
Procurement	Purchase requests, quotations, supplier selection, purchase orders and receipts
Inventory	Stock balances, batches, valuation, transfers, reservations, wastage, stocktakes and expiry monitoring
Production	Recipes, production batches, ingredient consumption, quality inspections and finished goods
Sales	Customers, orders, invoices, payment verification, modifications and deliveries
Finance	Accounts payable, supplier payments, bank reconciliation, expenses and financial period closing
HR	Attendance, leave, payroll and salary payment records

## Major Business Workflows

* Order-to-Delivery
* Procure-to-Inventory
* Production-to-Finished-Goods
* Inventory Management and Stock Control
* Record-to-Report and Financial Period Closing
* People-to-Operations
* Governance, Approval Controls and Audit Trails

## Database Design

The database is organized into six principal business schemas:

* core
* hr
* sales
* finance
* inventory
* production

The design uses primary keys, foreign keys, unique constraints, check constraints, indexes, functions, triggers and management reporting views.

## Key Capabilities Demonstrated

* Relational database design and normalization
* Business process modelling using SQL
* Inventory movement and stock tracking
* Batch and production traceability
* Procurement and supplier management
* Customer order and delivery workflows
* Payment verification and approval separation
* Bank reconciliation and correction controls
* Financial period closing and control checklists
* Audit history and management reporting
* SQL-based operational and financial analysis

## SQL Reporting Showcase

Six representative SQL reports demonstrate how PostgreSQL supports business monitoring and management decisions.

Report	Business Purpose
Management KPI Summary	Tracks orders, invoicing and customer collections
Inventory Stock Status	Identifies low-stock items and shortages
Accounts Payable Aging	Monitors supplier balances and overdue payments
Production Summary	Compares planned and actual production
Supplier Delivery Performance	Evaluates supplier delivery reliability
Sales Order Fulfilment	Monitors customer orders and delivery progress

See the SQL Showcase for the reporting examples and explanations.

## Quality Assurance and Testing

Workflow tests used synthetic records to evaluate business rules, approval controls, data integrity and process transitions.

Examples include:

* Customer payment verification and invoice status updates
* Independent payment verification
* Controlled order modifications and approval
* Production ingredient deduction and finished goods receipt
* Inventory quarantine and quality release workflows
* Delivery status transitions and audit history
* Bank reconciliation and correction controls
* Financial period closing controls

Testing demonstrates prototype behavior and is not an independent audit or production certification.

## Project Documentation

Document	Description
Project Case Study	Business problem, implementation and project outcomes
Project Architecture	Database architecture and business relationships
SQL Showcase	Six representative SQL reporting examples
Project Overview	Overall project introduction
Database Schema	Database structure and schemas
Business Workflows	Operational workflow documentation
Testing and Validation	Testing approach and evidence
Database Validation Report	Database integrity validation
Future Improvements	Proposed enhancements
- KPI Dashboard and Reporting: Excel-based KPI calculations, management dashboard, charts, and business performance analysis ([View Documentation](docs/kpi-dashboard-and-reporting.md))

## Project Limitations

FREESIA ERP is a database portfolio prototype, not a production-ready ERP platform.

* Authentication and employee identity controls require production-grade implementation.
* Session-based employee identification is not a substitute for secure authentication.
* Financial reporting depends on the completeness of accounting records and test data.
* The project has not undergone a formal external security audit.
* Test figures must not be treated as audited business results.

## Repository Structure

```text
freesia-erp/
│
├── README.md
│
├── docs/
│   ├── README.md
│   ├── business-workflows.md
│   ├── database-schema.md
│   ├── database-schema-overview.md
│   ├── database-validation-report.md
│   ├── future-improvements.md
│   ├── project-architecture.md
│   ├── project-case-study.md
│   ├── project-overview.md
│   ├── project-overview-detailed.md
│   ├── sql-showcase.md
│   ├── testing-and-validation.md
│   ├── testing-summary.md
│   │
│   ├── diagrams/
│   │   ├── freesia-erp-architecture.mmd
│   │   ├── governance-security-audit-trail.mmd
│   │   ├── inventory-to-control.mmd
│   │   ├── order-to-delivery.mmd
│   │   ├── people-to-operations.mmd
│   │   ├── procure-to-inventory.mmd
│   │   ├── production-to-finished-goods.mmd
│   │   └── record-to-report.mmd
│   │
│   └── screenshots/
│       ├── README.md
│       ├── 01-database-architecture.png
│       ├── 02-procurement-workflow.png
│       ├── 03-inventory-management.png
│       ├── 04-production-management.png
│       ├── 05-sales-and-payments.png
│       └── 06-finance-period-closing.png
│
└── sql/
    ├── schema/
    ├── functions/
    ├── procedures/
    ├── reports/
    ├── test-scripts/
    ├── triggers/
    └── views/
```

The repository contains SQL scripts, database documentation, architecture diagrams, workflow models and testing evidence.

## Project Purpose

This project demonstrates practical SQL and PostgreSQL skills applied to business operations, ERP process design, inventory management, production workflows, financial controls, database management and management reporting.

Author: MRF07-HUB
Project: FREESIA ERP
Database: PostgreSQL 17
Type: Independent ERP and Database Portfolio Project
