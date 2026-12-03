CREATE FUNCTION finance.protect_supplier_payment_reversal_request() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    RAISE EXCEPTION
        'Supplier payment reversal requests cannot be updated or deleted. The original audit record must be preserved.';
END;
$$;

