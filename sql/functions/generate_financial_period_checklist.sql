

CREATE FUNCTION finance.generate_financial_period_checklist(p_period_closure_id integer) RETURNS integer
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_inserted_count INTEGER;
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM finance.financial_period_closures
        WHERE period_closure_id = p_period_closure_id
          AND closure_status = 'Draft'
    ) THEN
        RAISE EXCEPTION
            'A valid financial period in Draft status is required.';
    END IF;

    INSERT INTO finance.financial_period_reconciliation_checklist (
        period_closure_id,
        control_reference,
        control_name,
        control_description,
        is_mandatory
    )
    SELECT
        p_period_closure_id,
        control_reference,
        control_name,
        control_description,
        is_mandatory
    FROM finance.financial_period_control_templates
    WHERE is_active = TRUE
    ORDER BY display_order;

    GET DIAGNOSTICS v_inserted_count = ROW_COUNT;

    RETURN v_inserted_count;
END;
$$;