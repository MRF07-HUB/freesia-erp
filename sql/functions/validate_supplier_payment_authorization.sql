CREATE FUNCTION finance.validate_supplier_payment_authorization() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    IF NEW.payment_status = 'Paid' THEN

        -- Require an approved payment authorization
        IF NOT EXISTS (
            SELECT 1
            FROM finance.supplier_payment_approvals spa
            WHERE spa.supplier_payment_id =
                  NEW.supplier_payment_id
              AND spa.approval_status = 'Approved'
        ) THEN
            RAISE EXCEPTION
                'Payment rejected: approved payment authorization is required.';
        END IF;

        -- Require supporting payment evidence
        IF NOT EXISTS (
            SELECT 1
            FROM finance.supplier_payment_evidence spe
            WHERE spe.supplier_payment_id =
                  NEW.supplier_payment_id
        ) THEN
            RAISE EXCEPTION
                'Payment rejected: payment evidence is required.';
        END IF;

    END IF;

    RETURN NEW;
END;
$$;

