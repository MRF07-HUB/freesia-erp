CREATE FUNCTION finance.validate_supplier_payment_amount() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_invoice_amount NUMERIC(12,2);
    v_supplier_id INTEGER;
    v_verification_status VARCHAR(20);
    v_existing_commitments NUMERIC(12,2);
BEGIN
    -- Lock and validate the supplier invoice
    SELECT
        invoice_amount,
        supplier_id,
        verification_status
    INTO
        v_invoice_amount,
        v_supplier_id,
        v_verification_status
    FROM finance.supplier_invoices
    WHERE supplier_invoice_id = NEW.supplier_invoice_id
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION
            'Supplier invoice % does not exist.',
            NEW.supplier_invoice_id;
    END IF;

    IF v_verification_status <> 'Verified' THEN
        RAISE EXCEPTION
            'Payment cannot be recorded against an unverified invoice.';
    END IF;

    IF NEW.supplier_id <> v_supplier_id THEN
        RAISE EXCEPTION
            'Payment supplier does not match the invoice supplier.';
    END IF;

    -- Count existing active payment commitments
    SELECT COALESCE(SUM(payment_amount), 0)
    INTO v_existing_commitments
    FROM finance.supplier_payments
    WHERE supplier_invoice_id = NEW.supplier_invoice_id
      AND payment_status NOT IN ('Rejected', 'Reversed')
      AND supplier_payment_id IS DISTINCT FROM
          NEW.supplier_payment_id;

    -- Prevent overpayment
    IF v_existing_commitments + NEW.payment_amount
        > v_invoice_amount THEN

        RAISE EXCEPTION
            'Payment rejected. Invoice amount: %, existing commitments: %, new payment: %.',
            v_invoice_amount,
            v_existing_commitments,
            NEW.payment_amount;
    END IF;

    RETURN NEW;
END;
$$;