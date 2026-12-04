CREATE FUNCTION inventory.validate_quality_release_execution() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_executor_job_title VARCHAR(100);
    v_executor_status VARCHAR(30);
    v_approval_status VARCHAR(30);
BEGIN
    IF TG_OP = 'UPDATE'
       AND OLD.release_status = 'Released' THEN

        IF NEW.release_status IS DISTINCT FROM OLD.release_status
           OR NEW.executed_by IS DISTINCT FROM OLD.executed_by
           OR NEW.released_at IS DISTINCT FROM OLD.released_at
           OR NEW.stock_movement_id IS DISTINCT FROM OLD.stock_movement_id
           OR NEW.requested_quantity IS DISTINCT FROM OLD.requested_quantity
           OR NEW.source_location_id IS DISTINCT FROM OLD.source_location_id
           OR NEW.destination_location_id IS DISTINCT FROM OLD.destination_location_id
           OR NEW.stock_batch_id IS DISTINCT FROM OLD.stock_batch_id
           OR NEW.inspection_id IS DISTINCT FROM OLD.inspection_id
           OR NEW.production_batch_id IS DISTINCT FROM OLD.production_batch_id THEN

            RAISE EXCEPTION
                'A completed quality release cannot be modified.';
        END IF;
    END IF;

    IF NEW.release_status = 'Released' THEN

        IF TG_OP = 'INSERT'
           OR OLD.release_status IS DISTINCT FROM 'Approved' THEN

            RAISE EXCEPTION
                'Only an Approved quality release can be executed.';
        END IF;

        IF NEW.executed_by IS NULL
           OR NEW.released_at IS NULL
           OR NEW.stock_movement_id IS NULL THEN

            RAISE EXCEPTION
                'A released record requires an executor, release timestamp and stock movement.';
        END IF;

        SELECT job_title, employment_status
        INTO v_executor_job_title, v_executor_status
        FROM core.employees
        WHERE employee_id = NEW.executed_by;

        IF v_executor_job_title IS DISTINCT FROM 'Inventory Manager'
           OR v_executor_status IS DISTINCT FROM 'Active' THEN

            RAISE EXCEPTION
                'Only an active Inventory Manager can execute a quality release.';
        END IF;

        SELECT approval_status
        INTO v_approval_status
        FROM inventory.inventory_approvals
        WHERE inventory_approval_id = NEW.inventory_approval_id
          AND reference_type = 'Quality Release'
          AND reference_id = NEW.quality_release_id;

        IF v_approval_status IS DISTINCT FROM 'Approved' THEN
            RAISE EXCEPTION
                'The linked inventory approval must be Approved before execution.';
        END IF;

    END IF;

    RETURN NEW;
END;
$$;