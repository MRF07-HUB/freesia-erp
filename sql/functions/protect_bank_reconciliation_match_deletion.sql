
CREATE FUNCTION finance.protect_bank_reconciliation_match_deletion() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    RAISE EXCEPTION
        'Formal reconciliation matches cannot be deleted. Use the authorized correction and rematching workflow.';
END;
$$;