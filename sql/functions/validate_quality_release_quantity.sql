CREATE FUNCTION inventory.validate_quality_release_quantity() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_inspection_result VARCHAR(30);
    v_quantity_passed NUMERIC(12,3);
    v_existing_commitments NUMERIC(12,3);
BEGIN
    -- Only active release requests consume passed quantity.
    IF NEW.release_status NOT IN (
        'Pending',
        'Approved',
        'Released'
    ) THEN
        RETURN NEW;
    END IF;

    -- Lock the inspection row to prevent concurrent over-release.
    SELECT
        inspection_result,
        quantity_passed
    INTO
        v_inspection_result,
        v_quantity_passed
    FROM production.quality_inspections
    WHERE inspection_id = NEW.inspection_id
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION
            'Quality inspection % does not exist.',
            NEW.inspection_id;
    END IF;

    IF v_inspection_result <> 'Passed'
       OR v_quantity_passed IS NULL THEN
        RAISE EXCEPTION
            'Release requires a passed quality inspection.';
    END IF;

    -- Count other pending, approved and completed releases.
    SELECT COALESCE(SUM(requested_quantity), 0)
    INTO v_existing_commitments
    FROM inventory.quality_releases
    WHERE inspection_id = NEW.inspection_id
      AND release_status IN (
          'Pending',
          'Approved',
          'Released'
      )
      AND (
          TG_OP = 'INSERT'
          OR quality_release_id <> NEW.quality_release_id
      );

    IF v_existing_commitments + NEW.requested_quantity
       > v_quantity_passed THEN
        RAISE EXCEPTION
            'Release quantity exceeds the remaining passed quantity. Passed: %, already committed: %, requested: %.',
            v_quantity_passed,
            v_existing_commitments,
            NEW.requested_quantity;
    END IF;

    RETURN NEW;
END;
$$;
