CREATE FUNCTION sales.enforce_order_status_transition() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_invoice_count INTEGER;
    v_unpaid_invoice_count INTEGER;
BEGIN
    -- Ignore updates that do not change the status
    IF NEW.order_status IS NOT DISTINCT FROM OLD.order_status THEN
        RETURN NEW;
    END IF;

    -- Enforce the permitted business workflow
    IF NOT (
        (OLD.order_status = 'Pending'
            AND NEW.order_status IN ('Under Review', 'Cancelled'))

        OR (OLD.order_status = 'Under Review'
            AND NEW.order_status IN ('Confirmed', 'Pending', 'Cancelled'))

        OR (OLD.order_status = 'Confirmed'
            AND NEW.order_status IN (
                'Awaiting Payment',
                'Ready for Production',
                'Cancelled'
            ))

        OR (OLD.order_status = 'Awaiting Payment'
            AND NEW.order_status IN (
                'Ready for Production',
                'Cancelled'
            ))

        OR (OLD.order_status = 'Ready for Production'
            AND NEW.order_status IN ('In Production', 'Cancelled'))

        OR (OLD.order_status = 'In Production'
            AND NEW.order_status IN ('Completed', 'Cancelled'))
    ) THEN
        RAISE EXCEPTION
            'Invalid order status transition: % to %.',
            OLD.order_status,
            NEW.order_status;
    END IF;

    -- Require full payment before production release
    IF NEW.order_status = 'Ready for Production' THEN

        SELECT COUNT(*)
        INTO v_invoice_count
        FROM finance.customer_invoices
        WHERE order_id = NEW.order_id
          AND invoice_status NOT IN ('Draft', 'Cancelled');

        IF v_invoice_count = 0 THEN
            RAISE EXCEPTION
                'Production release rejected: no eligible customer invoice exists for order %.',
                NEW.order_reference;
        END IF;

        -- Check each eligible invoice independently
        SELECT COUNT(*)
        INTO v_unpaid_invoice_count
        FROM finance.customer_invoices ci
        WHERE ci.order_id = NEW.order_id
          AND ci.invoice_status NOT IN ('Draft', 'Cancelled')
          AND ci.invoice_amount > COALESCE(
              (
                  SELECT SUM(cp.payment_amount)
                  FROM finance.customer_payments cp
                  JOIN core.employees e
                    ON e.employee_id = cp.verified_by
                  WHERE cp.invoice_id = ci.invoice_id
                    AND cp.currency_code = ci.currency_code
                    AND cp.payment_status = 'Verified'
                    AND cp.verified_by IS NOT NULL
                    AND cp.verified_by <> cp.recorded_by
                    AND cp.verification_date IS NOT NULL
                    AND e.employment_status = 'Active'
              ),
              0
          );

        IF v_unpaid_invoice_count > 0 THEN
            RAISE EXCEPTION
                'Production release rejected: order % has % invoice(s) without sufficient independently verified payments.',
                NEW.order_reference,
                v_unpaid_invoice_count;
        END IF;

    END IF;

    RETURN NEW;
END;
$$;