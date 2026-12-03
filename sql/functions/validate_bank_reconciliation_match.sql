CREATE FUNCTION finance.validate_bank_reconciliation_match() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_bank_type VARCHAR(20);
    v_bank_amount NUMERIC(14,2);
    v_bank_reference VARCHAR(100);
    v_payment_amount NUMERIC(14,2);
    v_payment_status VARCHAR(20);
    v_payment_reference VARCHAR(50);
    v_employee_status VARCHAR(50);
BEGIN
    SELECT
        transaction_type,
        transaction_amount,
        transaction_reference
    INTO
        v_bank_type,
        v_bank_amount,
        v_bank_reference
    FROM finance.bank_statement_transactions
    WHERE bank_transaction_id = NEW.bank_transaction_id
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Bank transaction does not exist.';
    END IF;

    SELECT
        payment_amount,
        payment_status,
        payment_reference
    INTO
        v_payment_amount,
        v_payment_status,
        v_payment_reference
    FROM finance.supplier_payments
    WHERE supplier_payment_id = NEW.supplier_payment_id
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Supplier payment does not exist.';
    END IF;

    SELECT employment_status
    INTO v_employee_status
    FROM core.employees
    WHERE employee_id = NEW.matched_by;

    IF NOT FOUND OR v_employee_status <> 'Active' THEN
        RAISE EXCEPTION
            'Only active employees can register bank reconciliation matches.';
    END IF;

    IF v_bank_type <> 'Debit' THEN
        RAISE EXCEPTION
            'Only bank debit transactions can match supplier payments.';
    END IF;

    IF v_payment_status <> 'Paid' THEN
        RAISE EXCEPTION
            'Only Paid supplier payments can be reconciled.';
    END IF;

    IF v_bank_amount <> v_payment_amount
       OR NEW.matched_amount <> v_payment_amount THEN
        RAISE EXCEPTION
            'Bank amount and ERP payment amount must match exactly.';
    END IF;

    IF v_bank_reference <> 'BANK-TRF-' ||
       REPLACE(v_payment_reference, 'SPAY-DEMO-', '') THEN
        RAISE EXCEPTION
            'Bank reference does not correspond to the ERP payment.';
    END IF;

    RETURN NEW;
END;
$$;

