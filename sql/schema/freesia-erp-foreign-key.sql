-- FREESIA ERP
-- Original PostgreSQL foreign-key constraint definitions
-- Extracted unchanged from freesia-erp-schema.sql
-- Total foreign-key constraints: 497

--
-- TOC entry 7348 (class 2606 OID 32831)
-- Name: departments departments_manager_employee_id_fkey; Type: FK CONSTRAINT; Schema: core; Owner: postgres
--

ALTER TABLE ONLY core.departments
    ADD CONSTRAINT departments_manager_employee_id_fkey FOREIGN KEY (manager_employee_id) REFERENCES core.employees(employee_id);


--
-- TOC entry 7349 (class 2606 OID 32821)
-- Name: employees employees_department_id_fkey; Type: FK CONSTRAINT; Schema: core; Owner: postgres
--

ALTER TABLE ONLY core.employees
    ADD CONSTRAINT employees_department_id_fkey FOREIGN KEY (department_id) REFERENCES core.departments(department_id);


--
-- TOC entry 7350 (class 2606 OID 32826)
-- Name: employees employees_organizational_unit_id_fkey; Type: FK CONSTRAINT; Schema: core; Owner: postgres
--

ALTER TABLE ONLY core.employees
    ADD CONSTRAINT employees_organizational_unit_id_fkey FOREIGN KEY (organizational_unit_id) REFERENCES core.organizational_units(organizational_unit_id);


--
-- TOC entry 7351 (class 2606 OID 32836)
-- Name: employees employees_reports_to_employee_id_fkey; Type: FK CONSTRAINT; Schema: core; Owner: postgres
--

ALTER TABLE ONLY core.employees
    ADD CONSTRAINT employees_reports_to_employee_id_fkey FOREIGN KEY (reports_to_employee_id) REFERENCES core.employees(employee_id);


--
-- TOC entry 7787 (class 2606 OID 37155)
-- Name: user_accounts user_accounts_employee_id_fkey; Type: FK CONSTRAINT; Schema: core; Owner: postgres
--

ALTER TABLE ONLY core.user_accounts
    ADD CONSTRAINT user_accounts_employee_id_fkey FOREIGN KEY (employee_id) REFERENCES core.employees(employee_id);


--
-- TOC entry 7788 (class 2606 OID 37160)
-- Name: user_accounts user_accounts_role_id_fkey; Type: FK CONSTRAINT; Schema: core; Owner: postgres
--

ALTER TABLE ONLY core.user_accounts
    ADD CONSTRAINT user_accounts_role_id_fkey FOREIGN KEY (role_id) REFERENCES core.system_roles(role_id);


--
-- TOC entry 7835 (class 2606 OID 38063)
-- Name: approval_authorities approval_authorities_employee_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.approval_authorities
    ADD CONSTRAINT approval_authorities_employee_id_fkey FOREIGN KEY (employee_id) REFERENCES core.employees(employee_id);


--
-- TOC entry 7836 (class 2606 OID 38068)
-- Name: approval_authorities approval_authorities_granted_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.approval_authorities
    ADD CONSTRAINT approval_authorities_granted_by_fkey FOREIGN KEY (granted_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7837 (class 2606 OID 38075)
-- Name: approval_authorities approval_authorities_period_closure_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.approval_authorities
    ADD CONSTRAINT approval_authorities_period_closure_id_fkey FOREIGN KEY (period_closure_id) REFERENCES finance.financial_period_closures(period_closure_id);


--
-- TOC entry 7530 (class 2606 OID 34670)
-- Name: bank_reconciliation_adjustments bank_reconciliation_adjustments_approved_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.bank_reconciliation_adjustments
    ADD CONSTRAINT bank_reconciliation_adjustments_approved_by_fkey FOREIGN KEY (approved_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7531 (class 2606 OID 34660)
-- Name: bank_reconciliation_adjustments bank_reconciliation_adjustments_bank_reconciliation_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.bank_reconciliation_adjustments
    ADD CONSTRAINT bank_reconciliation_adjustments_bank_reconciliation_id_fkey FOREIGN KEY (bank_reconciliation_id) REFERENCES finance.bank_reconciliations(bank_reconciliation_id);


--
-- TOC entry 7532 (class 2606 OID 34665)
-- Name: bank_reconciliation_adjustments bank_reconciliation_adjustments_recorded_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.bank_reconciliation_adjustments
    ADD CONSTRAINT bank_reconciliation_adjustments_recorded_by_fkey FOREIGN KEY (recorded_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7809 (class 2606 OID 37624)
-- Name: bank_reconciliation_exceptions bank_reconciliation_exceptions_assigned_to_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.bank_reconciliation_exceptions
    ADD CONSTRAINT bank_reconciliation_exceptions_assigned_to_fkey FOREIGN KEY (assigned_to) REFERENCES core.employees(employee_id);


--
-- TOC entry 7810 (class 2606 OID 37619)
-- Name: bank_reconciliation_exceptions bank_reconciliation_exceptions_bank_transaction_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.bank_reconciliation_exceptions
    ADD CONSTRAINT bank_reconciliation_exceptions_bank_transaction_id_fkey FOREIGN KEY (bank_transaction_id) REFERENCES finance.bank_statement_transactions(bank_transaction_id);


--
-- TOC entry 7811 (class 2606 OID 37639)
-- Name: bank_reconciliation_exceptions bank_reconciliation_exceptions_related_bank_transaction_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.bank_reconciliation_exceptions
    ADD CONSTRAINT bank_reconciliation_exceptions_related_bank_transaction_id_fkey FOREIGN KEY (related_bank_transaction_id) REFERENCES finance.bank_statement_transactions(bank_transaction_id);


--
-- TOC entry 7812 (class 2606 OID 37629)
-- Name: bank_reconciliation_exceptions bank_reconciliation_exceptions_resolved_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.bank_reconciliation_exceptions
    ADD CONSTRAINT bank_reconciliation_exceptions_resolved_by_fkey FOREIGN KEY (resolved_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7825 (class 2606 OID 37858)
-- Name: bank_reconciliation_match_history bank_reconciliation_match_history_action_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.bank_reconciliation_match_history
    ADD CONSTRAINT bank_reconciliation_match_history_action_by_fkey FOREIGN KEY (action_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7813 (class 2606 OID 37664)
-- Name: bank_reconciliation_matches bank_reconciliation_matches_bank_transaction_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.bank_reconciliation_matches
    ADD CONSTRAINT bank_reconciliation_matches_bank_transaction_id_fkey FOREIGN KEY (bank_transaction_id) REFERENCES finance.bank_statement_transactions(bank_transaction_id);


--
-- TOC entry 7814 (class 2606 OID 37674)
-- Name: bank_reconciliation_matches bank_reconciliation_matches_matched_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.bank_reconciliation_matches
    ADD CONSTRAINT bank_reconciliation_matches_matched_by_fkey FOREIGN KEY (matched_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7815 (class 2606 OID 37669)
-- Name: bank_reconciliation_matches bank_reconciliation_matches_supplier_payment_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.bank_reconciliation_matches
    ADD CONSTRAINT bank_reconciliation_matches_supplier_payment_id_fkey FOREIGN KEY (supplier_payment_id) REFERENCES finance.supplier_payments(supplier_payment_id);


--
-- TOC entry 7527 (class 2606 OID 34628)
-- Name: bank_reconciliations bank_reconciliations_bank_statement_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.bank_reconciliations
    ADD CONSTRAINT bank_reconciliations_bank_statement_id_fkey FOREIGN KEY (bank_statement_id) REFERENCES finance.bank_statements(bank_statement_id);


--
-- TOC entry 7528 (class 2606 OID 34633)
-- Name: bank_reconciliations bank_reconciliations_performed_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.bank_reconciliations
    ADD CONSTRAINT bank_reconciliations_performed_by_fkey FOREIGN KEY (performed_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7529 (class 2606 OID 34638)
-- Name: bank_reconciliations bank_reconciliations_reviewed_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.bank_reconciliations
    ADD CONSTRAINT bank_reconciliations_reviewed_by_fkey FOREIGN KEY (reviewed_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7823 (class 2606 OID 37806)
-- Name: bank_statement_closure_cycles bank_statement_closure_cycles_closed_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.bank_statement_closure_cycles
    ADD CONSTRAINT bank_statement_closure_cycles_closed_by_fkey FOREIGN KEY (closed_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7824 (class 2606 OID 37801)
-- Name: bank_statement_closure_cycles bank_statement_closure_cycles_closure_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.bank_statement_closure_cycles
    ADD CONSTRAINT bank_statement_closure_cycles_closure_id_fkey FOREIGN KEY (closure_id) REFERENCES finance.bank_statement_closures(closure_id);


--
-- TOC entry 7816 (class 2606 OID 37707)
-- Name: bank_statement_closures bank_statement_closures_closed_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.bank_statement_closures
    ADD CONSTRAINT bank_statement_closures_closed_by_fkey FOREIGN KEY (closed_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7525 (class 2606 OID 34603)
-- Name: bank_statement_lines bank_statement_lines_bank_statement_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.bank_statement_lines
    ADD CONSTRAINT bank_statement_lines_bank_statement_id_fkey FOREIGN KEY (bank_statement_id) REFERENCES finance.bank_statements(bank_statement_id);


--
-- TOC entry 7526 (class 2606 OID 34608)
-- Name: bank_statement_lines bank_statement_lines_matched_bank_transaction_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.bank_statement_lines
    ADD CONSTRAINT bank_statement_lines_matched_bank_transaction_id_fkey FOREIGN KEY (matched_bank_transaction_id) REFERENCES finance.bank_transactions(bank_transaction_id);


--
-- TOC entry 7817 (class 2606 OID 37738)
-- Name: bank_statement_reopenings bank_statement_reopenings_approved_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.bank_statement_reopenings
    ADD CONSTRAINT bank_statement_reopenings_approved_by_fkey FOREIGN KEY (approved_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7818 (class 2606 OID 37733)
-- Name: bank_statement_reopenings bank_statement_reopenings_requested_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.bank_statement_reopenings
    ADD CONSTRAINT bank_statement_reopenings_requested_by_fkey FOREIGN KEY (requested_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7819 (class 2606 OID 37728)
-- Name: bank_statement_reopenings bank_statement_reopenings_statement_reference_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.bank_statement_reopenings
    ADD CONSTRAINT bank_statement_reopenings_statement_reference_fkey FOREIGN KEY (statement_reference) REFERENCES finance.bank_statement_closures(statement_reference);


--
-- TOC entry 7523 (class 2606 OID 34577)
-- Name: bank_statements bank_statements_bank_account_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.bank_statements
    ADD CONSTRAINT bank_statements_bank_account_id_fkey FOREIGN KEY (bank_account_id) REFERENCES finance.company_bank_accounts(bank_account_id);


--
-- TOC entry 7524 (class 2606 OID 34582)
-- Name: bank_statements bank_statements_uploaded_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.bank_statements
    ADD CONSTRAINT bank_statements_uploaded_by_fkey FOREIGN KEY (uploaded_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7820 (class 2606 OID 37774)
-- Name: bank_transaction_corrections bank_transaction_corrections_approved_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.bank_transaction_corrections
    ADD CONSTRAINT bank_transaction_corrections_approved_by_fkey FOREIGN KEY (approved_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7821 (class 2606 OID 37764)
-- Name: bank_transaction_corrections bank_transaction_corrections_bank_transaction_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.bank_transaction_corrections
    ADD CONSTRAINT bank_transaction_corrections_bank_transaction_id_fkey FOREIGN KEY (bank_transaction_id) REFERENCES finance.bank_statement_transactions(bank_transaction_id);


--
-- TOC entry 7822 (class 2606 OID 37769)
-- Name: bank_transaction_corrections bank_transaction_corrections_requested_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.bank_transaction_corrections
    ADD CONSTRAINT bank_transaction_corrections_requested_by_fkey FOREIGN KEY (requested_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7463 (class 2606 OID 33980)
-- Name: bank_transactions bank_transactions_bank_account_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.bank_transactions
    ADD CONSTRAINT bank_transactions_bank_account_id_fkey FOREIGN KEY (bank_account_id) REFERENCES finance.company_bank_accounts(bank_account_id);


--
-- TOC entry 7464 (class 2606 OID 33985)
-- Name: bank_transactions bank_transactions_recorded_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.bank_transactions
    ADD CONSTRAINT bank_transactions_recorded_by_fkey FOREIGN KEY (recorded_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7470 (class 2606 OID 34069)
-- Name: cash_deposits cash_deposits_bank_account_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.cash_deposits
    ADD CONSTRAINT cash_deposits_bank_account_id_fkey FOREIGN KEY (bank_account_id) REFERENCES finance.company_bank_accounts(bank_account_id);


--
-- TOC entry 7471 (class 2606 OID 34074)
-- Name: cash_deposits cash_deposits_bank_transaction_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.cash_deposits
    ADD CONSTRAINT cash_deposits_bank_transaction_id_fkey FOREIGN KEY (bank_transaction_id) REFERENCES finance.bank_transactions(bank_transaction_id);


--
-- TOC entry 7472 (class 2606 OID 34079)
-- Name: cash_deposits cash_deposits_deposited_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.cash_deposits
    ADD CONSTRAINT cash_deposits_deposited_by_fkey FOREIGN KEY (deposited_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7473 (class 2606 OID 34064)
-- Name: cash_deposits cash_deposits_reconciliation_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.cash_deposits
    ADD CONSTRAINT cash_deposits_reconciliation_id_fkey FOREIGN KEY (reconciliation_id) REFERENCES finance.cash_reconciliations(reconciliation_id);


--
-- TOC entry 7474 (class 2606 OID 34084)
-- Name: cash_deposits cash_deposits_verified_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.cash_deposits
    ADD CONSTRAINT cash_deposits_verified_by_fkey FOREIGN KEY (verified_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7467 (class 2606 OID 34045)
-- Name: cash_reconciliation_adjustments cash_reconciliation_adjustments_approved_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.cash_reconciliation_adjustments
    ADD CONSTRAINT cash_reconciliation_adjustments_approved_by_fkey FOREIGN KEY (approved_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7468 (class 2606 OID 34040)
-- Name: cash_reconciliation_adjustments cash_reconciliation_adjustments_investigated_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.cash_reconciliation_adjustments
    ADD CONSTRAINT cash_reconciliation_adjustments_investigated_by_fkey FOREIGN KEY (investigated_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7469 (class 2606 OID 34035)
-- Name: cash_reconciliation_adjustments cash_reconciliation_adjustments_reconciliation_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.cash_reconciliation_adjustments
    ADD CONSTRAINT cash_reconciliation_adjustments_reconciliation_id_fkey FOREIGN KEY (reconciliation_id) REFERENCES finance.cash_reconciliations(reconciliation_id);


--
-- TOC entry 7465 (class 2606 OID 34008)
-- Name: cash_reconciliations cash_reconciliations_counted_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.cash_reconciliations
    ADD CONSTRAINT cash_reconciliations_counted_by_fkey FOREIGN KEY (counted_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7466 (class 2606 OID 34013)
-- Name: cash_reconciliations cash_reconciliations_verified_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.cash_reconciliations
    ADD CONSTRAINT cash_reconciliations_verified_by_fkey FOREIGN KEY (verified_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7508 (class 2606 OID 34423)
-- Name: chart_of_accounts chart_of_accounts_parent_account_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.chart_of_accounts
    ADD CONSTRAINT chart_of_accounts_parent_account_id_fkey FOREIGN KEY (parent_account_id) REFERENCES finance.chart_of_accounts(account_id);


--
-- TOC entry 7461 (class 2606 OID 33940)
-- Name: customer_account_statements customer_account_statements_customer_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.customer_account_statements
    ADD CONSTRAINT customer_account_statements_customer_id_fkey FOREIGN KEY (customer_id) REFERENCES sales.customers(customer_id);


--
-- TOC entry 7462 (class 2606 OID 33945)
-- Name: customer_account_statements customer_account_statements_generated_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.customer_account_statements
    ADD CONSTRAINT customer_account_statements_generated_by_fkey FOREIGN KEY (generated_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7442 (class 2606 OID 33775)
-- Name: customer_invoices customer_invoices_customer_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.customer_invoices
    ADD CONSTRAINT customer_invoices_customer_id_fkey FOREIGN KEY (customer_id) REFERENCES sales.customers(customer_id);


--
-- TOC entry 7443 (class 2606 OID 33770)
-- Name: customer_invoices customer_invoices_order_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.customer_invoices
    ADD CONSTRAINT customer_invoices_order_id_fkey FOREIGN KEY (order_id) REFERENCES sales.customer_orders(order_id);


--
-- TOC entry 7444 (class 2606 OID 33780)
-- Name: customer_invoices customer_invoices_prepared_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.customer_invoices
    ADD CONSTRAINT customer_invoices_prepared_by_fkey FOREIGN KEY (prepared_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7445 (class 2606 OID 33785)
-- Name: customer_invoices customer_invoices_verified_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.customer_invoices
    ADD CONSTRAINT customer_invoices_verified_by_fkey FOREIGN KEY (verified_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7458 (class 2606 OID 33915)
-- Name: customer_payment_receipts customer_payment_receipts_customer_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.customer_payment_receipts
    ADD CONSTRAINT customer_payment_receipts_customer_id_fkey FOREIGN KEY (customer_id) REFERENCES sales.customers(customer_id);


--
-- TOC entry 7459 (class 2606 OID 33920)
-- Name: customer_payment_receipts customer_payment_receipts_issued_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.customer_payment_receipts
    ADD CONSTRAINT customer_payment_receipts_issued_by_fkey FOREIGN KEY (issued_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7460 (class 2606 OID 33910)
-- Name: customer_payment_receipts customer_payment_receipts_payment_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.customer_payment_receipts
    ADD CONSTRAINT customer_payment_receipts_payment_id_fkey FOREIGN KEY (payment_id) REFERENCES finance.customer_payments(payment_id);


--
-- TOC entry 7843 (class 2606 OID 38208)
-- Name: customer_payment_status_history customer_payment_status_history_changed_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.customer_payment_status_history
    ADD CONSTRAINT customer_payment_status_history_changed_by_fkey FOREIGN KEY (changed_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7844 (class 2606 OID 38203)
-- Name: customer_payment_status_history customer_payment_status_history_payment_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.customer_payment_status_history
    ADD CONSTRAINT customer_payment_status_history_payment_id_fkey FOREIGN KEY (payment_id) REFERENCES finance.customer_payments(payment_id);


--
-- TOC entry 7446 (class 2606 OID 33813)
-- Name: customer_payments customer_payments_customer_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.customer_payments
    ADD CONSTRAINT customer_payments_customer_id_fkey FOREIGN KEY (customer_id) REFERENCES sales.customers(customer_id);


--
-- TOC entry 7447 (class 2606 OID 33808)
-- Name: customer_payments customer_payments_invoice_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.customer_payments
    ADD CONSTRAINT customer_payments_invoice_id_fkey FOREIGN KEY (invoice_id) REFERENCES finance.customer_invoices(invoice_id);


--
-- TOC entry 7448 (class 2606 OID 33818)
-- Name: customer_payments customer_payments_recorded_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.customer_payments
    ADD CONSTRAINT customer_payments_recorded_by_fkey FOREIGN KEY (recorded_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7449 (class 2606 OID 33823)
-- Name: customer_payments customer_payments_verified_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.customer_payments
    ADD CONSTRAINT customer_payments_verified_by_fkey FOREIGN KEY (verified_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7452 (class 2606 OID 33889)
-- Name: customer_refunds customer_refunds_approved_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.customer_refunds
    ADD CONSTRAINT customer_refunds_approved_by_fkey FOREIGN KEY (approved_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7453 (class 2606 OID 33874)
-- Name: customer_refunds customer_refunds_customer_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.customer_refunds
    ADD CONSTRAINT customer_refunds_customer_id_fkey FOREIGN KEY (customer_id) REFERENCES sales.customers(customer_id);


--
-- TOC entry 7454 (class 2606 OID 33869)
-- Name: customer_refunds customer_refunds_invoice_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.customer_refunds
    ADD CONSTRAINT customer_refunds_invoice_id_fkey FOREIGN KEY (invoice_id) REFERENCES finance.customer_invoices(invoice_id);


--
-- TOC entry 7455 (class 2606 OID 33864)
-- Name: customer_refunds customer_refunds_payment_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.customer_refunds
    ADD CONSTRAINT customer_refunds_payment_id_fkey FOREIGN KEY (payment_id) REFERENCES finance.customer_payments(payment_id);


--
-- TOC entry 7456 (class 2606 OID 33879)
-- Name: customer_refunds customer_refunds_requested_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.customer_refunds
    ADD CONSTRAINT customer_refunds_requested_by_fkey FOREIGN KEY (requested_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7457 (class 2606 OID 33884)
-- Name: customer_refunds customer_refunds_reviewed_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.customer_refunds
    ADD CONSTRAINT customer_refunds_reviewed_by_fkey FOREIGN KEY (reviewed_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7504 (class 2606 OID 34400)
-- Name: exchange_rates exchange_rates_approved_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.exchange_rates
    ADD CONSTRAINT exchange_rates_approved_by_fkey FOREIGN KEY (approved_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7505 (class 2606 OID 34395)
-- Name: exchange_rates exchange_rates_entered_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.exchange_rates
    ADD CONSTRAINT exchange_rates_entered_by_fkey FOREIGN KEY (entered_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7506 (class 2606 OID 34385)
-- Name: exchange_rates exchange_rates_from_currency_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.exchange_rates
    ADD CONSTRAINT exchange_rates_from_currency_id_fkey FOREIGN KEY (from_currency_id) REFERENCES finance.currencies(currency_id);


--
-- TOC entry 7507 (class 2606 OID 34390)
-- Name: exchange_rates exchange_rates_to_currency_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.exchange_rates
    ADD CONSTRAINT exchange_rates_to_currency_id_fkey FOREIGN KEY (to_currency_id) REFERENCES finance.currencies(currency_id);


--
-- TOC entry 7483 (class 2606 OID 34180)
-- Name: expense_documents expense_documents_expense_payment_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.expense_documents
    ADD CONSTRAINT expense_documents_expense_payment_id_fkey FOREIGN KEY (expense_payment_id) REFERENCES finance.expense_payments(expense_payment_id);


--
-- TOC entry 7484 (class 2606 OID 34175)
-- Name: expense_documents expense_documents_expense_request_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.expense_documents
    ADD CONSTRAINT expense_documents_expense_request_id_fkey FOREIGN KEY (expense_request_id) REFERENCES finance.expense_requests(expense_request_id);


--
-- TOC entry 7485 (class 2606 OID 34185)
-- Name: expense_documents expense_documents_uploaded_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.expense_documents
    ADD CONSTRAINT expense_documents_uploaded_by_fkey FOREIGN KEY (uploaded_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7478 (class 2606 OID 34143)
-- Name: expense_payments expense_payments_bank_account_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.expense_payments
    ADD CONSTRAINT expense_payments_bank_account_id_fkey FOREIGN KEY (bank_account_id) REFERENCES finance.company_bank_accounts(bank_account_id);


--
-- TOC entry 7479 (class 2606 OID 34148)
-- Name: expense_payments expense_payments_bank_transaction_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.expense_payments
    ADD CONSTRAINT expense_payments_bank_transaction_id_fkey FOREIGN KEY (bank_transaction_id) REFERENCES finance.bank_transactions(bank_transaction_id);


--
-- TOC entry 7480 (class 2606 OID 34138)
-- Name: expense_payments expense_payments_expense_request_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.expense_payments
    ADD CONSTRAINT expense_payments_expense_request_id_fkey FOREIGN KEY (expense_request_id) REFERENCES finance.expense_requests(expense_request_id);


--
-- TOC entry 7481 (class 2606 OID 34153)
-- Name: expense_payments expense_payments_processed_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.expense_payments
    ADD CONSTRAINT expense_payments_processed_by_fkey FOREIGN KEY (processed_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7482 (class 2606 OID 34158)
-- Name: expense_payments expense_payments_verified_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.expense_payments
    ADD CONSTRAINT expense_payments_verified_by_fkey FOREIGN KEY (verified_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7475 (class 2606 OID 34119)
-- Name: expense_requests expense_requests_approved_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.expense_requests
    ADD CONSTRAINT expense_requests_approved_by_fkey FOREIGN KEY (approved_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7476 (class 2606 OID 34109)
-- Name: expense_requests expense_requests_department_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.expense_requests
    ADD CONSTRAINT expense_requests_department_id_fkey FOREIGN KEY (department_id) REFERENCES core.departments(department_id);


--
-- TOC entry 7477 (class 2606 OID 34114)
-- Name: expense_requests expense_requests_requested_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.expense_requests
    ADD CONSTRAINT expense_requests_requested_by_fkey FOREIGN KEY (requested_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7832 (class 2606 OID 38025)
-- Name: financial_period_approvals financial_period_approvals_approved_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.financial_period_approvals
    ADD CONSTRAINT financial_period_approvals_approved_by_fkey FOREIGN KEY (approved_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7833 (class 2606 OID 38015)
-- Name: financial_period_approvals financial_period_approvals_period_closure_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.financial_period_approvals
    ADD CONSTRAINT financial_period_approvals_period_closure_id_fkey FOREIGN KEY (period_closure_id) REFERENCES finance.financial_period_closures(period_closure_id);


--
-- TOC entry 7834 (class 2606 OID 38020)
-- Name: financial_period_approvals financial_period_approvals_requested_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.financial_period_approvals
    ADD CONSTRAINT financial_period_approvals_requested_by_fkey FOREIGN KEY (requested_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7826 (class 2606 OID 37929)
-- Name: financial_period_closures financial_period_closures_approved_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.financial_period_closures
    ADD CONSTRAINT financial_period_closures_approved_by_fkey FOREIGN KEY (approved_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7827 (class 2606 OID 37919)
-- Name: financial_period_closures financial_period_closures_prepared_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.financial_period_closures
    ADD CONSTRAINT financial_period_closures_prepared_by_fkey FOREIGN KEY (prepared_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7828 (class 2606 OID 37924)
-- Name: financial_period_closures financial_period_closures_reviewed_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.financial_period_closures
    ADD CONSTRAINT financial_period_closures_reviewed_by_fkey FOREIGN KEY (reviewed_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7841 (class 2606 OID 38146)
-- Name: financial_period_follow_up_history financial_period_follow_up_history_changed_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.financial_period_follow_up_history
    ADD CONSTRAINT financial_period_follow_up_history_changed_by_fkey FOREIGN KEY (changed_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7842 (class 2606 OID 38141)
-- Name: financial_period_follow_up_history financial_period_follow_up_history_follow_up_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.financial_period_follow_up_history
    ADD CONSTRAINT financial_period_follow_up_history_follow_up_id_fkey FOREIGN KEY (follow_up_id) REFERENCES finance.financial_period_follow_ups(follow_up_id);


--
-- TOC entry 7838 (class 2606 OID 38104)
-- Name: financial_period_follow_ups financial_period_follow_ups_assigned_to_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.financial_period_follow_ups
    ADD CONSTRAINT financial_period_follow_ups_assigned_to_fkey FOREIGN KEY (assigned_to) REFERENCES core.employees(employee_id);


--
-- TOC entry 7839 (class 2606 OID 38099)
-- Name: financial_period_follow_ups financial_period_follow_ups_period_closure_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.financial_period_follow_ups
    ADD CONSTRAINT financial_period_follow_ups_period_closure_id_fkey FOREIGN KEY (period_closure_id) REFERENCES finance.financial_period_closures(period_closure_id);


--
-- TOC entry 7840 (class 2606 OID 38109)
-- Name: financial_period_follow_ups financial_period_follow_ups_raised_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.financial_period_follow_ups
    ADD CONSTRAINT financial_period_follow_ups_raised_by_fkey FOREIGN KEY (raised_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7829 (class 2606 OID 37947)
-- Name: financial_period_reconciliation_checklist financial_period_reconciliation_checklis_period_closure_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.financial_period_reconciliation_checklist
    ADD CONSTRAINT financial_period_reconciliation_checklis_period_closure_id_fkey FOREIGN KEY (period_closure_id) REFERENCES finance.financial_period_closures(period_closure_id);


--
-- TOC entry 7830 (class 2606 OID 37952)
-- Name: financial_period_reconciliation_checklist financial_period_reconciliation_checklist_completed_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.financial_period_reconciliation_checklist
    ADD CONSTRAINT financial_period_reconciliation_checklist_completed_by_fkey FOREIGN KEY (completed_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7831 (class 2606 OID 37957)
-- Name: financial_period_reconciliation_checklist financial_period_reconciliation_checklist_reviewed_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.financial_period_reconciliation_checklist
    ADD CONSTRAINT financial_period_reconciliation_checklist_reviewed_by_fkey FOREIGN KEY (reviewed_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7509 (class 2606 OID 34447)
-- Name: financial_periods financial_periods_closed_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.financial_periods
    ADD CONSTRAINT financial_periods_closed_by_fkey FOREIGN KEY (closed_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7510 (class 2606 OID 34442)
-- Name: financial_periods financial_periods_created_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.financial_periods
    ADD CONSTRAINT financial_periods_created_by_fkey FOREIGN KEY (created_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7511 (class 2606 OID 34452)
-- Name: financial_periods financial_periods_reopened_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.financial_periods
    ADD CONSTRAINT financial_periods_reopened_by_fkey FOREIGN KEY (reopened_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7566 (class 2606 OID 35032)
-- Name: goods_received_note_items goods_received_note_items_grn_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.goods_received_note_items
    ADD CONSTRAINT goods_received_note_items_grn_id_fkey FOREIGN KEY (grn_id) REFERENCES finance.goods_received_notes(grn_id);


--
-- TOC entry 7567 (class 2606 OID 35037)
-- Name: goods_received_note_items goods_received_note_items_purchase_order_item_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.goods_received_note_items
    ADD CONSTRAINT goods_received_note_items_purchase_order_item_id_fkey FOREIGN KEY (purchase_order_item_id) REFERENCES finance.purchase_order_items(purchase_order_item_id);


--
-- TOC entry 7563 (class 2606 OID 35001)
-- Name: goods_received_notes goods_received_notes_purchase_order_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.goods_received_notes
    ADD CONSTRAINT goods_received_notes_purchase_order_id_fkey FOREIGN KEY (purchase_order_id) REFERENCES finance.purchase_orders(purchase_order_id);


--
-- TOC entry 7564 (class 2606 OID 35011)
-- Name: goods_received_notes goods_received_notes_received_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.goods_received_notes
    ADD CONSTRAINT goods_received_notes_received_by_fkey FOREIGN KEY (received_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7565 (class 2606 OID 35006)
-- Name: goods_received_notes goods_received_notes_supplier_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.goods_received_notes
    ADD CONSTRAINT goods_received_notes_supplier_id_fkey FOREIGN KEY (supplier_id) REFERENCES finance.suppliers(supplier_id);


--
-- TOC entry 7512 (class 2606 OID 34482)
-- Name: journal_entries journal_entries_approved_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.journal_entries
    ADD CONSTRAINT journal_entries_approved_by_fkey FOREIGN KEY (approved_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7513 (class 2606 OID 34472)
-- Name: journal_entries journal_entries_financial_period_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.journal_entries
    ADD CONSTRAINT journal_entries_financial_period_id_fkey FOREIGN KEY (financial_period_id) REFERENCES finance.financial_periods(financial_period_id);


--
-- TOC entry 7514 (class 2606 OID 34487)
-- Name: journal_entries journal_entries_posted_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.journal_entries
    ADD CONSTRAINT journal_entries_posted_by_fkey FOREIGN KEY (posted_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7515 (class 2606 OID 34477)
-- Name: journal_entries journal_entries_prepared_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.journal_entries
    ADD CONSTRAINT journal_entries_prepared_by_fkey FOREIGN KEY (prepared_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7516 (class 2606 OID 34518)
-- Name: journal_entry_lines journal_entry_lines_account_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.journal_entry_lines
    ADD CONSTRAINT journal_entry_lines_account_id_fkey FOREIGN KEY (account_id) REFERENCES finance.chart_of_accounts(account_id);


--
-- TOC entry 7517 (class 2606 OID 34523)
-- Name: journal_entry_lines journal_entry_lines_currency_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.journal_entry_lines
    ADD CONSTRAINT journal_entry_lines_currency_id_fkey FOREIGN KEY (currency_id) REFERENCES finance.currencies(currency_id);


--
-- TOC entry 7518 (class 2606 OID 34513)
-- Name: journal_entry_lines journal_entry_lines_journal_entry_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.journal_entry_lines
    ADD CONSTRAINT journal_entry_lines_journal_entry_id_fkey FOREIGN KEY (journal_entry_id) REFERENCES finance.journal_entries(journal_entry_id);


--
-- TOC entry 7519 (class 2606 OID 34558)
-- Name: journal_reversals journal_reversals_approved_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.journal_reversals
    ADD CONSTRAINT journal_reversals_approved_by_fkey FOREIGN KEY (approved_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7520 (class 2606 OID 34543)
-- Name: journal_reversals journal_reversals_original_journal_entry_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.journal_reversals
    ADD CONSTRAINT journal_reversals_original_journal_entry_id_fkey FOREIGN KEY (original_journal_entry_id) REFERENCES finance.journal_entries(journal_entry_id);


--
-- TOC entry 7521 (class 2606 OID 34553)
-- Name: journal_reversals journal_reversals_requested_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.journal_reversals
    ADD CONSTRAINT journal_reversals_requested_by_fkey FOREIGN KEY (requested_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7522 (class 2606 OID 34548)
-- Name: journal_reversals journal_reversals_reversal_journal_entry_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.journal_reversals
    ADD CONSTRAINT journal_reversals_reversal_journal_entry_id_fkey FOREIGN KEY (reversal_journal_entry_id) REFERENCES finance.journal_entries(journal_entry_id);


--
-- TOC entry 7450 (class 2606 OID 33839)
-- Name: payment_evidence payment_evidence_payment_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.payment_evidence
    ADD CONSTRAINT payment_evidence_payment_id_fkey FOREIGN KEY (payment_id) REFERENCES finance.customer_payments(payment_id);


--
-- TOC entry 7451 (class 2606 OID 33844)
-- Name: payment_evidence payment_evidence_uploaded_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.payment_evidence
    ADD CONSTRAINT payment_evidence_uploaded_by_fkey FOREIGN KEY (uploaded_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7496 (class 2606 OID 34304)
-- Name: petty_cash_claim_documents petty_cash_claim_documents_claim_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.petty_cash_claim_documents
    ADD CONSTRAINT petty_cash_claim_documents_claim_id_fkey FOREIGN KEY (claim_id) REFERENCES finance.petty_cash_expense_claims(claim_id);


--
-- TOC entry 7497 (class 2606 OID 34309)
-- Name: petty_cash_claim_documents petty_cash_claim_documents_uploaded_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.petty_cash_claim_documents
    ADD CONSTRAINT petty_cash_claim_documents_uploaded_by_fkey FOREIGN KEY (uploaded_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7492 (class 2606 OID 34282)
-- Name: petty_cash_expense_claims petty_cash_expense_claims_employee_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.petty_cash_expense_claims
    ADD CONSTRAINT petty_cash_expense_claims_employee_id_fkey FOREIGN KEY (employee_id) REFERENCES core.employees(employee_id);


--
-- TOC entry 7493 (class 2606 OID 34272)
-- Name: petty_cash_expense_claims petty_cash_expense_claims_petty_cash_fund_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.petty_cash_expense_claims
    ADD CONSTRAINT petty_cash_expense_claims_petty_cash_fund_id_fkey FOREIGN KEY (petty_cash_fund_id) REFERENCES finance.petty_cash_funds(petty_cash_fund_id);


--
-- TOC entry 7494 (class 2606 OID 34277)
-- Name: petty_cash_expense_claims petty_cash_expense_claims_petty_cash_transaction_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.petty_cash_expense_claims
    ADD CONSTRAINT petty_cash_expense_claims_petty_cash_transaction_id_fkey FOREIGN KEY (petty_cash_transaction_id) REFERENCES finance.petty_cash_transactions(petty_cash_transaction_id);


--
-- TOC entry 7495 (class 2606 OID 34287)
-- Name: petty_cash_expense_claims petty_cash_expense_claims_reviewed_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.petty_cash_expense_claims
    ADD CONSTRAINT petty_cash_expense_claims_reviewed_by_fkey FOREIGN KEY (reviewed_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7486 (class 2606 OID 34209)
-- Name: petty_cash_funds petty_cash_funds_custodian_employee_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.petty_cash_funds
    ADD CONSTRAINT petty_cash_funds_custodian_employee_id_fkey FOREIGN KEY (custodian_employee_id) REFERENCES core.employees(employee_id);


--
-- TOC entry 7498 (class 2606 OID 34348)
-- Name: petty_cash_replenishments petty_cash_replenishments_approved_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.petty_cash_replenishments
    ADD CONSTRAINT petty_cash_replenishments_approved_by_fkey FOREIGN KEY (approved_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7499 (class 2606 OID 34333)
-- Name: petty_cash_replenishments petty_cash_replenishments_bank_account_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.petty_cash_replenishments
    ADD CONSTRAINT petty_cash_replenishments_bank_account_id_fkey FOREIGN KEY (bank_account_id) REFERENCES finance.company_bank_accounts(bank_account_id);


--
-- TOC entry 7500 (class 2606 OID 34338)
-- Name: petty_cash_replenishments petty_cash_replenishments_bank_transaction_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.petty_cash_replenishments
    ADD CONSTRAINT petty_cash_replenishments_bank_transaction_id_fkey FOREIGN KEY (bank_transaction_id) REFERENCES finance.bank_transactions(bank_transaction_id);


--
-- TOC entry 7501 (class 2606 OID 34328)
-- Name: petty_cash_replenishments petty_cash_replenishments_petty_cash_fund_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.petty_cash_replenishments
    ADD CONSTRAINT petty_cash_replenishments_petty_cash_fund_id_fkey FOREIGN KEY (petty_cash_fund_id) REFERENCES finance.petty_cash_funds(petty_cash_fund_id);


--
-- TOC entry 7502 (class 2606 OID 34353)
-- Name: petty_cash_replenishments petty_cash_replenishments_processed_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.petty_cash_replenishments
    ADD CONSTRAINT petty_cash_replenishments_processed_by_fkey FOREIGN KEY (processed_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7503 (class 2606 OID 34343)
-- Name: petty_cash_replenishments petty_cash_replenishments_requested_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.petty_cash_replenishments
    ADD CONSTRAINT petty_cash_replenishments_requested_by_fkey FOREIGN KEY (requested_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7487 (class 2606 OID 34251)
-- Name: petty_cash_transactions petty_cash_transactions_approved_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.petty_cash_transactions
    ADD CONSTRAINT petty_cash_transactions_approved_by_fkey FOREIGN KEY (approved_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7488 (class 2606 OID 34231)
-- Name: petty_cash_transactions petty_cash_transactions_petty_cash_fund_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.petty_cash_transactions
    ADD CONSTRAINT petty_cash_transactions_petty_cash_fund_id_fkey FOREIGN KEY (petty_cash_fund_id) REFERENCES finance.petty_cash_funds(petty_cash_fund_id);


--
-- TOC entry 7489 (class 2606 OID 34246)
-- Name: petty_cash_transactions petty_cash_transactions_recorded_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.petty_cash_transactions
    ADD CONSTRAINT petty_cash_transactions_recorded_by_fkey FOREIGN KEY (recorded_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7490 (class 2606 OID 34236)
-- Name: petty_cash_transactions petty_cash_transactions_related_employee_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.petty_cash_transactions
    ADD CONSTRAINT petty_cash_transactions_related_employee_id_fkey FOREIGN KEY (related_employee_id) REFERENCES core.employees(employee_id);


--
-- TOC entry 7491 (class 2606 OID 34241)
-- Name: petty_cash_transactions petty_cash_transactions_related_expense_request_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.petty_cash_transactions
    ADD CONSTRAINT petty_cash_transactions_related_expense_request_id_fkey FOREIGN KEY (related_expense_request_id) REFERENCES finance.expense_requests(expense_request_id);


--
-- TOC entry 7561 (class 2606 OID 34980)
-- Name: purchase_order_approvals purchase_order_approvals_action_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.purchase_order_approvals
    ADD CONSTRAINT purchase_order_approvals_action_by_fkey FOREIGN KEY (action_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7562 (class 2606 OID 34975)
-- Name: purchase_order_approvals purchase_order_approvals_purchase_order_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.purchase_order_approvals
    ADD CONSTRAINT purchase_order_approvals_purchase_order_id_fkey FOREIGN KEY (purchase_order_id) REFERENCES finance.purchase_orders(purchase_order_id);


--
-- TOC entry 7559 (class 2606 OID 34955)
-- Name: purchase_order_items purchase_order_items_purchase_order_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.purchase_order_items
    ADD CONSTRAINT purchase_order_items_purchase_order_id_fkey FOREIGN KEY (purchase_order_id) REFERENCES finance.purchase_orders(purchase_order_id);


--
-- TOC entry 7560 (class 2606 OID 34960)
-- Name: purchase_order_items purchase_order_items_purchase_request_item_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.purchase_order_items
    ADD CONSTRAINT purchase_order_items_purchase_request_item_id_fkey FOREIGN KEY (purchase_request_item_id) REFERENCES finance.purchase_request_items(purchase_request_item_id);


--
-- TOC entry 7553 (class 2606 OID 34934)
-- Name: purchase_orders purchase_orders_approved_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.purchase_orders
    ADD CONSTRAINT purchase_orders_approved_by_fkey FOREIGN KEY (approved_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7554 (class 2606 OID 34924)
-- Name: purchase_orders purchase_orders_currency_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.purchase_orders
    ADD CONSTRAINT purchase_orders_currency_id_fkey FOREIGN KEY (currency_id) REFERENCES finance.currencies(currency_id);


--
-- TOC entry 7555 (class 2606 OID 34929)
-- Name: purchase_orders purchase_orders_prepared_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.purchase_orders
    ADD CONSTRAINT purchase_orders_prepared_by_fkey FOREIGN KEY (prepared_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7556 (class 2606 OID 34909)
-- Name: purchase_orders purchase_orders_purchase_request_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.purchase_orders
    ADD CONSTRAINT purchase_orders_purchase_request_id_fkey FOREIGN KEY (purchase_request_id) REFERENCES finance.purchase_requests(purchase_request_id);


--
-- TOC entry 7557 (class 2606 OID 34919)
-- Name: purchase_orders purchase_orders_selection_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.purchase_orders
    ADD CONSTRAINT purchase_orders_selection_id_fkey FOREIGN KEY (selection_id) REFERENCES finance.supplier_selections(selection_id);


--
-- TOC entry 7558 (class 2606 OID 34914)
-- Name: purchase_orders purchase_orders_supplier_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.purchase_orders
    ADD CONSTRAINT purchase_orders_supplier_id_fkey FOREIGN KEY (supplier_id) REFERENCES finance.suppliers(supplier_id);


--
-- TOC entry 7541 (class 2606 OID 34788)
-- Name: purchase_request_items purchase_request_items_purchase_request_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.purchase_request_items
    ADD CONSTRAINT purchase_request_items_purchase_request_id_fkey FOREIGN KEY (purchase_request_id) REFERENCES finance.purchase_requests(purchase_request_id);


--
-- TOC entry 7538 (class 2606 OID 34768)
-- Name: purchase_requests purchase_requests_approved_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.purchase_requests
    ADD CONSTRAINT purchase_requests_approved_by_fkey FOREIGN KEY (approved_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7539 (class 2606 OID 34758)
-- Name: purchase_requests purchase_requests_department_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.purchase_requests
    ADD CONSTRAINT purchase_requests_department_id_fkey FOREIGN KEY (department_id) REFERENCES core.departments(department_id);


--
-- TOC entry 7540 (class 2606 OID 34763)
-- Name: purchase_requests purchase_requests_requested_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.purchase_requests
    ADD CONSTRAINT purchase_requests_requested_by_fkey FOREIGN KEY (requested_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7602 (class 2606 OID 35376)
-- Name: supplier_account_reconciliations supplier_account_reconciliations_prepared_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_account_reconciliations
    ADD CONSTRAINT supplier_account_reconciliations_prepared_by_fkey FOREIGN KEY (prepared_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7603 (class 2606 OID 35381)
-- Name: supplier_account_reconciliations supplier_account_reconciliations_reviewed_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_account_reconciliations
    ADD CONSTRAINT supplier_account_reconciliations_reviewed_by_fkey FOREIGN KEY (reviewed_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7604 (class 2606 OID 35371)
-- Name: supplier_account_reconciliations supplier_account_reconciliations_supplier_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_account_reconciliations
    ADD CONSTRAINT supplier_account_reconciliations_supplier_id_fkey FOREIGN KEY (supplier_id) REFERENCES finance.suppliers(supplier_id);


--
-- TOC entry 7596 (class 2606 OID 35341)
-- Name: supplier_account_transactions supplier_account_transactions_credit_note_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_account_transactions
    ADD CONSTRAINT supplier_account_transactions_credit_note_id_fkey FOREIGN KEY (credit_note_id) REFERENCES finance.supplier_credit_notes(credit_note_id);


--
-- TOC entry 7597 (class 2606 OID 35346)
-- Name: supplier_account_transactions supplier_account_transactions_currency_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_account_transactions
    ADD CONSTRAINT supplier_account_transactions_currency_id_fkey FOREIGN KEY (currency_id) REFERENCES finance.currencies(currency_id);


--
-- TOC entry 7598 (class 2606 OID 35351)
-- Name: supplier_account_transactions supplier_account_transactions_recorded_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_account_transactions
    ADD CONSTRAINT supplier_account_transactions_recorded_by_fkey FOREIGN KEY (recorded_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7599 (class 2606 OID 35326)
-- Name: supplier_account_transactions supplier_account_transactions_supplier_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_account_transactions
    ADD CONSTRAINT supplier_account_transactions_supplier_id_fkey FOREIGN KEY (supplier_id) REFERENCES finance.suppliers(supplier_id);


--
-- TOC entry 7600 (class 2606 OID 35331)
-- Name: supplier_account_transactions supplier_account_transactions_supplier_invoice_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_account_transactions
    ADD CONSTRAINT supplier_account_transactions_supplier_invoice_id_fkey FOREIGN KEY (supplier_invoice_id) REFERENCES finance.supplier_invoices(supplier_invoice_id);


--
-- TOC entry 7601 (class 2606 OID 35336)
-- Name: supplier_account_transactions supplier_account_transactions_supplier_payment_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_account_transactions
    ADD CONSTRAINT supplier_account_transactions_supplier_payment_id_fkey FOREIGN KEY (supplier_payment_id) REFERENCES finance.supplier_payments(supplier_payment_id);


--
-- TOC entry 7636 (class 2606 OID 35734)
-- Name: supplier_branch_contacts supplier_branch_contacts_supplier_branch_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_branch_contacts
    ADD CONSTRAINT supplier_branch_contacts_supplier_branch_id_fkey FOREIGN KEY (supplier_branch_id) REFERENCES finance.supplier_branches(supplier_branch_id);


--
-- TOC entry 7635 (class 2606 OID 35716)
-- Name: supplier_branches supplier_branches_supplier_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_branches
    ADD CONSTRAINT supplier_branches_supplier_id_fkey FOREIGN KEY (supplier_id) REFERENCES finance.suppliers(supplier_id);


--
-- TOC entry 7625 (class 2606 OID 35627)
-- Name: supplier_communications supplier_communications_recorded_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_communications
    ADD CONSTRAINT supplier_communications_recorded_by_fkey FOREIGN KEY (recorded_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7626 (class 2606 OID 35622)
-- Name: supplier_communications supplier_communications_related_contract_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_communications
    ADD CONSTRAINT supplier_communications_related_contract_id_fkey FOREIGN KEY (related_contract_id) REFERENCES finance.supplier_contracts(contract_id);


--
-- TOC entry 7627 (class 2606 OID 35617)
-- Name: supplier_communications supplier_communications_related_purchase_order_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_communications
    ADD CONSTRAINT supplier_communications_related_purchase_order_id_fkey FOREIGN KEY (related_purchase_order_id) REFERENCES finance.purchase_orders(purchase_order_id);


--
-- TOC entry 7628 (class 2606 OID 35612)
-- Name: supplier_communications supplier_communications_supplier_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_communications
    ADD CONSTRAINT supplier_communications_supplier_id_fkey FOREIGN KEY (supplier_id) REFERENCES finance.suppliers(supplier_id);


--
-- TOC entry 7535 (class 2606 OID 34714)
-- Name: supplier_contacts supplier_contacts_supplier_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_contacts
    ADD CONSTRAINT supplier_contacts_supplier_id_fkey FOREIGN KEY (supplier_id) REFERENCES finance.suppliers(supplier_id);


--
-- TOC entry 7618 (class 2606 OID 35529)
-- Name: supplier_contract_items supplier_contract_items_contract_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_contract_items
    ADD CONSTRAINT supplier_contract_items_contract_id_fkey FOREIGN KEY (contract_id) REFERENCES finance.supplier_contracts(contract_id);


--
-- TOC entry 7619 (class 2606 OID 35549)
-- Name: supplier_contract_renewals supplier_contract_renewals_contract_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_contract_renewals
    ADD CONSTRAINT supplier_contract_renewals_contract_id_fkey FOREIGN KEY (contract_id) REFERENCES finance.supplier_contracts(contract_id);


--
-- TOC entry 7620 (class 2606 OID 35554)
-- Name: supplier_contract_renewals supplier_contract_renewals_requested_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_contract_renewals
    ADD CONSTRAINT supplier_contract_renewals_requested_by_fkey FOREIGN KEY (requested_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7621 (class 2606 OID 35559)
-- Name: supplier_contract_renewals supplier_contract_renewals_reviewed_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_contract_renewals
    ADD CONSTRAINT supplier_contract_renewals_reviewed_by_fkey FOREIGN KEY (reviewed_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7614 (class 2606 OID 35509)
-- Name: supplier_contracts supplier_contracts_approved_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_contracts
    ADD CONSTRAINT supplier_contracts_approved_by_fkey FOREIGN KEY (approved_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7615 (class 2606 OID 35499)
-- Name: supplier_contracts supplier_contracts_currency_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_contracts
    ADD CONSTRAINT supplier_contracts_currency_id_fkey FOREIGN KEY (currency_id) REFERENCES finance.currencies(currency_id);


--
-- TOC entry 7616 (class 2606 OID 35504)
-- Name: supplier_contracts supplier_contracts_prepared_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_contracts
    ADD CONSTRAINT supplier_contracts_prepared_by_fkey FOREIGN KEY (prepared_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7617 (class 2606 OID 35494)
-- Name: supplier_contracts supplier_contracts_supplier_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_contracts
    ADD CONSTRAINT supplier_contracts_supplier_id_fkey FOREIGN KEY (supplier_id) REFERENCES finance.suppliers(supplier_id);


--
-- TOC entry 7609 (class 2606 OID 35458)
-- Name: supplier_corrective_actions supplier_corrective_actions_related_grn_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_corrective_actions
    ADD CONSTRAINT supplier_corrective_actions_related_grn_id_fkey FOREIGN KEY (related_grn_id) REFERENCES finance.goods_received_notes(grn_id);


--
-- TOC entry 7610 (class 2606 OID 35463)
-- Name: supplier_corrective_actions supplier_corrective_actions_related_inspection_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_corrective_actions
    ADD CONSTRAINT supplier_corrective_actions_related_inspection_id_fkey FOREIGN KEY (related_inspection_id) REFERENCES finance.supplier_delivery_inspections(inspection_id);


--
-- TOC entry 7611 (class 2606 OID 35473)
-- Name: supplier_corrective_actions supplier_corrective_actions_resolved_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_corrective_actions
    ADD CONSTRAINT supplier_corrective_actions_resolved_by_fkey FOREIGN KEY (resolved_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7612 (class 2606 OID 35468)
-- Name: supplier_corrective_actions supplier_corrective_actions_responsible_employee_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_corrective_actions
    ADD CONSTRAINT supplier_corrective_actions_responsible_employee_id_fkey FOREIGN KEY (responsible_employee_id) REFERENCES core.employees(employee_id);


--
-- TOC entry 7613 (class 2606 OID 35453)
-- Name: supplier_corrective_actions supplier_corrective_actions_supplier_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_corrective_actions
    ADD CONSTRAINT supplier_corrective_actions_supplier_id_fkey FOREIGN KEY (supplier_id) REFERENCES finance.suppliers(supplier_id);


--
-- TOC entry 7594 (class 2606 OID 35300)
-- Name: supplier_credit_note_items supplier_credit_note_items_credit_note_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_credit_note_items
    ADD CONSTRAINT supplier_credit_note_items_credit_note_id_fkey FOREIGN KEY (credit_note_id) REFERENCES finance.supplier_credit_notes(credit_note_id);


--
-- TOC entry 7595 (class 2606 OID 35305)
-- Name: supplier_credit_note_items supplier_credit_note_items_purchase_order_item_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_credit_note_items
    ADD CONSTRAINT supplier_credit_note_items_purchase_order_item_id_fkey FOREIGN KEY (purchase_order_item_id) REFERENCES finance.purchase_order_items(purchase_order_item_id);


--
-- TOC entry 7589 (class 2606 OID 35278)
-- Name: supplier_credit_notes supplier_credit_notes_approved_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_credit_notes
    ADD CONSTRAINT supplier_credit_notes_approved_by_fkey FOREIGN KEY (approved_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7590 (class 2606 OID 35268)
-- Name: supplier_credit_notes supplier_credit_notes_currency_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_credit_notes
    ADD CONSTRAINT supplier_credit_notes_currency_id_fkey FOREIGN KEY (currency_id) REFERENCES finance.currencies(currency_id);


--
-- TOC entry 7591 (class 2606 OID 35273)
-- Name: supplier_credit_notes supplier_credit_notes_prepared_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_credit_notes
    ADD CONSTRAINT supplier_credit_notes_prepared_by_fkey FOREIGN KEY (prepared_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7592 (class 2606 OID 35258)
-- Name: supplier_credit_notes supplier_credit_notes_supplier_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_credit_notes
    ADD CONSTRAINT supplier_credit_notes_supplier_id_fkey FOREIGN KEY (supplier_id) REFERENCES finance.suppliers(supplier_id);


--
-- TOC entry 7593 (class 2606 OID 35263)
-- Name: supplier_credit_notes supplier_credit_notes_supplier_invoice_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_credit_notes
    ADD CONSTRAINT supplier_credit_notes_supplier_invoice_id_fkey FOREIGN KEY (supplier_invoice_id) REFERENCES finance.supplier_invoices(supplier_invoice_id);


--
-- TOC entry 7568 (class 2606 OID 35054)
-- Name: supplier_delivery_inspections supplier_delivery_inspections_grn_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_delivery_inspections
    ADD CONSTRAINT supplier_delivery_inspections_grn_id_fkey FOREIGN KEY (grn_id) REFERENCES finance.goods_received_notes(grn_id);


--
-- TOC entry 7569 (class 2606 OID 35059)
-- Name: supplier_delivery_inspections supplier_delivery_inspections_grn_item_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_delivery_inspections
    ADD CONSTRAINT supplier_delivery_inspections_grn_item_id_fkey FOREIGN KEY (grn_item_id) REFERENCES finance.goods_received_note_items(grn_item_id);


--
-- TOC entry 7570 (class 2606 OID 35064)
-- Name: supplier_delivery_inspections supplier_delivery_inspections_inspected_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_delivery_inspections
    ADD CONSTRAINT supplier_delivery_inspections_inspected_by_fkey FOREIGN KEY (inspected_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7637 (class 2606 OID 35762)
-- Name: supplier_delivery_schedules supplier_delivery_schedules_purchase_order_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_delivery_schedules
    ADD CONSTRAINT supplier_delivery_schedules_purchase_order_id_fkey FOREIGN KEY (purchase_order_id) REFERENCES finance.purchase_orders(purchase_order_id);


--
-- TOC entry 7638 (class 2606 OID 35767)
-- Name: supplier_delivery_schedules supplier_delivery_schedules_recorded_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_delivery_schedules
    ADD CONSTRAINT supplier_delivery_schedules_recorded_by_fkey FOREIGN KEY (recorded_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7639 (class 2606 OID 35757)
-- Name: supplier_delivery_schedules supplier_delivery_schedules_supplier_branch_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_delivery_schedules
    ADD CONSTRAINT supplier_delivery_schedules_supplier_branch_id_fkey FOREIGN KEY (supplier_branch_id) REFERENCES finance.supplier_branches(supplier_branch_id);


--
-- TOC entry 7640 (class 2606 OID 35752)
-- Name: supplier_delivery_schedules supplier_delivery_schedules_supplier_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_delivery_schedules
    ADD CONSTRAINT supplier_delivery_schedules_supplier_id_fkey FOREIGN KEY (supplier_id) REFERENCES finance.suppliers(supplier_id);


--
-- TOC entry 7571 (class 2606 OID 35089)
-- Name: supplier_delivery_shortages supplier_delivery_shortages_grn_item_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_delivery_shortages
    ADD CONSTRAINT supplier_delivery_shortages_grn_item_id_fkey FOREIGN KEY (grn_item_id) REFERENCES finance.goods_received_note_items(grn_item_id);


--
-- TOC entry 7572 (class 2606 OID 35084)
-- Name: supplier_delivery_shortages supplier_delivery_shortages_purchase_order_item_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_delivery_shortages
    ADD CONSTRAINT supplier_delivery_shortages_purchase_order_item_id_fkey FOREIGN KEY (purchase_order_item_id) REFERENCES finance.purchase_order_items(purchase_order_item_id);


--
-- TOC entry 7573 (class 2606 OID 35094)
-- Name: supplier_delivery_shortages supplier_delivery_shortages_reported_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_delivery_shortages
    ADD CONSTRAINT supplier_delivery_shortages_reported_by_fkey FOREIGN KEY (reported_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7622 (class 2606 OID 35578)
-- Name: supplier_documents supplier_documents_supplier_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_documents
    ADD CONSTRAINT supplier_documents_supplier_id_fkey FOREIGN KEY (supplier_id) REFERENCES finance.suppliers(supplier_id);


--
-- TOC entry 7623 (class 2606 OID 35588)
-- Name: supplier_documents supplier_documents_uploaded_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_documents
    ADD CONSTRAINT supplier_documents_uploaded_by_fkey FOREIGN KEY (uploaded_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7624 (class 2606 OID 35583)
-- Name: supplier_documents supplier_documents_verified_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_documents
    ADD CONSTRAINT supplier_documents_verified_by_fkey FOREIGN KEY (verified_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7536 (class 2606 OID 34736)
-- Name: supplier_evaluations supplier_evaluations_evaluated_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_evaluations
    ADD CONSTRAINT supplier_evaluations_evaluated_by_fkey FOREIGN KEY (evaluated_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7537 (class 2606 OID 34731)
-- Name: supplier_evaluations supplier_evaluations_supplier_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_evaluations
    ADD CONSTRAINT supplier_evaluations_supplier_id_fkey FOREIGN KEY (supplier_id) REFERENCES finance.suppliers(supplier_id);


--
-- TOC entry 7578 (class 2606 OID 35153)
-- Name: supplier_invoice_items supplier_invoice_items_purchase_order_item_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_invoice_items
    ADD CONSTRAINT supplier_invoice_items_purchase_order_item_id_fkey FOREIGN KEY (purchase_order_item_id) REFERENCES finance.purchase_order_items(purchase_order_item_id);


--
-- TOC entry 7579 (class 2606 OID 35148)
-- Name: supplier_invoice_items supplier_invoice_items_supplier_invoice_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_invoice_items
    ADD CONSTRAINT supplier_invoice_items_supplier_invoice_id_fkey FOREIGN KEY (supplier_invoice_id) REFERENCES finance.supplier_invoices(supplier_invoice_id);


--
-- TOC entry 7574 (class 2606 OID 35126)
-- Name: supplier_invoices supplier_invoices_currency_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_invoices
    ADD CONSTRAINT supplier_invoices_currency_id_fkey FOREIGN KEY (currency_id) REFERENCES finance.currencies(currency_id);


--
-- TOC entry 7575 (class 2606 OID 35121)
-- Name: supplier_invoices supplier_invoices_purchase_order_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_invoices
    ADD CONSTRAINT supplier_invoices_purchase_order_id_fkey FOREIGN KEY (purchase_order_id) REFERENCES finance.purchase_orders(purchase_order_id);


--
-- TOC entry 7576 (class 2606 OID 35116)
-- Name: supplier_invoices supplier_invoices_supplier_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_invoices
    ADD CONSTRAINT supplier_invoices_supplier_id_fkey FOREIGN KEY (supplier_id) REFERENCES finance.suppliers(supplier_id);


--
-- TOC entry 7577 (class 2606 OID 35131)
-- Name: supplier_invoices supplier_invoices_verified_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_invoices
    ADD CONSTRAINT supplier_invoices_verified_by_fkey FOREIGN KEY (verified_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7585 (class 2606 OID 35214)
-- Name: supplier_payment_approvals supplier_payment_approvals_action_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_payment_approvals
    ADD CONSTRAINT supplier_payment_approvals_action_by_fkey FOREIGN KEY (action_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7586 (class 2606 OID 35209)
-- Name: supplier_payment_approvals supplier_payment_approvals_supplier_payment_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_payment_approvals
    ADD CONSTRAINT supplier_payment_approvals_supplier_payment_id_fkey FOREIGN KEY (supplier_payment_id) REFERENCES finance.supplier_payments(supplier_payment_id);


--
-- TOC entry 7587 (class 2606 OID 35230)
-- Name: supplier_payment_evidence supplier_payment_evidence_supplier_payment_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_payment_evidence
    ADD CONSTRAINT supplier_payment_evidence_supplier_payment_id_fkey FOREIGN KEY (supplier_payment_id) REFERENCES finance.supplier_payments(supplier_payment_id);


--
-- TOC entry 7588 (class 2606 OID 35235)
-- Name: supplier_payment_evidence supplier_payment_evidence_uploaded_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_payment_evidence
    ADD CONSTRAINT supplier_payment_evidence_uploaded_by_fkey FOREIGN KEY (uploaded_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7807 (class 2606 OID 37567)
-- Name: supplier_payment_reversal_approvals supplier_payment_reversal_approvals_action_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_payment_reversal_approvals
    ADD CONSTRAINT supplier_payment_reversal_approvals_action_by_fkey FOREIGN KEY (action_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7808 (class 2606 OID 37562)
-- Name: supplier_payment_reversal_approvals supplier_payment_reversal_approvals_reversal_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_payment_reversal_approvals
    ADD CONSTRAINT supplier_payment_reversal_approvals_reversal_id_fkey FOREIGN KEY (reversal_id) REFERENCES finance.supplier_payment_reversals(reversal_id);


--
-- TOC entry 7805 (class 2606 OID 37539)
-- Name: supplier_payment_reversals supplier_payment_reversals_recorded_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_payment_reversals
    ADD CONSTRAINT supplier_payment_reversals_recorded_by_fkey FOREIGN KEY (recorded_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7806 (class 2606 OID 37534)
-- Name: supplier_payment_reversals supplier_payment_reversals_supplier_payment_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_payment_reversals
    ADD CONSTRAINT supplier_payment_reversals_supplier_payment_id_fkey FOREIGN KEY (supplier_payment_id) REFERENCES finance.supplier_payments(supplier_payment_id);


--
-- TOC entry 7580 (class 2606 OID 35194)
-- Name: supplier_payments supplier_payments_approved_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_payments
    ADD CONSTRAINT supplier_payments_approved_by_fkey FOREIGN KEY (approved_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7581 (class 2606 OID 35184)
-- Name: supplier_payments supplier_payments_currency_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_payments
    ADD CONSTRAINT supplier_payments_currency_id_fkey FOREIGN KEY (currency_id) REFERENCES finance.currencies(currency_id);


--
-- TOC entry 7582 (class 2606 OID 35189)
-- Name: supplier_payments supplier_payments_prepared_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_payments
    ADD CONSTRAINT supplier_payments_prepared_by_fkey FOREIGN KEY (prepared_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7583 (class 2606 OID 35179)
-- Name: supplier_payments supplier_payments_supplier_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_payments
    ADD CONSTRAINT supplier_payments_supplier_id_fkey FOREIGN KEY (supplier_id) REFERENCES finance.suppliers(supplier_id);


--
-- TOC entry 7584 (class 2606 OID 35174)
-- Name: supplier_payments supplier_payments_supplier_invoice_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_payments
    ADD CONSTRAINT supplier_payments_supplier_invoice_id_fkey FOREIGN KEY (supplier_invoice_id) REFERENCES finance.supplier_invoices(supplier_invoice_id);


--
-- TOC entry 7607 (class 2606 OID 35430)
-- Name: supplier_performance_reviews supplier_performance_reviews_reviewed_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_performance_reviews
    ADD CONSTRAINT supplier_performance_reviews_reviewed_by_fkey FOREIGN KEY (reviewed_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7608 (class 2606 OID 35425)
-- Name: supplier_performance_reviews supplier_performance_reviews_supplier_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_performance_reviews
    ADD CONSTRAINT supplier_performance_reviews_supplier_id_fkey FOREIGN KEY (supplier_id) REFERENCES finance.suppliers(supplier_id);


--
-- TOC entry 7546 (class 2606 OID 34848)
-- Name: supplier_quotation_items supplier_quotation_items_purchase_request_item_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_quotation_items
    ADD CONSTRAINT supplier_quotation_items_purchase_request_item_id_fkey FOREIGN KEY (purchase_request_item_id) REFERENCES finance.purchase_request_items(purchase_request_item_id);


--
-- TOC entry 7547 (class 2606 OID 34843)
-- Name: supplier_quotation_items supplier_quotation_items_quotation_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_quotation_items
    ADD CONSTRAINT supplier_quotation_items_quotation_id_fkey FOREIGN KEY (quotation_id) REFERENCES finance.supplier_quotations(quotation_id);


--
-- TOC entry 7542 (class 2606 OID 34818)
-- Name: supplier_quotations supplier_quotations_currency_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_quotations
    ADD CONSTRAINT supplier_quotations_currency_id_fkey FOREIGN KEY (currency_id) REFERENCES finance.currencies(currency_id);


--
-- TOC entry 7543 (class 2606 OID 34808)
-- Name: supplier_quotations supplier_quotations_purchase_request_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_quotations
    ADD CONSTRAINT supplier_quotations_purchase_request_id_fkey FOREIGN KEY (purchase_request_id) REFERENCES finance.purchase_requests(purchase_request_id);


--
-- TOC entry 7544 (class 2606 OID 34823)
-- Name: supplier_quotations supplier_quotations_received_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_quotations
    ADD CONSTRAINT supplier_quotations_received_by_fkey FOREIGN KEY (received_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7545 (class 2606 OID 34813)
-- Name: supplier_quotations supplier_quotations_supplier_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_quotations
    ADD CONSTRAINT supplier_quotations_supplier_id_fkey FOREIGN KEY (supplier_id) REFERENCES finance.suppliers(supplier_id);


--
-- TOC entry 7605 (class 2606 OID 35400)
-- Name: supplier_reconciliation_discrepancies supplier_reconciliation_discrepancies_reconciliation_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_reconciliation_discrepancies
    ADD CONSTRAINT supplier_reconciliation_discrepancies_reconciliation_id_fkey FOREIGN KEY (reconciliation_id) REFERENCES finance.supplier_account_reconciliations(reconciliation_id);


--
-- TOC entry 7606 (class 2606 OID 35405)
-- Name: supplier_reconciliation_discrepancies supplier_reconciliation_discrepancies_resolved_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_reconciliation_discrepancies
    ADD CONSTRAINT supplier_reconciliation_discrepancies_resolved_by_fkey FOREIGN KEY (resolved_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7631 (class 2606 OID 35689)
-- Name: supplier_restrictions supplier_restrictions_approved_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_restrictions
    ADD CONSTRAINT supplier_restrictions_approved_by_fkey FOREIGN KEY (approved_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7632 (class 2606 OID 35694)
-- Name: supplier_restrictions supplier_restrictions_reinstated_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_restrictions
    ADD CONSTRAINT supplier_restrictions_reinstated_by_fkey FOREIGN KEY (reinstated_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7633 (class 2606 OID 35684)
-- Name: supplier_restrictions supplier_restrictions_requested_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_restrictions
    ADD CONSTRAINT supplier_restrictions_requested_by_fkey FOREIGN KEY (requested_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7634 (class 2606 OID 35679)
-- Name: supplier_restrictions supplier_restrictions_supplier_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_restrictions
    ADD CONSTRAINT supplier_restrictions_supplier_id_fkey FOREIGN KEY (supplier_id) REFERENCES finance.suppliers(supplier_id);


--
-- TOC entry 7629 (class 2606 OID 35657)
-- Name: supplier_risk_assessments supplier_risk_assessments_assessed_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_risk_assessments
    ADD CONSTRAINT supplier_risk_assessments_assessed_by_fkey FOREIGN KEY (assessed_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7630 (class 2606 OID 35652)
-- Name: supplier_risk_assessments supplier_risk_assessments_supplier_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_risk_assessments
    ADD CONSTRAINT supplier_risk_assessments_supplier_id_fkey FOREIGN KEY (supplier_id) REFERENCES finance.suppliers(supplier_id);


--
-- TOC entry 7548 (class 2606 OID 34869)
-- Name: supplier_selections supplier_selections_purchase_request_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_selections
    ADD CONSTRAINT supplier_selections_purchase_request_id_fkey FOREIGN KEY (purchase_request_id) REFERENCES finance.purchase_requests(purchase_request_id);


--
-- TOC entry 7549 (class 2606 OID 34874)
-- Name: supplier_selections supplier_selections_quotation_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_selections
    ADD CONSTRAINT supplier_selections_quotation_id_fkey FOREIGN KEY (quotation_id) REFERENCES finance.supplier_quotations(quotation_id);


--
-- TOC entry 7550 (class 2606 OID 34889)
-- Name: supplier_selections supplier_selections_reviewed_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_selections
    ADD CONSTRAINT supplier_selections_reviewed_by_fkey FOREIGN KEY (reviewed_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7551 (class 2606 OID 34884)
-- Name: supplier_selections supplier_selections_selected_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_selections
    ADD CONSTRAINT supplier_selections_selected_by_fkey FOREIGN KEY (selected_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7552 (class 2606 OID 34879)
-- Name: supplier_selections supplier_selections_supplier_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_selections
    ADD CONSTRAINT supplier_selections_supplier_id_fkey FOREIGN KEY (supplier_id) REFERENCES finance.suppliers(supplier_id);


--
-- TOC entry 7533 (class 2606 OID 34698)
-- Name: suppliers suppliers_created_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.suppliers
    ADD CONSTRAINT suppliers_created_by_fkey FOREIGN KEY (created_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7534 (class 2606 OID 34693)
-- Name: suppliers suppliers_currency_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.suppliers
    ADD CONSTRAINT suppliers_currency_id_fkey FOREIGN KEY (currency_id) REFERENCES finance.currencies(currency_id);


--
-- TOC entry 7352 (class 2606 OID 32856)
-- Name: employee_attendance employee_attendance_employee_id_fkey; Type: FK CONSTRAINT; Schema: hr; Owner: postgres
--

ALTER TABLE ONLY hr.employee_attendance
    ADD CONSTRAINT employee_attendance_employee_id_fkey FOREIGN KEY (employee_id) REFERENCES core.employees(employee_id);


--
-- TOC entry 7353 (class 2606 OID 32861)
-- Name: employee_attendance employee_attendance_recorded_by_fkey; Type: FK CONSTRAINT; Schema: hr; Owner: postgres
--

ALTER TABLE ONLY hr.employee_attendance
    ADD CONSTRAINT employee_attendance_recorded_by_fkey FOREIGN KEY (recorded_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7354 (class 2606 OID 32885)
-- Name: employee_leave_requests employee_leave_requests_approved_by_fkey; Type: FK CONSTRAINT; Schema: hr; Owner: postgres
--

ALTER TABLE ONLY hr.employee_leave_requests
    ADD CONSTRAINT employee_leave_requests_approved_by_fkey FOREIGN KEY (approved_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7355 (class 2606 OID 32880)
-- Name: employee_leave_requests employee_leave_requests_employee_id_fkey; Type: FK CONSTRAINT; Schema: hr; Owner: postgres
--

ALTER TABLE ONLY hr.employee_leave_requests
    ADD CONSTRAINT employee_leave_requests_employee_id_fkey FOREIGN KEY (employee_id) REFERENCES core.employees(employee_id);


--
-- TOC entry 7356 (class 2606 OID 32916)
-- Name: employee_payroll employee_payroll_approved_by_fkey; Type: FK CONSTRAINT; Schema: hr; Owner: postgres
--

ALTER TABLE ONLY hr.employee_payroll
    ADD CONSTRAINT employee_payroll_approved_by_fkey FOREIGN KEY (approved_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7357 (class 2606 OID 32906)
-- Name: employee_payroll employee_payroll_employee_id_fkey; Type: FK CONSTRAINT; Schema: hr; Owner: postgres
--

ALTER TABLE ONLY hr.employee_payroll
    ADD CONSTRAINT employee_payroll_employee_id_fkey FOREIGN KEY (employee_id) REFERENCES core.employees(employee_id);


--
-- TOC entry 7358 (class 2606 OID 32911)
-- Name: employee_payroll employee_payroll_prepared_by_fkey; Type: FK CONSTRAINT; Schema: hr; Owner: postgres
--

ALTER TABLE ONLY hr.employee_payroll
    ADD CONSTRAINT employee_payroll_prepared_by_fkey FOREIGN KEY (prepared_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7359 (class 2606 OID 32934)
-- Name: salary_payments salary_payments_payroll_id_fkey; Type: FK CONSTRAINT; Schema: hr; Owner: postgres
--

ALTER TABLE ONLY hr.salary_payments
    ADD CONSTRAINT salary_payments_payroll_id_fkey FOREIGN KEY (payroll_id) REFERENCES hr.employee_payroll(payroll_id);


--
-- TOC entry 7360 (class 2606 OID 32939)
-- Name: salary_payments salary_payments_recorded_by_fkey; Type: FK CONSTRAINT; Schema: hr; Owner: postgres
--

ALTER TABLE ONLY hr.salary_payments
    ADD CONSTRAINT salary_payments_recorded_by_fkey FOREIGN KEY (recorded_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7668 (class 2606 OID 36097)
-- Name: batch_storage batch_storage_batch_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.batch_storage
    ADD CONSTRAINT batch_storage_batch_id_fkey FOREIGN KEY (batch_id) REFERENCES inventory.stock_batches(batch_id);


--
-- TOC entry 7669 (class 2606 OID 36102)
-- Name: batch_storage batch_storage_storage_location_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.batch_storage
    ADD CONSTRAINT batch_storage_storage_location_id_fkey FOREIGN KEY (storage_location_id) REFERENCES inventory.storage_locations(storage_location_id);


--
-- TOC entry 7755 (class 2606 OID 36865)
-- Name: cycle_count_schedules cycle_count_schedules_assigned_to_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.cycle_count_schedules
    ADD CONSTRAINT cycle_count_schedules_assigned_to_fkey FOREIGN KEY (assigned_to) REFERENCES core.employees(employee_id);


--
-- TOC entry 7756 (class 2606 OID 36855)
-- Name: cycle_count_schedules cycle_count_schedules_item_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.cycle_count_schedules
    ADD CONSTRAINT cycle_count_schedules_item_id_fkey FOREIGN KEY (item_id) REFERENCES inventory.items(item_id);


--
-- TOC entry 7757 (class 2606 OID 36860)
-- Name: cycle_count_schedules cycle_count_schedules_storage_location_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.cycle_count_schedules
    ADD CONSTRAINT cycle_count_schedules_storage_location_id_fkey FOREIGN KEY (storage_location_id) REFERENCES inventory.storage_locations(storage_location_id);


--
-- TOC entry 7712 (class 2606 OID 36495)
-- Name: expired_stock expired_stock_approved_by_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.expired_stock
    ADD CONSTRAINT expired_stock_approved_by_fkey FOREIGN KEY (approved_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7713 (class 2606 OID 36470)
-- Name: expired_stock expired_stock_batch_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.expired_stock
    ADD CONSTRAINT expired_stock_batch_id_fkey FOREIGN KEY (batch_id) REFERENCES inventory.stock_batches(batch_id);


--
-- TOC entry 7714 (class 2606 OID 36485)
-- Name: expired_stock expired_stock_identified_by_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.expired_stock
    ADD CONSTRAINT expired_stock_identified_by_fkey FOREIGN KEY (identified_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7715 (class 2606 OID 36475)
-- Name: expired_stock expired_stock_item_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.expired_stock
    ADD CONSTRAINT expired_stock_item_id_fkey FOREIGN KEY (item_id) REFERENCES inventory.items(item_id);


--
-- TOC entry 7716 (class 2606 OID 36480)
-- Name: expired_stock expired_stock_storage_location_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.expired_stock
    ADD CONSTRAINT expired_stock_storage_location_id_fkey FOREIGN KEY (storage_location_id) REFERENCES inventory.storage_locations(storage_location_id);


--
-- TOC entry 7717 (class 2606 OID 36490)
-- Name: expired_stock expired_stock_verified_by_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.expired_stock
    ADD CONSTRAINT expired_stock_verified_by_fkey FOREIGN KEY (verified_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7744 (class 2606 OID 36762)
-- Name: expiry_monitoring expiry_monitoring_acknowledged_by_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.expiry_monitoring
    ADD CONSTRAINT expiry_monitoring_acknowledged_by_fkey FOREIGN KEY (acknowledged_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7745 (class 2606 OID 36752)
-- Name: expiry_monitoring expiry_monitoring_batch_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.expiry_monitoring
    ADD CONSTRAINT expiry_monitoring_batch_id_fkey FOREIGN KEY (batch_id) REFERENCES inventory.stock_batches(batch_id);


--
-- TOC entry 7746 (class 2606 OID 36757)
-- Name: expiry_monitoring expiry_monitoring_item_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.expiry_monitoring
    ADD CONSTRAINT expiry_monitoring_item_id_fkey FOREIGN KEY (item_id) REFERENCES inventory.items(item_id);


--
-- TOC entry 7789 (class 2606 OID 37213)
-- Name: meal_inventory_mappings fk_meal_inventory_mapping_item; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.meal_inventory_mappings
    ADD CONSTRAINT fk_meal_inventory_mapping_item FOREIGN KEY (item_id) REFERENCES inventory.items(item_id);


--
-- TOC entry 7790 (class 2606 OID 37208)
-- Name: meal_inventory_mappings fk_meal_inventory_mapping_meal; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.meal_inventory_mappings
    ADD CONSTRAINT fk_meal_inventory_mapping_meal FOREIGN KEY (meal_id) REFERENCES sales.meals(meal_id);


--
-- TOC entry 7796 (class 2606 OID 37382)
-- Name: quality_releases fk_quality_release_approval; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.quality_releases
    ADD CONSTRAINT fk_quality_release_approval FOREIGN KEY (inventory_approval_id) REFERENCES inventory.inventory_approvals(inventory_approval_id);


--
-- TOC entry 7797 (class 2606 OID 37367)
-- Name: quality_releases fk_quality_release_destination_location; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.quality_releases
    ADD CONSTRAINT fk_quality_release_destination_location FOREIGN KEY (destination_location_id) REFERENCES inventory.storage_locations(storage_location_id);


--
-- TOC entry 7798 (class 2606 OID 37377)
-- Name: quality_releases fk_quality_release_executed_by; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.quality_releases
    ADD CONSTRAINT fk_quality_release_executed_by FOREIGN KEY (executed_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7799 (class 2606 OID 37352)
-- Name: quality_releases fk_quality_release_inspection; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.quality_releases
    ADD CONSTRAINT fk_quality_release_inspection FOREIGN KEY (inspection_id) REFERENCES production.quality_inspections(inspection_id);


--
-- TOC entry 7800 (class 2606 OID 37347)
-- Name: quality_releases fk_quality_release_production_batch; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.quality_releases
    ADD CONSTRAINT fk_quality_release_production_batch FOREIGN KEY (production_batch_id) REFERENCES production.production_batches(production_batch_id);


--
-- TOC entry 7801 (class 2606 OID 37362)
-- Name: quality_releases fk_quality_release_source_location; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.quality_releases
    ADD CONSTRAINT fk_quality_release_source_location FOREIGN KEY (source_location_id) REFERENCES inventory.storage_locations(storage_location_id);


--
-- TOC entry 7802 (class 2606 OID 37357)
-- Name: quality_releases fk_quality_release_stock_batch; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.quality_releases
    ADD CONSTRAINT fk_quality_release_stock_batch FOREIGN KEY (stock_batch_id) REFERENCES inventory.stock_batches(batch_id);


--
-- TOC entry 7803 (class 2606 OID 37372)
-- Name: quality_releases fk_quality_release_submitted_by; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.quality_releases
    ADD CONSTRAINT fk_quality_release_submitted_by FOREIGN KEY (submitted_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7665 (class 2606 OID 37321)
-- Name: stock_batches fk_stock_batches_production_batch; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_batches
    ADD CONSTRAINT fk_stock_batches_production_batch FOREIGN KEY (production_batch_id) REFERENCES production.production_batches(production_batch_id);


--
-- TOC entry 7651 (class 2606 OID 37290)
-- Name: stock_movements fk_stock_movement_batch_item; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_movements
    ADD CONSTRAINT fk_stock_movement_batch_item FOREIGN KEY (batch_id, item_id) REFERENCES inventory.stock_batches(batch_id, item_id);


--
-- TOC entry 7659 (class 2606 OID 36020)
-- Name: goods_receipt_items goods_receipt_items_goods_receipt_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.goods_receipt_items
    ADD CONSTRAINT goods_receipt_items_goods_receipt_id_fkey FOREIGN KEY (goods_receipt_id) REFERENCES inventory.goods_receipts(goods_receipt_id);


--
-- TOC entry 7660 (class 2606 OID 36030)
-- Name: goods_receipt_items goods_receipt_items_item_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.goods_receipt_items
    ADD CONSTRAINT goods_receipt_items_item_id_fkey FOREIGN KEY (item_id) REFERENCES inventory.items(item_id);


--
-- TOC entry 7661 (class 2606 OID 36025)
-- Name: goods_receipt_items goods_receipt_items_purchase_order_item_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.goods_receipt_items
    ADD CONSTRAINT goods_receipt_items_purchase_order_item_id_fkey FOREIGN KEY (purchase_order_item_id) REFERENCES finance.purchase_order_items(purchase_order_item_id);


--
-- TOC entry 7662 (class 2606 OID 36035)
-- Name: goods_receipt_items goods_receipt_items_unit_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.goods_receipt_items
    ADD CONSTRAINT goods_receipt_items_unit_id_fkey FOREIGN KEY (unit_id) REFERENCES inventory.units_of_measure(unit_id);


--
-- TOC entry 7656 (class 2606 OID 35991)
-- Name: goods_receipts goods_receipts_purchase_order_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.goods_receipts
    ADD CONSTRAINT goods_receipts_purchase_order_id_fkey FOREIGN KEY (purchase_order_id) REFERENCES finance.purchase_orders(purchase_order_id);


--
-- TOC entry 7657 (class 2606 OID 36001)
-- Name: goods_receipts goods_receipts_received_by_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.goods_receipts
    ADD CONSTRAINT goods_receipts_received_by_fkey FOREIGN KEY (received_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7658 (class 2606 OID 35996)
-- Name: goods_receipts goods_receipts_supplier_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.goods_receipts
    ADD CONSTRAINT goods_receipts_supplier_id_fkey FOREIGN KEY (supplier_id) REFERENCES finance.suppliers(supplier_id);


--
-- TOC entry 7731 (class 2606 OID 36628)
-- Name: inventory_approvals inventory_approvals_reviewed_by_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.inventory_approvals
    ADD CONSTRAINT inventory_approvals_reviewed_by_fkey FOREIGN KEY (reviewed_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7732 (class 2606 OID 36623)
-- Name: inventory_approvals inventory_approvals_submitted_by_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.inventory_approvals
    ADD CONSTRAINT inventory_approvals_submitted_by_fkey FOREIGN KEY (submitted_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7733 (class 2606 OID 36643)
-- Name: inventory_audit_logs inventory_audit_logs_changed_by_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.inventory_audit_logs
    ADD CONSTRAINT inventory_audit_logs_changed_by_fkey FOREIGN KEY (changed_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7730 (class 2606 OID 36603)
-- Name: inventory_documents inventory_documents_uploaded_by_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.inventory_documents
    ADD CONSTRAINT inventory_documents_uploaded_by_fkey FOREIGN KEY (uploaded_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7739 (class 2606 OID 36732)
-- Name: inventory_valuations inventory_valuations_approved_by_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.inventory_valuations
    ADD CONSTRAINT inventory_valuations_approved_by_fkey FOREIGN KEY (approved_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7740 (class 2606 OID 36722)
-- Name: inventory_valuations inventory_valuations_currency_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.inventory_valuations
    ADD CONSTRAINT inventory_valuations_currency_id_fkey FOREIGN KEY (currency_id) REFERENCES finance.currencies(currency_id);


--
-- TOC entry 7741 (class 2606 OID 36712)
-- Name: inventory_valuations inventory_valuations_item_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.inventory_valuations
    ADD CONSTRAINT inventory_valuations_item_id_fkey FOREIGN KEY (item_id) REFERENCES inventory.items(item_id);


--
-- TOC entry 7742 (class 2606 OID 36727)
-- Name: inventory_valuations inventory_valuations_prepared_by_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.inventory_valuations
    ADD CONSTRAINT inventory_valuations_prepared_by_fkey FOREIGN KEY (prepared_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7743 (class 2606 OID 36717)
-- Name: inventory_valuations inventory_valuations_storage_location_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.inventory_valuations
    ADD CONSTRAINT inventory_valuations_storage_location_id_fkey FOREIGN KEY (storage_location_id) REFERENCES inventory.storage_locations(storage_location_id);


--
-- TOC entry 7736 (class 2606 OID 36688)
-- Name: item_costs item_costs_currency_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.item_costs
    ADD CONSTRAINT item_costs_currency_id_fkey FOREIGN KEY (currency_id) REFERENCES finance.currencies(currency_id);


--
-- TOC entry 7737 (class 2606 OID 36683)
-- Name: item_costs item_costs_item_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.item_costs
    ADD CONSTRAINT item_costs_item_id_fkey FOREIGN KEY (item_id) REFERENCES inventory.items(item_id);


--
-- TOC entry 7738 (class 2606 OID 36693)
-- Name: item_costs item_costs_recorded_by_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.item_costs
    ADD CONSTRAINT item_costs_recorded_by_fkey FOREIGN KEY (recorded_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7734 (class 2606 OID 36663)
-- Name: item_reorder_settings item_reorder_settings_item_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.item_reorder_settings
    ADD CONSTRAINT item_reorder_settings_item_id_fkey FOREIGN KEY (item_id) REFERENCES inventory.items(item_id);


--
-- TOC entry 7735 (class 2606 OID 36668)
-- Name: item_reorder_settings item_reorder_settings_preferred_supplier_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.item_reorder_settings
    ADD CONSTRAINT item_reorder_settings_preferred_supplier_id_fkey FOREIGN KEY (preferred_supplier_id) REFERENCES finance.suppliers(supplier_id);


--
-- TOC entry 7645 (class 2606 OID 35871)
-- Name: item_unit_conversions item_unit_conversions_from_unit_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.item_unit_conversions
    ADD CONSTRAINT item_unit_conversions_from_unit_id_fkey FOREIGN KEY (from_unit_id) REFERENCES inventory.units_of_measure(unit_id);


--
-- TOC entry 7646 (class 2606 OID 35866)
-- Name: item_unit_conversions item_unit_conversions_item_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.item_unit_conversions
    ADD CONSTRAINT item_unit_conversions_item_id_fkey FOREIGN KEY (item_id) REFERENCES inventory.items(item_id);


--
-- TOC entry 7647 (class 2606 OID 35876)
-- Name: item_unit_conversions item_unit_conversions_to_unit_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.item_unit_conversions
    ADD CONSTRAINT item_unit_conversions_to_unit_id_fkey FOREIGN KEY (to_unit_id) REFERENCES inventory.units_of_measure(unit_id);


--
-- TOC entry 7643 (class 2606 OID 35842)
-- Name: items items_category_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.items
    ADD CONSTRAINT items_category_id_fkey FOREIGN KEY (category_id) REFERENCES inventory.item_categories(category_id);


--
-- TOC entry 7644 (class 2606 OID 35847)
-- Name: items items_stock_unit_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.items
    ADD CONSTRAINT items_stock_unit_id_fkey FOREIGN KEY (stock_unit_id) REFERENCES inventory.units_of_measure(unit_id);


--
-- TOC entry 7804 (class 2606 OID 37403)
-- Name: quality_releases quality_releases_stock_movement_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.quality_releases
    ADD CONSTRAINT quality_releases_stock_movement_id_fkey FOREIGN KEY (stock_movement_id) REFERENCES inventory.stock_movements(stock_movement_id);


--
-- TOC entry 7758 (class 2606 OID 36883)
-- Name: reorder_history reorder_history_item_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.reorder_history
    ADD CONSTRAINT reorder_history_item_id_fkey FOREIGN KEY (item_id) REFERENCES inventory.items(item_id);


--
-- TOC entry 7759 (class 2606 OID 36903)
-- Name: reorder_history reorder_history_recorded_by_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.reorder_history
    ADD CONSTRAINT reorder_history_recorded_by_fkey FOREIGN KEY (recorded_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7760 (class 2606 OID 36888)
-- Name: reorder_history reorder_history_reorder_setting_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.reorder_history
    ADD CONSTRAINT reorder_history_reorder_setting_id_fkey FOREIGN KEY (reorder_setting_id) REFERENCES inventory.item_reorder_settings(reorder_setting_id);


--
-- TOC entry 7761 (class 2606 OID 36898)
-- Name: reorder_history reorder_history_replenishment_request_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.reorder_history
    ADD CONSTRAINT reorder_history_replenishment_request_id_fkey FOREIGN KEY (replenishment_request_id) REFERENCES inventory.stock_replenishment_requests(replenishment_request_id);


--
-- TOC entry 7762 (class 2606 OID 36893)
-- Name: reorder_history reorder_history_stock_alert_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.reorder_history
    ADD CONSTRAINT reorder_history_stock_alert_id_fkey FOREIGN KEY (stock_alert_id) REFERENCES inventory.stock_alerts(stock_alert_id);


--
-- TOC entry 7686 (class 2606 OID 36271)
-- Name: stock_adjustments stock_adjustments_approved_by_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_adjustments
    ADD CONSTRAINT stock_adjustments_approved_by_fkey FOREIGN KEY (approved_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7687 (class 2606 OID 36261)
-- Name: stock_adjustments stock_adjustments_batch_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_adjustments
    ADD CONSTRAINT stock_adjustments_batch_id_fkey FOREIGN KEY (batch_id) REFERENCES inventory.stock_batches(batch_id);


--
-- TOC entry 7688 (class 2606 OID 36251)
-- Name: stock_adjustments stock_adjustments_item_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_adjustments
    ADD CONSTRAINT stock_adjustments_item_id_fkey FOREIGN KEY (item_id) REFERENCES inventory.items(item_id);


--
-- TOC entry 7689 (class 2606 OID 36266)
-- Name: stock_adjustments stock_adjustments_requested_by_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_adjustments
    ADD CONSTRAINT stock_adjustments_requested_by_fkey FOREIGN KEY (requested_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7690 (class 2606 OID 36256)
-- Name: stock_adjustments stock_adjustments_storage_location_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_adjustments
    ADD CONSTRAINT stock_adjustments_storage_location_id_fkey FOREIGN KEY (storage_location_id) REFERENCES inventory.storage_locations(storage_location_id);


--
-- TOC entry 7698 (class 2606 OID 36365)
-- Name: stock_alerts stock_alerts_acknowledged_by_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_alerts
    ADD CONSTRAINT stock_alerts_acknowledged_by_fkey FOREIGN KEY (acknowledged_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7699 (class 2606 OID 36355)
-- Name: stock_alerts stock_alerts_item_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_alerts
    ADD CONSTRAINT stock_alerts_item_id_fkey FOREIGN KEY (item_id) REFERENCES inventory.items(item_id);


--
-- TOC entry 7700 (class 2606 OID 36360)
-- Name: stock_alerts stock_alerts_storage_location_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_alerts
    ADD CONSTRAINT stock_alerts_storage_location_id_fkey FOREIGN KEY (storage_location_id) REFERENCES inventory.storage_locations(storage_location_id);


--
-- TOC entry 7649 (class 2606 OID 35931)
-- Name: stock_balances stock_balances_item_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_balances
    ADD CONSTRAINT stock_balances_item_id_fkey FOREIGN KEY (item_id) REFERENCES inventory.items(item_id);


--
-- TOC entry 7650 (class 2606 OID 35936)
-- Name: stock_balances stock_balances_storage_location_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_balances
    ADD CONSTRAINT stock_balances_storage_location_id_fkey FOREIGN KEY (storage_location_id) REFERENCES inventory.storage_locations(storage_location_id);


--
-- TOC entry 7666 (class 2606 OID 36082)
-- Name: stock_batches stock_batches_goods_receipt_item_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_batches
    ADD CONSTRAINT stock_batches_goods_receipt_item_id_fkey FOREIGN KEY (goods_receipt_item_id) REFERENCES inventory.goods_receipt_items(goods_receipt_item_id);


--
-- TOC entry 7667 (class 2606 OID 36077)
-- Name: stock_batches stock_batches_item_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_batches
    ADD CONSTRAINT stock_batches_item_id_fkey FOREIGN KEY (item_id) REFERENCES inventory.items(item_id);


--
-- TOC entry 7675 (class 2606 OID 36181)
-- Name: stock_issues stock_issues_issued_by_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_issues
    ADD CONSTRAINT stock_issues_issued_by_fkey FOREIGN KEY (issued_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7676 (class 2606 OID 36171)
-- Name: stock_issues stock_issues_item_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_issues
    ADD CONSTRAINT stock_issues_item_id_fkey FOREIGN KEY (item_id) REFERENCES inventory.items(item_id);


--
-- TOC entry 7677 (class 2606 OID 36161)
-- Name: stock_issues stock_issues_order_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_issues
    ADD CONSTRAINT stock_issues_order_id_fkey FOREIGN KEY (order_id) REFERENCES sales.customer_orders(order_id);


--
-- TOC entry 7678 (class 2606 OID 36186)
-- Name: stock_issues stock_issues_received_by_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_issues
    ADD CONSTRAINT stock_issues_received_by_fkey FOREIGN KEY (received_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7679 (class 2606 OID 36166)
-- Name: stock_issues stock_issues_reservation_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_issues
    ADD CONSTRAINT stock_issues_reservation_id_fkey FOREIGN KEY (reservation_id) REFERENCES inventory.stock_reservations(reservation_id);


--
-- TOC entry 7680 (class 2606 OID 36176)
-- Name: stock_issues stock_issues_storage_location_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_issues
    ADD CONSTRAINT stock_issues_storage_location_id_fkey FOREIGN KEY (storage_location_id) REFERENCES inventory.storage_locations(storage_location_id);


--
-- TOC entry 7763 (class 2606 OID 36930)
-- Name: stock_movement_approvals stock_movement_approvals_reviewed_by_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_movement_approvals
    ADD CONSTRAINT stock_movement_approvals_reviewed_by_fkey FOREIGN KEY (reviewed_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7764 (class 2606 OID 36920)
-- Name: stock_movement_approvals stock_movement_approvals_stock_movement_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_movement_approvals
    ADD CONSTRAINT stock_movement_approvals_stock_movement_id_fkey FOREIGN KEY (stock_movement_id) REFERENCES inventory.stock_movements(stock_movement_id);


--
-- TOC entry 7765 (class 2606 OID 36925)
-- Name: stock_movement_approvals stock_movement_approvals_submitted_by_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_movement_approvals
    ADD CONSTRAINT stock_movement_approvals_submitted_by_fkey FOREIGN KEY (submitted_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7652 (class 2606 OID 35960)
-- Name: stock_movements stock_movements_from_location_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_movements
    ADD CONSTRAINT stock_movements_from_location_id_fkey FOREIGN KEY (from_location_id) REFERENCES inventory.storage_locations(storage_location_id);


--
-- TOC entry 7653 (class 2606 OID 35955)
-- Name: stock_movements stock_movements_item_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_movements
    ADD CONSTRAINT stock_movements_item_id_fkey FOREIGN KEY (item_id) REFERENCES inventory.items(item_id);


--
-- TOC entry 7654 (class 2606 OID 35970)
-- Name: stock_movements stock_movements_recorded_by_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_movements
    ADD CONSTRAINT stock_movements_recorded_by_fkey FOREIGN KEY (recorded_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7655 (class 2606 OID 35965)
-- Name: stock_movements stock_movements_to_location_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_movements
    ADD CONSTRAINT stock_movements_to_location_id_fkey FOREIGN KEY (to_location_id) REFERENCES inventory.storage_locations(storage_location_id);


--
-- TOC entry 7663 (class 2606 OID 36053)
-- Name: stock_receipt_inspections stock_receipt_inspections_goods_receipt_item_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_receipt_inspections
    ADD CONSTRAINT stock_receipt_inspections_goods_receipt_item_id_fkey FOREIGN KEY (goods_receipt_item_id) REFERENCES inventory.goods_receipt_items(goods_receipt_item_id);


--
-- TOC entry 7664 (class 2606 OID 36058)
-- Name: stock_receipt_inspections stock_receipt_inspections_inspected_by_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_receipt_inspections
    ADD CONSTRAINT stock_receipt_inspections_inspected_by_fkey FOREIGN KEY (inspected_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7751 (class 2606 OID 36830)
-- Name: stock_reconciliation_items stock_reconciliation_items_item_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_reconciliation_items
    ADD CONSTRAINT stock_reconciliation_items_item_id_fkey FOREIGN KEY (item_id) REFERENCES inventory.items(item_id);


--
-- TOC entry 7752 (class 2606 OID 36820)
-- Name: stock_reconciliation_items stock_reconciliation_items_reconciliation_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_reconciliation_items
    ADD CONSTRAINT stock_reconciliation_items_reconciliation_id_fkey FOREIGN KEY (reconciliation_id) REFERENCES inventory.stock_reconciliations(reconciliation_id);


--
-- TOC entry 7753 (class 2606 OID 36835)
-- Name: stock_reconciliation_items stock_reconciliation_items_resolved_by_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_reconciliation_items
    ADD CONSTRAINT stock_reconciliation_items_resolved_by_fkey FOREIGN KEY (resolved_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7754 (class 2606 OID 36825)
-- Name: stock_reconciliation_items stock_reconciliation_items_stocktake_item_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_reconciliation_items
    ADD CONSTRAINT stock_reconciliation_items_stocktake_item_id_fkey FOREIGN KEY (stocktake_item_id) REFERENCES inventory.stocktake_items(stocktake_item_id);


--
-- TOC entry 7747 (class 2606 OID 36800)
-- Name: stock_reconciliations stock_reconciliations_approved_by_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_reconciliations
    ADD CONSTRAINT stock_reconciliations_approved_by_fkey FOREIGN KEY (approved_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7748 (class 2606 OID 36790)
-- Name: stock_reconciliations stock_reconciliations_prepared_by_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_reconciliations
    ADD CONSTRAINT stock_reconciliations_prepared_by_fkey FOREIGN KEY (prepared_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7749 (class 2606 OID 36795)
-- Name: stock_reconciliations stock_reconciliations_reviewed_by_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_reconciliations
    ADD CONSTRAINT stock_reconciliations_reviewed_by_fkey FOREIGN KEY (reviewed_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7750 (class 2606 OID 36785)
-- Name: stock_reconciliations stock_reconciliations_stocktake_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_reconciliations
    ADD CONSTRAINT stock_reconciliations_stocktake_id_fkey FOREIGN KEY (stocktake_id) REFERENCES inventory.stocktakes(stocktake_id);


--
-- TOC entry 7701 (class 2606 OID 36395)
-- Name: stock_replenishment_requests stock_replenishment_requests_item_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_replenishment_requests
    ADD CONSTRAINT stock_replenishment_requests_item_id_fkey FOREIGN KEY (item_id) REFERENCES inventory.items(item_id);


--
-- TOC entry 7702 (class 2606 OID 36390)
-- Name: stock_replenishment_requests stock_replenishment_requests_purchase_request_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_replenishment_requests
    ADD CONSTRAINT stock_replenishment_requests_purchase_request_id_fkey FOREIGN KEY (purchase_request_id) REFERENCES finance.purchase_requests(purchase_request_id);


--
-- TOC entry 7703 (class 2606 OID 36400)
-- Name: stock_replenishment_requests stock_replenishment_requests_requested_by_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_replenishment_requests
    ADD CONSTRAINT stock_replenishment_requests_requested_by_fkey FOREIGN KEY (requested_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7704 (class 2606 OID 36385)
-- Name: stock_replenishment_requests stock_replenishment_requests_stock_alert_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_replenishment_requests
    ADD CONSTRAINT stock_replenishment_requests_stock_alert_id_fkey FOREIGN KEY (stock_alert_id) REFERENCES inventory.stock_alerts(stock_alert_id);


--
-- TOC entry 7670 (class 2606 OID 36131)
-- Name: stock_reservations stock_reservations_batch_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_reservations
    ADD CONSTRAINT stock_reservations_batch_id_fkey FOREIGN KEY (batch_id) REFERENCES inventory.stock_batches(batch_id);


--
-- TOC entry 7671 (class 2606 OID 36126)
-- Name: stock_reservations stock_reservations_item_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_reservations
    ADD CONSTRAINT stock_reservations_item_id_fkey FOREIGN KEY (item_id) REFERENCES inventory.items(item_id);


--
-- TOC entry 7672 (class 2606 OID 36121)
-- Name: stock_reservations stock_reservations_order_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_reservations
    ADD CONSTRAINT stock_reservations_order_id_fkey FOREIGN KEY (order_id) REFERENCES sales.customer_orders(order_id);


--
-- TOC entry 7673 (class 2606 OID 36141)
-- Name: stock_reservations stock_reservations_reserved_by_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_reservations
    ADD CONSTRAINT stock_reservations_reserved_by_fkey FOREIGN KEY (reserved_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7674 (class 2606 OID 36136)
-- Name: stock_reservations stock_reservations_storage_location_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_reservations
    ADD CONSTRAINT stock_reservations_storage_location_id_fkey FOREIGN KEY (storage_location_id) REFERENCES inventory.storage_locations(storage_location_id);


--
-- TOC entry 7681 (class 2606 OID 36213)
-- Name: stock_returns stock_returns_item_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_returns
    ADD CONSTRAINT stock_returns_item_id_fkey FOREIGN KEY (item_id) REFERENCES inventory.items(item_id);


--
-- TOC entry 7682 (class 2606 OID 36228)
-- Name: stock_returns stock_returns_received_by_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_returns
    ADD CONSTRAINT stock_returns_received_by_fkey FOREIGN KEY (received_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7683 (class 2606 OID 36223)
-- Name: stock_returns stock_returns_returned_by_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_returns
    ADD CONSTRAINT stock_returns_returned_by_fkey FOREIGN KEY (returned_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7684 (class 2606 OID 36208)
-- Name: stock_returns stock_returns_stock_issue_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_returns
    ADD CONSTRAINT stock_returns_stock_issue_id_fkey FOREIGN KEY (stock_issue_id) REFERENCES inventory.stock_issues(stock_issue_id);


--
-- TOC entry 7685 (class 2606 OID 36218)
-- Name: stock_returns stock_returns_storage_location_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_returns
    ADD CONSTRAINT stock_returns_storage_location_id_fkey FOREIGN KEY (storage_location_id) REFERENCES inventory.storage_locations(storage_location_id);


--
-- TOC entry 7766 (class 2606 OID 36950)
-- Name: stock_transfer_history stock_transfer_history_changed_by_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_transfer_history
    ADD CONSTRAINT stock_transfer_history_changed_by_fkey FOREIGN KEY (changed_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7767 (class 2606 OID 36945)
-- Name: stock_transfer_history stock_transfer_history_stock_transfer_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_transfer_history
    ADD CONSTRAINT stock_transfer_history_stock_transfer_id_fkey FOREIGN KEY (stock_transfer_id) REFERENCES inventory.stock_transfers(stock_transfer_id);


--
-- TOC entry 7718 (class 2606 OID 36541)
-- Name: stock_transfers stock_transfers_approved_by_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_transfers
    ADD CONSTRAINT stock_transfers_approved_by_fkey FOREIGN KEY (approved_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7719 (class 2606 OID 36521)
-- Name: stock_transfers stock_transfers_batch_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_transfers
    ADD CONSTRAINT stock_transfers_batch_id_fkey FOREIGN KEY (batch_id) REFERENCES inventory.stock_batches(batch_id);


--
-- TOC entry 7720 (class 2606 OID 36546)
-- Name: stock_transfers stock_transfers_dispatched_by_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_transfers
    ADD CONSTRAINT stock_transfers_dispatched_by_fkey FOREIGN KEY (dispatched_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7721 (class 2606 OID 36526)
-- Name: stock_transfers stock_transfers_from_location_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_transfers
    ADD CONSTRAINT stock_transfers_from_location_id_fkey FOREIGN KEY (from_location_id) REFERENCES inventory.storage_locations(storage_location_id);


--
-- TOC entry 7722 (class 2606 OID 36516)
-- Name: stock_transfers stock_transfers_item_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_transfers
    ADD CONSTRAINT stock_transfers_item_id_fkey FOREIGN KEY (item_id) REFERENCES inventory.items(item_id);


--
-- TOC entry 7723 (class 2606 OID 36551)
-- Name: stock_transfers stock_transfers_received_by_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_transfers
    ADD CONSTRAINT stock_transfers_received_by_fkey FOREIGN KEY (received_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7724 (class 2606 OID 36536)
-- Name: stock_transfers stock_transfers_requested_by_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_transfers
    ADD CONSTRAINT stock_transfers_requested_by_fkey FOREIGN KEY (requested_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7725 (class 2606 OID 36531)
-- Name: stock_transfers stock_transfers_to_location_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_transfers
    ADD CONSTRAINT stock_transfers_to_location_id_fkey FOREIGN KEY (to_location_id) REFERENCES inventory.storage_locations(storage_location_id);


--
-- TOC entry 7705 (class 2606 OID 36446)
-- Name: stock_wastage stock_wastage_approved_by_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_wastage
    ADD CONSTRAINT stock_wastage_approved_by_fkey FOREIGN KEY (approved_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7706 (class 2606 OID 36426)
-- Name: stock_wastage stock_wastage_batch_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_wastage
    ADD CONSTRAINT stock_wastage_batch_id_fkey FOREIGN KEY (batch_id) REFERENCES inventory.stock_batches(batch_id);


--
-- TOC entry 7707 (class 2606 OID 36421)
-- Name: stock_wastage stock_wastage_item_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_wastage
    ADD CONSTRAINT stock_wastage_item_id_fkey FOREIGN KEY (item_id) REFERENCES inventory.items(item_id);


--
-- TOC entry 7708 (class 2606 OID 36436)
-- Name: stock_wastage stock_wastage_order_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_wastage
    ADD CONSTRAINT stock_wastage_order_id_fkey FOREIGN KEY (order_id) REFERENCES sales.customer_orders(order_id);


--
-- TOC entry 7709 (class 2606 OID 36441)
-- Name: stock_wastage stock_wastage_recorded_by_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_wastage
    ADD CONSTRAINT stock_wastage_recorded_by_fkey FOREIGN KEY (recorded_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7710 (class 2606 OID 36431)
-- Name: stock_wastage stock_wastage_storage_location_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_wastage
    ADD CONSTRAINT stock_wastage_storage_location_id_fkey FOREIGN KEY (storage_location_id) REFERENCES inventory.storage_locations(storage_location_id);


--
-- TOC entry 7711 (class 2606 OID 36451)
-- Name: stock_wastage stock_wastage_verified_by_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_wastage
    ADD CONSTRAINT stock_wastage_verified_by_fkey FOREIGN KEY (verified_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7694 (class 2606 OID 36335)
-- Name: stocktake_items stocktake_items_counted_by_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stocktake_items
    ADD CONSTRAINT stocktake_items_counted_by_fkey FOREIGN KEY (counted_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7695 (class 2606 OID 36325)
-- Name: stocktake_items stocktake_items_item_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stocktake_items
    ADD CONSTRAINT stocktake_items_item_id_fkey FOREIGN KEY (item_id) REFERENCES inventory.items(item_id);


--
-- TOC entry 7696 (class 2606 OID 36320)
-- Name: stocktake_items stocktake_items_stocktake_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stocktake_items
    ADD CONSTRAINT stocktake_items_stocktake_id_fkey FOREIGN KEY (stocktake_id) REFERENCES inventory.stocktakes(stocktake_id);


--
-- TOC entry 7697 (class 2606 OID 36330)
-- Name: stocktake_items stocktake_items_storage_location_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stocktake_items
    ADD CONSTRAINT stocktake_items_storage_location_id_fkey FOREIGN KEY (storage_location_id) REFERENCES inventory.storage_locations(storage_location_id);


--
-- TOC entry 7691 (class 2606 OID 36296)
-- Name: stocktakes stocktakes_conducted_by_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stocktakes
    ADD CONSTRAINT stocktakes_conducted_by_fkey FOREIGN KEY (conducted_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7692 (class 2606 OID 36301)
-- Name: stocktakes stocktakes_verified_by_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stocktakes
    ADD CONSTRAINT stocktakes_verified_by_fkey FOREIGN KEY (verified_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7693 (class 2606 OID 36291)
-- Name: stocktakes stocktakes_warehouse_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stocktakes
    ADD CONSTRAINT stocktakes_warehouse_id_fkey FOREIGN KEY (warehouse_id) REFERENCES inventory.warehouses(warehouse_id);


--
-- TOC entry 7648 (class 2606 OID 35913)
-- Name: storage_locations storage_locations_warehouse_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.storage_locations
    ADD CONSTRAINT storage_locations_warehouse_id_fkey FOREIGN KEY (warehouse_id) REFERENCES inventory.warehouses(warehouse_id);


--
-- TOC entry 7726 (class 2606 OID 36585)
-- Name: temperature_logs temperature_logs_action_taken_by_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.temperature_logs
    ADD CONSTRAINT temperature_logs_action_taken_by_fkey FOREIGN KEY (action_taken_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7727 (class 2606 OID 36575)
-- Name: temperature_logs temperature_logs_recorded_by_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.temperature_logs
    ADD CONSTRAINT temperature_logs_recorded_by_fkey FOREIGN KEY (recorded_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7728 (class 2606 OID 36580)
-- Name: temperature_logs temperature_logs_reported_to_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.temperature_logs
    ADD CONSTRAINT temperature_logs_reported_to_fkey FOREIGN KEY (reported_to) REFERENCES core.employees(employee_id);


--
-- TOC entry 7729 (class 2606 OID 36570)
-- Name: temperature_logs temperature_logs_storage_location_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.temperature_logs
    ADD CONSTRAINT temperature_logs_storage_location_id_fkey FOREIGN KEY (storage_location_id) REFERENCES inventory.storage_locations(storage_location_id);


--
-- TOC entry 7641 (class 2606 OID 35814)
-- Name: unit_conversions unit_conversions_from_unit_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.unit_conversions
    ADD CONSTRAINT unit_conversions_from_unit_id_fkey FOREIGN KEY (from_unit_id) REFERENCES inventory.units_of_measure(unit_id);


--
-- TOC entry 7642 (class 2606 OID 35819)
-- Name: unit_conversions unit_conversions_to_unit_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.unit_conversions
    ADD CONSTRAINT unit_conversions_to_unit_id_fkey FOREIGN KEY (to_unit_id) REFERENCES inventory.units_of_measure(unit_id);


--
-- TOC entry 7785 (class 2606 OID 37118)
-- Name: equipment_maintenance equipment_maintenance_equipment_id_fkey; Type: FK CONSTRAINT; Schema: production; Owner: postgres
--

ALTER TABLE ONLY production.equipment_maintenance
    ADD CONSTRAINT equipment_maintenance_equipment_id_fkey FOREIGN KEY (equipment_id) REFERENCES production.equipment(equipment_id);


--
-- TOC entry 7786 (class 2606 OID 37123)
-- Name: equipment_maintenance equipment_maintenance_recorded_by_fkey; Type: FK CONSTRAINT; Schema: production; Owner: postgres
--

ALTER TABLE ONLY production.equipment_maintenance
    ADD CONSTRAINT equipment_maintenance_recorded_by_fkey FOREIGN KEY (recorded_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7784 (class 2606 OID 37101)
-- Name: equipment equipment_storage_location_id_fkey; Type: FK CONSTRAINT; Schema: production; Owner: postgres
--

ALTER TABLE ONLY production.equipment
    ADD CONSTRAINT equipment_storage_location_id_fkey FOREIGN KEY (storage_location_id) REFERENCES inventory.storage_locations(storage_location_id);


--
-- TOC entry 7791 (class 2606 OID 37249)
-- Name: production_batches fk_batch_finished_item; Type: FK CONSTRAINT; Schema: production; Owner: postgres
--

ALTER TABLE ONLY production.production_batches
    ADD CONSTRAINT fk_batch_finished_item FOREIGN KEY (finished_item_id) REFERENCES inventory.items(item_id);


--
-- TOC entry 7792 (class 2606 OID 37259)
-- Name: production_batches fk_batch_output_unit; Type: FK CONSTRAINT; Schema: production; Owner: postgres
--

ALTER TABLE ONLY production.production_batches
    ADD CONSTRAINT fk_batch_output_unit FOREIGN KEY (output_unit_id) REFERENCES inventory.units_of_measure(unit_id);


--
-- TOC entry 7793 (class 2606 OID 37244)
-- Name: production_batches fk_batch_production_order; Type: FK CONSTRAINT; Schema: production; Owner: postgres
--

ALTER TABLE ONLY production.production_batches
    ADD CONSTRAINT fk_batch_production_order FOREIGN KEY (production_order_id) REFERENCES production.production_orders(production_order_id);


--
-- TOC entry 7794 (class 2606 OID 37254)
-- Name: production_batches fk_batch_recipe; Type: FK CONSTRAINT; Schema: production; Owner: postgres
--

ALTER TABLE ONLY production.production_batches
    ADD CONSTRAINT fk_batch_recipe FOREIGN KEY (recipe_id) REFERENCES production.recipes(recipe_id);


--
-- TOC entry 7795 (class 2606 OID 37264)
-- Name: production_batches fk_batch_supervisor; Type: FK CONSTRAINT; Schema: production; Owner: postgres
--

ALTER TABLE ONLY production.production_batches
    ADD CONSTRAINT fk_batch_supervisor FOREIGN KEY (production_supervisor_id) REFERENCES core.employees(employee_id);


--
-- TOC entry 7774 (class 2606 OID 37274)
-- Name: ingredient_usage fk_ingredient_usage_batch; Type: FK CONSTRAINT; Schema: production; Owner: postgres
--

ALTER TABLE ONLY production.ingredient_usage
    ADD CONSTRAINT fk_ingredient_usage_batch FOREIGN KEY (production_batch_id) REFERENCES production.production_batches(production_batch_id);


--
-- TOC entry 7775 (class 2606 OID 37282)
-- Name: ingredient_usage fk_ingredient_usage_batch_order; Type: FK CONSTRAINT; Schema: production; Owner: postgres
--

ALTER TABLE ONLY production.ingredient_usage
    ADD CONSTRAINT fk_ingredient_usage_batch_order FOREIGN KEY (production_batch_id, production_order_id) REFERENCES production.production_batches(production_batch_id, production_order_id);


--
-- TOC entry 7780 (class 2606 OID 37307)
-- Name: quality_inspections fk_quality_inspection_batch_order; Type: FK CONSTRAINT; Schema: production; Owner: postgres
--

ALTER TABLE ONLY production.quality_inspections
    ADD CONSTRAINT fk_quality_inspection_batch_order FOREIGN KEY (production_batch_id, production_order_id) REFERENCES production.production_batches(production_batch_id, production_order_id);


--
-- TOC entry 7781 (class 2606 OID 37299)
-- Name: quality_inspections fk_quality_inspections_production_batch; Type: FK CONSTRAINT; Schema: production; Owner: postgres
--

ALTER TABLE ONLY production.quality_inspections
    ADD CONSTRAINT fk_quality_inspections_production_batch FOREIGN KEY (production_batch_id) REFERENCES production.production_batches(production_batch_id);


--
-- TOC entry 7776 (class 2606 OID 37044)
-- Name: ingredient_usage ingredient_usage_item_id_fkey; Type: FK CONSTRAINT; Schema: production; Owner: postgres
--

ALTER TABLE ONLY production.ingredient_usage
    ADD CONSTRAINT ingredient_usage_item_id_fkey FOREIGN KEY (item_id) REFERENCES inventory.items(item_id);


--
-- TOC entry 7777 (class 2606 OID 37039)
-- Name: ingredient_usage ingredient_usage_production_order_id_fkey; Type: FK CONSTRAINT; Schema: production; Owner: postgres
--

ALTER TABLE ONLY production.ingredient_usage
    ADD CONSTRAINT ingredient_usage_production_order_id_fkey FOREIGN KEY (production_order_id) REFERENCES production.production_orders(production_order_id);


--
-- TOC entry 7778 (class 2606 OID 37054)
-- Name: ingredient_usage ingredient_usage_recorded_by_fkey; Type: FK CONSTRAINT; Schema: production; Owner: postgres
--

ALTER TABLE ONLY production.ingredient_usage
    ADD CONSTRAINT ingredient_usage_recorded_by_fkey FOREIGN KEY (recorded_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7779 (class 2606 OID 37049)
-- Name: ingredient_usage ingredient_usage_unit_id_fkey; Type: FK CONSTRAINT; Schema: production; Owner: postgres
--

ALTER TABLE ONLY production.ingredient_usage
    ADD CONSTRAINT ingredient_usage_unit_id_fkey FOREIGN KEY (unit_id) REFERENCES inventory.units_of_measure(unit_id);


--
-- TOC entry 7772 (class 2606 OID 37019)
-- Name: production_orders production_orders_order_id_fkey; Type: FK CONSTRAINT; Schema: production; Owner: postgres
--

ALTER TABLE ONLY production.production_orders
    ADD CONSTRAINT production_orders_order_id_fkey FOREIGN KEY (order_id) REFERENCES sales.customer_orders(order_id);


--
-- TOC entry 7773 (class 2606 OID 37024)
-- Name: production_orders production_orders_recipe_id_fkey; Type: FK CONSTRAINT; Schema: production; Owner: postgres
--

ALTER TABLE ONLY production.production_orders
    ADD CONSTRAINT production_orders_recipe_id_fkey FOREIGN KEY (recipe_id) REFERENCES production.recipes(recipe_id);


--
-- TOC entry 7782 (class 2606 OID 37085)
-- Name: quality_inspections quality_inspections_inspected_by_fkey; Type: FK CONSTRAINT; Schema: production; Owner: postgres
--

ALTER TABLE ONLY production.quality_inspections
    ADD CONSTRAINT quality_inspections_inspected_by_fkey FOREIGN KEY (inspected_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7783 (class 2606 OID 37080)
-- Name: quality_inspections quality_inspections_production_order_id_fkey; Type: FK CONSTRAINT; Schema: production; Owner: postgres
--

ALTER TABLE ONLY production.quality_inspections
    ADD CONSTRAINT quality_inspections_production_order_id_fkey FOREIGN KEY (production_order_id) REFERENCES production.production_orders(production_order_id);


--
-- TOC entry 7769 (class 2606 OID 36998)
-- Name: recipe_ingredients recipe_ingredients_item_id_fkey; Type: FK CONSTRAINT; Schema: production; Owner: postgres
--

ALTER TABLE ONLY production.recipe_ingredients
    ADD CONSTRAINT recipe_ingredients_item_id_fkey FOREIGN KEY (item_id) REFERENCES inventory.items(item_id);


--
-- TOC entry 7770 (class 2606 OID 36993)
-- Name: recipe_ingredients recipe_ingredients_recipe_id_fkey; Type: FK CONSTRAINT; Schema: production; Owner: postgres
--

ALTER TABLE ONLY production.recipe_ingredients
    ADD CONSTRAINT recipe_ingredients_recipe_id_fkey FOREIGN KEY (recipe_id) REFERENCES production.recipes(recipe_id);


--
-- TOC entry 7771 (class 2606 OID 37003)
-- Name: recipe_ingredients recipe_ingredients_unit_id_fkey; Type: FK CONSTRAINT; Schema: production; Owner: postgres
--

ALTER TABLE ONLY production.recipe_ingredients
    ADD CONSTRAINT recipe_ingredients_unit_id_fkey FOREIGN KEY (unit_id) REFERENCES inventory.units_of_measure(unit_id);


--
-- TOC entry 7768 (class 2606 OID 36979)
-- Name: recipes recipes_meal_id_fkey; Type: FK CONSTRAINT; Schema: production; Owner: postgres
--

ALTER TABLE ONLY production.recipes
    ADD CONSTRAINT recipes_meal_id_fkey FOREIGN KEY (meal_id) REFERENCES sales.meals(meal_id);


--
-- TOC entry 7365 (class 2606 OID 33009)
-- Name: customer_addresses customer_addresses_created_by_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.customer_addresses
    ADD CONSTRAINT customer_addresses_created_by_fkey FOREIGN KEY (created_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7366 (class 2606 OID 33004)
-- Name: customer_addresses customer_addresses_customer_id_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.customer_addresses
    ADD CONSTRAINT customer_addresses_customer_id_fkey FOREIGN KEY (customer_id) REFERENCES sales.customers(customer_id);


--
-- TOC entry 7396 (class 2606 OID 33333)
-- Name: customer_communications customer_communications_communicated_by_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.customer_communications
    ADD CONSTRAINT customer_communications_communicated_by_fkey FOREIGN KEY (communicated_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7397 (class 2606 OID 33323)
-- Name: customer_communications customer_communications_customer_id_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.customer_communications
    ADD CONSTRAINT customer_communications_customer_id_fkey FOREIGN KEY (customer_id) REFERENCES sales.customers(customer_id);


--
-- TOC entry 7398 (class 2606 OID 33328)
-- Name: customer_communications customer_communications_order_id_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.customer_communications
    ADD CONSTRAINT customer_communications_order_id_fkey FOREIGN KEY (order_id) REFERENCES sales.customer_orders(order_id);


--
-- TOC entry 7389 (class 2606 OID 33278)
-- Name: customer_complaints customer_complaints_assigned_to_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.customer_complaints
    ADD CONSTRAINT customer_complaints_assigned_to_fkey FOREIGN KEY (assigned_to) REFERENCES core.employees(employee_id);


--
-- TOC entry 7390 (class 2606 OID 33268)
-- Name: customer_complaints customer_complaints_customer_id_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.customer_complaints
    ADD CONSTRAINT customer_complaints_customer_id_fkey FOREIGN KEY (customer_id) REFERENCES sales.customers(customer_id);


--
-- TOC entry 7391 (class 2606 OID 33263)
-- Name: customer_complaints customer_complaints_order_id_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.customer_complaints
    ADD CONSTRAINT customer_complaints_order_id_fkey FOREIGN KEY (order_id) REFERENCES sales.customer_orders(order_id);


--
-- TOC entry 7392 (class 2606 OID 33273)
-- Name: customer_complaints customer_complaints_received_by_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.customer_complaints
    ADD CONSTRAINT customer_complaints_received_by_fkey FOREIGN KEY (received_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7363 (class 2606 OID 32985)
-- Name: customer_contacts customer_contacts_created_by_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.customer_contacts
    ADD CONSTRAINT customer_contacts_created_by_fkey FOREIGN KEY (created_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7364 (class 2606 OID 32980)
-- Name: customer_contacts customer_contacts_customer_id_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.customer_contacts
    ADD CONSTRAINT customer_contacts_customer_id_fkey FOREIGN KEY (customer_id) REFERENCES sales.customers(customer_id);


--
-- TOC entry 7393 (class 2606 OID 33294)
-- Name: customer_feedback customer_feedback_customer_id_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.customer_feedback
    ADD CONSTRAINT customer_feedback_customer_id_fkey FOREIGN KEY (customer_id) REFERENCES sales.customers(customer_id);


--
-- TOC entry 7394 (class 2606 OID 33299)
-- Name: customer_feedback customer_feedback_order_id_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.customer_feedback
    ADD CONSTRAINT customer_feedback_order_id_fkey FOREIGN KEY (order_id) REFERENCES sales.customer_orders(order_id);


--
-- TOC entry 7395 (class 2606 OID 33304)
-- Name: customer_feedback customer_feedback_received_by_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.customer_feedback
    ADD CONSTRAINT customer_feedback_received_by_fkey FOREIGN KEY (received_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7399 (class 2606 OID 33365)
-- Name: customer_follow_ups customer_follow_ups_assigned_to_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.customer_follow_ups
    ADD CONSTRAINT customer_follow_ups_assigned_to_fkey FOREIGN KEY (assigned_to) REFERENCES core.employees(employee_id);


--
-- TOC entry 7400 (class 2606 OID 33360)
-- Name: customer_follow_ups customer_follow_ups_communication_id_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.customer_follow_ups
    ADD CONSTRAINT customer_follow_ups_communication_id_fkey FOREIGN KEY (communication_id) REFERENCES sales.customer_communications(communication_id);


--
-- TOC entry 7401 (class 2606 OID 33350)
-- Name: customer_follow_ups customer_follow_ups_customer_id_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.customer_follow_ups
    ADD CONSTRAINT customer_follow_ups_customer_id_fkey FOREIGN KEY (customer_id) REFERENCES sales.customers(customer_id);


--
-- TOC entry 7402 (class 2606 OID 33355)
-- Name: customer_follow_ups customer_follow_ups_order_id_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.customer_follow_ups
    ADD CONSTRAINT customer_follow_ups_order_id_fkey FOREIGN KEY (order_id) REFERENCES sales.customer_orders(order_id);


--
-- TOC entry 7367 (class 2606 OID 33042)
-- Name: customer_orders customer_orders_created_by_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.customer_orders
    ADD CONSTRAINT customer_orders_created_by_fkey FOREIGN KEY (created_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7368 (class 2606 OID 33032)
-- Name: customer_orders customer_orders_customer_id_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.customer_orders
    ADD CONSTRAINT customer_orders_customer_id_fkey FOREIGN KEY (customer_id) REFERENCES sales.customers(customer_id);


--
-- TOC entry 7369 (class 2606 OID 33037)
-- Name: customer_orders customer_orders_delivery_address_id_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.customer_orders
    ADD CONSTRAINT customer_orders_delivery_address_id_fkey FOREIGN KEY (delivery_address_id) REFERENCES sales.customer_addresses(address_id);


--
-- TOC entry 7361 (class 2606 OID 32958)
-- Name: customers customers_created_by_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.customers
    ADD CONSTRAINT customers_created_by_fkey FOREIGN KEY (created_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7362 (class 2606 OID 32963)
-- Name: customers customers_updated_by_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.customers
    ADD CONSTRAINT customers_updated_by_fkey FOREIGN KEY (updated_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7411 (class 2606 OID 33455)
-- Name: delivery_attempts delivery_attempts_delivery_id_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.delivery_attempts
    ADD CONSTRAINT delivery_attempts_delivery_id_fkey FOREIGN KEY (delivery_id) REFERENCES sales.order_deliveries(delivery_id);


--
-- TOC entry 7412 (class 2606 OID 33460)
-- Name: delivery_attempts delivery_attempts_handled_by_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.delivery_attempts
    ADD CONSTRAINT delivery_attempts_handled_by_fkey FOREIGN KEY (handled_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7417 (class 2606 OID 33507)
-- Name: delivery_confirmations delivery_confirmations_delivery_id_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.delivery_confirmations
    ADD CONSTRAINT delivery_confirmations_delivery_id_fkey FOREIGN KEY (delivery_id) REFERENCES sales.order_deliveries(delivery_id);


--
-- TOC entry 7418 (class 2606 OID 33512)
-- Name: delivery_confirmations delivery_confirmations_recorded_by_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.delivery_confirmations
    ADD CONSTRAINT delivery_confirmations_recorded_by_fkey FOREIGN KEY (recorded_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7419 (class 2606 OID 33530)
-- Name: delivery_expenses delivery_expenses_delivery_id_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.delivery_expenses
    ADD CONSTRAINT delivery_expenses_delivery_id_fkey FOREIGN KEY (delivery_id) REFERENCES sales.order_deliveries(delivery_id);


--
-- TOC entry 7420 (class 2606 OID 33535)
-- Name: delivery_expenses delivery_expenses_recorded_by_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.delivery_expenses
    ADD CONSTRAINT delivery_expenses_recorded_by_fkey FOREIGN KEY (recorded_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7421 (class 2606 OID 33553)
-- Name: delivery_packaging delivery_packaging_delivery_id_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.delivery_packaging
    ADD CONSTRAINT delivery_packaging_delivery_id_fkey FOREIGN KEY (delivery_id) REFERENCES sales.order_deliveries(delivery_id);


--
-- TOC entry 7422 (class 2606 OID 33558)
-- Name: delivery_packaging delivery_packaging_recorded_by_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.delivery_packaging
    ADD CONSTRAINT delivery_packaging_recorded_by_fkey FOREIGN KEY (recorded_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7423 (class 2606 OID 33578)
-- Name: delivery_status_history delivery_status_history_changed_by_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.delivery_status_history
    ADD CONSTRAINT delivery_status_history_changed_by_fkey FOREIGN KEY (changed_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7424 (class 2606 OID 33573)
-- Name: delivery_status_history delivery_status_history_delivery_id_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.delivery_status_history
    ADD CONSTRAINT delivery_status_history_delivery_id_fkey FOREIGN KEY (delivery_id) REFERENCES sales.order_deliveries(delivery_id);


--
-- TOC entry 7403 (class 2606 OID 38233)
-- Name: order_audit_log fk_order_audit_modification; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.order_audit_log
    ADD CONSTRAINT fk_order_audit_modification FOREIGN KEY (modification_id) REFERENCES sales.order_modification_requests(modification_id);


--
-- TOC entry 7370 (class 2606 OID 37222)
-- Name: order_items fk_order_item_meal_mapping; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.order_items
    ADD CONSTRAINT fk_order_item_meal_mapping FOREIGN KEY (mapping_id, meal_id) REFERENCES inventory.meal_inventory_mappings(mapping_id, meal_id);


--
-- TOC entry 7371 (class 2606 OID 38239)
-- Name: order_items fk_order_items_modification; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.order_items
    ADD CONSTRAINT fk_order_items_modification FOREIGN KEY (modification_id) REFERENCES sales.order_modification_requests(modification_id);


--
-- TOC entry 7434 (class 2606 OID 33690)
-- Name: order_approvals order_approvals_approver_id_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.order_approvals
    ADD CONSTRAINT order_approvals_approver_id_fkey FOREIGN KEY (approver_id) REFERENCES core.employees(employee_id);


--
-- TOC entry 7435 (class 2606 OID 33680)
-- Name: order_approvals order_approvals_order_id_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.order_approvals
    ADD CONSTRAINT order_approvals_order_id_fkey FOREIGN KEY (order_id) REFERENCES sales.customer_orders(order_id);


--
-- TOC entry 7436 (class 2606 OID 33685)
-- Name: order_approvals order_approvals_requested_by_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.order_approvals
    ADD CONSTRAINT order_approvals_requested_by_fkey FOREIGN KEY (requested_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7430 (class 2606 OID 33662)
-- Name: order_assignments order_assignments_assigned_by_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.order_assignments
    ADD CONSTRAINT order_assignments_assigned_by_fkey FOREIGN KEY (assigned_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7431 (class 2606 OID 33657)
-- Name: order_assignments order_assignments_assigned_employee_id_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.order_assignments
    ADD CONSTRAINT order_assignments_assigned_employee_id_fkey FOREIGN KEY (assigned_employee_id) REFERENCES core.employees(employee_id);


--
-- TOC entry 7432 (class 2606 OID 33652)
-- Name: order_assignments order_assignments_department_id_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.order_assignments
    ADD CONSTRAINT order_assignments_department_id_fkey FOREIGN KEY (department_id) REFERENCES core.departments(department_id);


--
-- TOC entry 7433 (class 2606 OID 33647)
-- Name: order_assignments order_assignments_order_id_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.order_assignments
    ADD CONSTRAINT order_assignments_order_id_fkey FOREIGN KEY (order_id) REFERENCES sales.customer_orders(order_id);


--
-- TOC entry 7404 (class 2606 OID 33386)
-- Name: order_audit_log order_audit_log_changed_by_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.order_audit_log
    ADD CONSTRAINT order_audit_log_changed_by_fkey FOREIGN KEY (changed_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7405 (class 2606 OID 33381)
-- Name: order_audit_log order_audit_log_order_id_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.order_audit_log
    ADD CONSTRAINT order_audit_log_order_id_fkey FOREIGN KEY (order_id) REFERENCES sales.customer_orders(order_id);


--
-- TOC entry 7382 (class 2606 OID 33199)
-- Name: order_cancellations order_cancellations_approved_by_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.order_cancellations
    ADD CONSTRAINT order_cancellations_approved_by_fkey FOREIGN KEY (approved_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7383 (class 2606 OID 33189)
-- Name: order_cancellations order_cancellations_order_id_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.order_cancellations
    ADD CONSTRAINT order_cancellations_order_id_fkey FOREIGN KEY (order_id) REFERENCES sales.customer_orders(order_id);


--
-- TOC entry 7384 (class 2606 OID 33194)
-- Name: order_cancellations order_cancellations_requested_by_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.order_cancellations
    ADD CONSTRAINT order_cancellations_requested_by_fkey FOREIGN KEY (requested_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7385 (class 2606 OID 33223)
-- Name: order_confirmations order_confirmations_confirmed_by_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.order_confirmations
    ADD CONSTRAINT order_confirmations_confirmed_by_fkey FOREIGN KEY (confirmed_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7386 (class 2606 OID 33218)
-- Name: order_confirmations order_confirmations_order_id_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.order_confirmations
    ADD CONSTRAINT order_confirmations_order_id_fkey FOREIGN KEY (order_id) REFERENCES sales.customer_orders(order_id);


--
-- TOC entry 7408 (class 2606 OID 33437)
-- Name: order_deliveries order_deliveries_authorised_by_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.order_deliveries
    ADD CONSTRAINT order_deliveries_authorised_by_fkey FOREIGN KEY (authorised_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7409 (class 2606 OID 33427)
-- Name: order_deliveries order_deliveries_order_id_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.order_deliveries
    ADD CONSTRAINT order_deliveries_order_id_fkey FOREIGN KEY (order_id) REFERENCES sales.customer_orders(order_id);


--
-- TOC entry 7410 (class 2606 OID 33432)
-- Name: order_deliveries order_deliveries_verified_by_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.order_deliveries
    ADD CONSTRAINT order_deliveries_verified_by_fkey FOREIGN KEY (verified_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7376 (class 2606 OID 33120)
-- Name: order_delivery_addresses order_delivery_addresses_order_id_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.order_delivery_addresses
    ADD CONSTRAINT order_delivery_addresses_order_id_fkey FOREIGN KEY (order_id) REFERENCES sales.customer_orders(order_id);


--
-- TOC entry 7406 (class 2606 OID 33404)
-- Name: order_documents order_documents_order_id_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.order_documents
    ADD CONSTRAINT order_documents_order_id_fkey FOREIGN KEY (order_id) REFERENCES sales.customer_orders(order_id);


--
-- TOC entry 7407 (class 2606 OID 33409)
-- Name: order_documents order_documents_uploaded_by_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.order_documents
    ADD CONSTRAINT order_documents_uploaded_by_fkey FOREIGN KEY (uploaded_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7425 (class 2606 OID 33600)
-- Name: order_internal_notes order_internal_notes_created_by_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.order_internal_notes
    ADD CONSTRAINT order_internal_notes_created_by_fkey FOREIGN KEY (created_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7426 (class 2606 OID 33595)
-- Name: order_internal_notes order_internal_notes_order_id_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.order_internal_notes
    ADD CONSTRAINT order_internal_notes_order_id_fkey FOREIGN KEY (order_id) REFERENCES sales.customer_orders(order_id);


--
-- TOC entry 7374 (class 2606 OID 33102)
-- Name: order_item_customisations order_item_customisations_approved_by_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.order_item_customisations
    ADD CONSTRAINT order_item_customisations_approved_by_fkey FOREIGN KEY (approved_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7375 (class 2606 OID 33097)
-- Name: order_item_customisations order_item_customisations_order_item_id_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.order_item_customisations
    ADD CONSTRAINT order_item_customisations_order_item_id_fkey FOREIGN KEY (order_item_id) REFERENCES sales.order_items(order_item_id);


--
-- TOC entry 7372 (class 2606 OID 33078)
-- Name: order_items order_items_meal_id_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.order_items
    ADD CONSTRAINT order_items_meal_id_fkey FOREIGN KEY (meal_id) REFERENCES sales.meals(meal_id);


--
-- TOC entry 7373 (class 2606 OID 33073)
-- Name: order_items order_items_order_id_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.order_items
    ADD CONSTRAINT order_items_order_id_fkey FOREIGN KEY (order_id) REFERENCES sales.customer_orders(order_id);


--
-- TOC entry 7379 (class 2606 OID 33160)
-- Name: order_modification_requests order_modification_requests_order_id_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.order_modification_requests
    ADD CONSTRAINT order_modification_requests_order_id_fkey FOREIGN KEY (order_id) REFERENCES sales.customer_orders(order_id);


--
-- TOC entry 7380 (class 2606 OID 33165)
-- Name: order_modification_requests order_modification_requests_requested_by_employee_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.order_modification_requests
    ADD CONSTRAINT order_modification_requests_requested_by_employee_fkey FOREIGN KEY (requested_by_employee) REFERENCES core.employees(employee_id);


--
-- TOC entry 7381 (class 2606 OID 33170)
-- Name: order_modification_requests order_modification_requests_reviewed_by_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.order_modification_requests
    ADD CONSTRAINT order_modification_requests_reviewed_by_fkey FOREIGN KEY (reviewed_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7387 (class 2606 OID 33245)
-- Name: order_price_adjustments order_price_adjustments_approved_by_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.order_price_adjustments
    ADD CONSTRAINT order_price_adjustments_approved_by_fkey FOREIGN KEY (approved_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7388 (class 2606 OID 33240)
-- Name: order_price_adjustments order_price_adjustments_order_id_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.order_price_adjustments
    ADD CONSTRAINT order_price_adjustments_order_id_fkey FOREIGN KEY (order_id) REFERENCES sales.customer_orders(order_id);


--
-- TOC entry 7427 (class 2606 OID 33625)
-- Name: order_priorities order_priorities_assigned_by_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.order_priorities
    ADD CONSTRAINT order_priorities_assigned_by_fkey FOREIGN KEY (assigned_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7428 (class 2606 OID 33620)
-- Name: order_priorities order_priorities_order_id_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.order_priorities
    ADD CONSTRAINT order_priorities_order_id_fkey FOREIGN KEY (order_id) REFERENCES sales.customer_orders(order_id);


--
-- TOC entry 7429 (class 2606 OID 33630)
-- Name: order_priorities order_priorities_reviewed_by_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.order_priorities
    ADD CONSTRAINT order_priorities_reviewed_by_fkey FOREIGN KEY (reviewed_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7440 (class 2606 OID 33743)
-- Name: order_sources order_sources_order_id_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.order_sources
    ADD CONSTRAINT order_sources_order_id_fkey FOREIGN KEY (order_id) REFERENCES sales.customer_orders(order_id);


--
-- TOC entry 7441 (class 2606 OID 33748)
-- Name: order_sources order_sources_recorded_by_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.order_sources
    ADD CONSTRAINT order_sources_recorded_by_fkey FOREIGN KEY (recorded_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7377 (class 2606 OID 33140)
-- Name: order_status_history order_status_history_changed_by_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.order_status_history
    ADD CONSTRAINT order_status_history_changed_by_fkey FOREIGN KEY (changed_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7378 (class 2606 OID 33135)
-- Name: order_status_history order_status_history_order_id_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.order_status_history
    ADD CONSTRAINT order_status_history_order_id_fkey FOREIGN KEY (order_id) REFERENCES sales.customer_orders(order_id);


--
-- TOC entry 7437 (class 2606 OID 33728)
-- Name: order_tag_assignments order_tag_assignments_assigned_by_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.order_tag_assignments
    ADD CONSTRAINT order_tag_assignments_assigned_by_fkey FOREIGN KEY (assigned_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7438 (class 2606 OID 33718)
-- Name: order_tag_assignments order_tag_assignments_order_id_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.order_tag_assignments
    ADD CONSTRAINT order_tag_assignments_order_id_fkey FOREIGN KEY (order_id) REFERENCES sales.customer_orders(order_id);


--
-- TOC entry 7439 (class 2606 OID 33723)
-- Name: order_tag_assignments order_tag_assignments_tag_id_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.order_tag_assignments
    ADD CONSTRAINT order_tag_assignments_tag_id_fkey FOREIGN KEY (tag_id) REFERENCES sales.order_tags(tag_id);


--
-- TOC entry 7413 (class 2606 OID 33492)
-- Name: returned_meal_inspections returned_meal_inspections_decision_by_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.returned_meal_inspections
    ADD CONSTRAINT returned_meal_inspections_decision_by_fkey FOREIGN KEY (decision_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7414 (class 2606 OID 33477)
-- Name: returned_meal_inspections returned_meal_inspections_delivery_id_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.returned_meal_inspections
    ADD CONSTRAINT returned_meal_inspections_delivery_id_fkey FOREIGN KEY (delivery_id) REFERENCES sales.order_deliveries(delivery_id);


--
-- TOC entry 7415 (class 2606 OID 33482)
-- Name: returned_meal_inspections returned_meal_inspections_inspected_by_qc_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.returned_meal_inspections
    ADD CONSTRAINT returned_meal_inspections_inspected_by_qc_fkey FOREIGN KEY (inspected_by_qc) REFERENCES core.employees(employee_id);


--
-- TOC entry 7416 (class 2606 OID 33487)
-- Name: returned_meal_inspections returned_meal_inspections_inspected_by_storekeeper_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.returned_meal_inspections
    ADD CONSTRAINT returned_meal_inspections_inspected_by_storekeeper_fkey FOREIGN KEY (inspected_by_storekeeper) REFERENCES core.employees(employee_id);
