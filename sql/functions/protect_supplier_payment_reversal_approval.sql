CREATE FUNCTION finance.protect_supplier_payment_reversal_approval() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    RAISE EXCEPTION
        'Reversal approval audit records cannot be updated or deleted. Record a new authorized action instead.';
END;
$$;