# FREESIA ERP — SQL Showcase

## Overview

This document highlights six representative SQL reporting queries developed for the FREESIA ERP portfolio project.

The reports demonstrate how PostgreSQL can support management decision-making, financial monitoring, inventory control, production planning, supplier evaluation, and sales order fulfilment.

## 1. Management KPI Summary Report

**SQL File:** ‘sql/reports/management_kpi_summary.sql’

**Source View:** ‘finance.vw_management_kpi_dashboard’

**Purpose:** Provides management with a high-level summary of sales orders, invoicing, customer collections, and outstanding balances.

**SQL Techniques Demonstrated:**

* Aggregate reporting through a database view.
* Percentage calculations.
* ROUND() for numerical presentation.
* NULLIF() to prevent division-by-zero errors.

## 2. Inventory Stock Status Report

**SQL File:** ‘sql/reports/inventory_stock_status.sql’

**Source View:** ‘inventory.vw_low_stock’

**Purpose:** Identifies inventory items at or below their minimum stock levels and calculates potential stock shortages.

**SQL Techniques Demonstrated:**

* GREATEST() for shortage calculations.
* CASE expressions for stock alerts.
* ORDER BY for prioritising low-stock items.

## 3. Accounts Payable Aging Report

**SQL File:** ‘sql/reports/accounts_payable_aging.sql’

**Source View:** ‘finance.vw_accounts_payable_aging’

**Purpose:** Monitors outstanding supplier invoice balances, payment deadlines, and overdue obligations.

**SQL Techniques Demonstrated:**

* Financial reporting.
* Invoice aging analysis.
* CASE expressions for payment classification.
* Multi-column sorting.

## 4. Production Summary Report

**SQL File:** ‘sql/reports/production_summary_report.sql’

**Source View:** ‘production.vw_production_summary’

**Purpose:** Compares planned and actual production quantities and identifies production variances.

**SQL Techniques Demonstrated:**

* Production variance analysis.
* Conditional classification using CASE.
* Production status monitoring.
* Date-based sorting.

## 5. Supplier Delivery Performance Report

**SQL File:** ‘sql/reports/supplier_delivery_performance.sql’

**Source View:** ‘finance.vw_supplier_delivery_performance’

**Purpose:** Evaluates supplier delivery reliability using received orders, on-time deliveries, and late deliveries.

**SQL Techniques Demonstrated:**

* Supplier performance measurement.
* Percentage-based performance calculations.
* CASE expressions for performance ratings.
* NULLS LAST for handling missing delivery rates.

## 6. Sales Order Fulfilment Report

**SQL File:** ‘sql/reports/sales_order_fulfilment.sql’

**Source View:** ‘sales.vw_management_sales_report’

**Purpose:** Summarises customer orders, order values, production schedules, and expected delivery dates.

**SQL Techniques Demonstrated:**

* Multi-condition CASE expressions.
* IN and NOT IN.
* CURRENT_DATE for overdue monitoring.
* Business workflow classification.
* Multi-column sorting.

## Technical Skills Demonstrated

The six reports demonstrate practical PostgreSQL knowledge, including:

* SELECT statements and column aliases.
* Database views.
* CASE expressions.
* Conditional logic.
* Mathematical calculations.
* NULL handling.
* Date-based conditions.
* Sorting and report presentation.
* Financial and operational reporting.

## Business Value

Business Area	Reporting Benefit
Management	Tracks business performance.
Inventory	Identifies stock shortages.
Finance	Monitors supplier obligations.
Production	Measures output against plans.
Procurement	Evaluates supplier delivery reliability.
Sales	Monitors customer order fulfilment.

## Project Scope

FREESIA ERP is an independent portfolio demonstration developed using PostgreSQL and synthetic test data. The showcased queries illustrate reporting logic and database design. Their inclusion does not independently establish production deployment or execution validation.

## Conclusion

The SQL Showcase demonstrates how relational database design and PostgreSQL reporting techniques can translate business requirements into useful operational and management information.
