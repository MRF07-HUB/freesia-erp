CREATE FUNCTION finance.process_supplier_payment_reversal() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    UPDATE finance.supplier_payments
    SET payment_status = 'Reversed'
    WHERE supplier_payment_id = NEW.supplier_payment_id;

    RETURN NEW;
END;
$$;