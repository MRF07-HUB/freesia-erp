CREATE FUNCTION inventory.sync_quality_release_approval() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_new_release_status VARCHAR(30);
BEGIN
    IF NEW.reference_type <> 'Quality Release' THEN
        RETURN NEW;
    END IF;

    v_new_release_status :=
        CASE NEW.approval_status
            WHEN 'Pending' THEN 'Pending'
            WHEN 'Approved' THEN 'Approved'
            WHEN 'Rejected' THEN 'Rejected'
            WHEN 'Returned for Revision' THEN 'Pending'
            WHEN 'Cancelled' THEN 'Cancelled'
        END;

    UPDATE inventory.quality_releases
    SET release_status = v_new_release_status
    WHERE quality_release_id = NEW.reference_id
      AND release_status <> 'Released';

    RETURN NEW;
END;
$$;
