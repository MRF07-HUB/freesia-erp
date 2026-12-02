CREATE FUNCTION finance.protect_bank_reconciliation_match_audit_fields() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    IF OLD.matching_status = NEW.matching_status THEN

        IF OLD.matched_by IS DISTINCT FROM NEW.matched_by
           OR OLD.matched_at IS DISTINCT FROM NEW.matched_at
           OR OLD.matching_notes IS DISTINCT FROM NEW.matching_notes THEN

            RAISE EXCEPTION
                'Matching audit metadata cannot be changed without an authorized reconciliation status transition.';
        END IF;

    ELSIF OLD.matching_status = 'Matched'
          AND NEW.matching_status = 'Reversed' THEN

        IF OLD.matched_by IS DISTINCT FROM NEW.matched_by
           OR OLD.matched_at IS DISTINCT FROM NEW.matched_at THEN

            RAISE EXCEPTION
                'Releasing a match must preserve its original matching officer and timestamp.';
        END IF;

    END IF;

    RETURN NEW;
END;
$$;