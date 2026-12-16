# FREESIA ERP — Project Overview

## 1. Introduction

FREESIA ERP is an independent PostgreSQL-based ERP portfolio project designed to model the operational and financial workflows of a Nigerian food production and meal delivery business.

The project demonstrates how relational database design, SQL, business rules, workflow controls, audit trails and management reporting can support coordinated business operations.

It uses a practical restaurant and food production scenario to explore the relationship between procurement, inventory, production, sales, finance and human resource operations.

## 2. Project Objectives

The main objectives are to:

- Design a structured relational database for interconnected business operations.
- Model realistic food production and restaurant management workflows.
- Apply SQL constraints, relationships, functions and triggers to enforce business rules.
- Support inventory tracking, procurement and production processes.
- Demonstrate financial controls, payment verification and approval workflows.
- Maintain operational history and audit trails.
- Produce management reports and business performance dashboards.

## 3. System Modules

The database is organised into six main business schemas.

| Schema | Main Responsibilities |
|---|---|
| Core | Employees, departments, organisational structure and shared business records |
| HR | Employee administration and workforce-related processes |
| Sales | Customers, orders, order items, modifications and deliveries |
| Finance | Invoicing, payments, approvals, financial controls and period close |
| Inventory | Stock records, receipts, movements, valuation and stock control |
| Production | Recipes, production batches, material consumption and quality control |

## 4. Key Business Workflows

### Order to Delivery
Customer orders progress through controlled sales, payment, production and delivery processes.

### Procure to Inventory
Procurement activities support supplier purchasing, goods receipt and inventory updates.

### Production to Finished Goods
Production uses defined recipes and material requirements, with batch tracking and quality inspection.

### Record to Report
Financial workflows include customer invoicing, payment verification, approval controls and management reporting.

### Inventory to Control
Inventory processes support stock movements, valuation, minimum stock monitoring and quality-hold controls.

### Governance and Audit
Business processes incorporate approval responsibilities, validation rules, audit history and management oversight.

## 5. Database and Technical Design

The project uses:

- PostgreSQL 17
- SQL and PL/pgSQL
- Relational database design
- Primary and foreign key relationships
- Constraints and indexes
- Views and reporting queries
- Functions and triggers
- Transaction management
- Role-based database permissions
- Audit and workflow controls

## 6. Business Controls

The system explores practical internal controls, including:

- Independent payment recording and verification.
- Controlled approval authority.
- Validation of operational status changes.
- Production quality inspection.
- Restricted modification of completed records.
- Inventory quarantine and stock controls.
- Financial period-close reviews and follow-up actions.

## 7. Reporting and Management Oversight

The project includes management reporting across sales, inventory, production and finance.

It also demonstrates a November 2026 financial period-close workflow with 16 of 16 mandatory controls completed and reviewed.

Outstanding follow-up actions are tracked separately from completed close controls.

## 8. Quality Assurance

Testing has covered selected database rules and business workflows, including:

- Order modification and approval controls.
- Customer invoice and payment verification.
- Production and inventory validations.
- Delivery status transitions and audit history.
- Financial close controls and management dashboards.

Test data is synthetic and used for demonstration.

## 9. Project Scope and Limitations

FREESIA ERP is an independent database portfolio prototype. It is not presented as a fully deployed commercial ERP system.

The project demonstrates database-level business controls but does not yet constitute a production-ready security environment. Authentication, deployment security, complete general-ledger integration and fully substantiated financial statements require further development.

## 10. Learning and Professional Skills Demonstrated

- PostgreSQL database development
- Advanced SQL querying
- Relational database design
- Business process modelling
- Inventory and warehouse management concepts
- Procurement and production workflows
- Financial control concepts
- Database reporting and management dashboards
- Data integrity and audit trail design

## 11. Project Purpose

This project demonstrates the practical application of SQL and PostgreSQL to business operations and ERP process design.

It serves as a portfolio project showcasing the connection between database management, operational processes, financial controls and management information systems.
