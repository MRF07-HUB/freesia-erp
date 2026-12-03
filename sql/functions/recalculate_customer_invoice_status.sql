CREATE FUNCTION finance.recalculate_customer_invoice_status() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'finance', 'core'
    AS $$
DECLARE
    v_invoice finance.customer_invoices%ROWTYPE;
    v_verified_amount NUMERIC(12,2);
    v_new_status VARCHAR(50);
BEGIN
    SELECT *
    INTO v_invoice
    FROM finance.customer_invoices
    WHERE invoice_id = NEW.invoice_id
    FOR UPDATE;

    IF NOT FOUND THEN
        RETURN NEW;
    END IF;

    -- Draft and cancelled invoices are not recalculated.
    IF v_invoice.invoice_status IN ('Draft', 'Cancelled') THEN
        RETURN NEW;
    END IF;

    -- Calculate eligible independently verified payments.
    SELECT COALESCE(SUM(p.payment_amount), 0)
    INTO v_verified_amount
    FROM finance.customer_payments p
    JOIN core.employees e
      ON e.employee_id = p.verified_by
    WHERE p.invoice_id = NEW.invoice_id
      AND p.payment_status = 'Verified'
      AND p.verified_by <> p.recorded_by
      AND p.verification_date IS NOT NULL
      AND e.employment_status = 'Active'
      AND p.currency_code = v_invoice.currency_code;

    -- Determine the correct invoice status.
    IF v_verified_amount >= v_invoice.invoice_amount THEN
        v_new_status := 'Paid';

    ELSIF v_verified_amount > 0 THEN
        v_new_status := 'Partially Paid';

    ELSIF v_invoice.due_date IS NOT NULL
          AND v_invoice.due_date < CURRENT_DATE THEN
        v_new_status := 'Overdue';

    ELSE
        v_new_status := 'Issued';
    END IF;

    -- Authorize this controlled invoice status update.
    PERFORM set_config(
        'freesia.invoice_status_update',
        'authorized',
        TRUE
    );

    UPDATE finance.customer_invoices
    SET invoice_status = v_new_status
    WHERE invoice_id = NEW.invoice_id
      AND invoice_status IS DISTINCT FROM v_new_status;

    PERFORM set_config(
        'freesia.invoice_status_update',
        'unauthorized',
        TRUE
    );

    RETURN NEW;
END;
$$;
