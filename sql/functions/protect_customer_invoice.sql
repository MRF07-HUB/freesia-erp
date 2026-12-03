CREATE FUNCTION finance.protect_customer_invoice() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'finance'
    AS $$
BEGIN
    -- Protect invoice details after issuance.
    IF OLD.invoice_status <> 'Draft' THEN

        IF ROW(
            NEW.invoice_reference,
            NEW.order_id,
            NEW.customer_id,
            NEW.invoice_date,
            NEW.due_date,
            NEW.invoice_amount,
            NEW.currency_code,
            NEW.prepared_by,
            NEW.verified_by
        ) IS DISTINCT FROM ROW(
            OLD.invoice_reference,
            OLD.order_id,
            OLD.customer_id,
            OLD.invoice_date,
            OLD.due_date,
            OLD.invoice_amount,
            OLD.currency_code,
            OLD.prepared_by,
            OLD.verified_by
        ) THEN
            RAISE EXCEPTION
                'Issued invoice % is protected. Financial details cannot be changed.',
                OLD.invoice_reference;
        END IF;

    END IF;

    -- Invoice status changes require controlled authorization.
    IF NEW.invoice_status IS DISTINCT FROM OLD.invoice_status
       AND current_setting(
           'freesia.invoice_status_update',
           TRUE
       ) IS DISTINCT FROM 'authorized' THEN

        RAISE EXCEPTION
            'Direct invoice status changes are prohibited. Use the authorized invoice workflow.';
    END IF;

    RETURN NEW;
END;
$$;