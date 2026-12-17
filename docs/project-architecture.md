# FREESIA ERP — Database Architecture

## 1. Introduction

FREESIA ERP uses a modular PostgreSQL database architecture organised into six schemas: Core, Finance, HR, Inventory, Production and Sales.

Each schema is responsible for a specific business function while supporting the overall operation of the food production and meal-delivery business.

## 2. Schema Responsibilities

| Schema | Main Responsibilities |
|---|---|
| **Core** | Employees, departments, roles and access management |
| **Finance** | Invoices, payments, accounting records and financial controls |
| **HR** | Attendance, leave and payroll records |
| **Inventory** | Stock management, warehouses and goods receipts |
| **Production** | Recipes, production batches and quality inspections |
| **Sales** | Customer management, orders, invoicing and delivery |

## 3. Business Information Flow

The main operational workflow follows this sequence:

1. **Procurement:** Purchasing materials from approved suppliers.
2. **Inventory:** Receiving, inspecting and recording purchased materials.
3. **Production:** Using available materials to manufacture finished products.
4. **Sales:** Processing customer orders and coordinating deliveries.
5. **Finance:** Recording financial transactions, payments and financial controls.

Core provides shared organisational information, while HR supports employee administration.

## 4. Database Design Principles

The project applies the following database design principles:

- Relational database modelling.
- Primary-key and foreign-key relationships.
- Data integrity constraints.
- Database views and reporting queries.
- SQL functions and triggers.
- Workflow and transaction controls.
- Structured data organisation across business schemas.

## 5. Technology Stack

| Technology | Purpose |
|---|---|
| PostgreSQL 17 | Relational database management system |
| SQL | Database definition, queries and business logic |
| pgAdmin 4 | Database administration and management |
| GitHub | Source code management and project documentation |

## 6. Architecture Scope

This document presents the logical business architecture and responsibilities of the six schemas. It is not intended to represent every individual database table or foreign-key relationship.

FREESIA ERP is an independent portfolio prototype developed with synthetic/test data and is not deployed as a live commercial system.

---

**Project:** FREESIA ERP  
**Database:** PostgreSQL 17  
**Architecture:** Modular relational database architecture  
**Project Status:** Portfolio prototype
