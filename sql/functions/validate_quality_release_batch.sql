CREATE FUNCTION inventory.validate_quality_release_batch() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_inspection_batch_id INTEGER;
    v_stock_production_batch_id INTEGER;
BEGIN
    SELECT production_batch_id
    INTO v_inspection_batch_id
    FROM production.quality_inspections
    WHERE inspection_id = NEW.inspection_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION
            'Quality inspection % does not exist.',
            NEW.inspection_id;
    END IF;

    SELECT production_batch_id
    INTO v_stock_production_batch_id
    FROM inventory.stock_batches
    WHERE batch_id = NEW.stock_batch_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION
            'Stock batch % does not exist.',
            NEW.stock_batch_id;
    END IF;

    IF v_inspection_batch_id
        IS DISTINCT FROM NEW.production_batch_id THEN
        RAISE EXCEPTION
            'Inspection does not belong to production batch %.',
            NEW.production_batch_id;
    END IF;

    IF v_stock_production_batch_id
        IS DISTINCT FROM NEW.production_batch_id THEN
        RAISE EXCEPTION
            'Stock batch does not belong to production batch %.',
            NEW.production_batch_id;
    END IF;

    RETURN NEW;
END;
$$;
