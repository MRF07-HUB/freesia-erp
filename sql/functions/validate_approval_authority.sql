CREATE FUNCTION finance.validate_approval_authority() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_employee_status VARCHAR(20);
    v_grantor_status VARCHAR(20);
BEGIN
    SELECT employment_status
    INTO v_employee_status
    FROM core.employees
    WHERE employee_id = NEW.employee_id;

    IF v_employee_status IS DISTINCT FROM 'Active' THEN
        RAISE EXCEPTION
            'Approval authority can only be assigned to an active employee.';
    END IF;

    SELECT employment_status
    INTO v_grantor_status
    FROM core.employees
    WHERE employee_id = NEW.granted_by;

    IF v_grantor_status IS DISTINCT FROM 'Active' THEN
        RAISE EXCEPTION
            'Authority must be granted by an active employee.';
    END IF;

    IF NEW.employee_id = NEW.granted_by THEN
        RAISE EXCEPTION
            'An employee cannot grant approval authority to themselves.';
    END IF;

    IF NEW.authorized_until IS NOT NULL
       AND NEW.authorized_until < NEW.authorized_from
    THEN
        RAISE EXCEPTION
            'Authorization end date cannot precede its start date.';
    END IF;

    RETURN NEW;
END;
$$;