CREATE FUNCTION sales.protect_approved_modification_request() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    IF OLD.approval_status IN ('Approved', 'Rejected', 'Cancelled')
       AND (
           NEW.order_id IS DISTINCT FROM OLD.order_id
           OR NEW.requested_by_customer IS DISTINCT FROM OLD.requested_by_customer
           OR NEW.modification_description IS DISTINCT FROM OLD.modification_description
           OR NEW.additional_amount IS DISTINCT FROM OLD.additional_amount
           OR NEW.requested_by_employee IS DISTINCT FROM OLD.requested_by_employee
           OR NEW.approved_fields IS DISTINCT FROM OLD.approved_fields
           OR NEW.reviewed_by IS DISTINCT FROM OLD.reviewed_by
           OR NEW.review_date IS DISTINCT FROM OLD.review_date
           OR NEW.review_comments IS DISTINCT FROM OLD.review_comments
       )
    THEN
        RAISE EXCEPTION
            'The contents and approval details of a reviewed modification request cannot be changed.';
    END IF;

    RETURN NEW;
END;
$$;

