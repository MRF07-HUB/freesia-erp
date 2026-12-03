CREATE FUNCTION finance.protect_bank_reconciliation_match_history() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    RAISE EXCEPTION
        'Reconciliation match history is immutable. Updates and deletions are prohibited.';
END;
$$;
