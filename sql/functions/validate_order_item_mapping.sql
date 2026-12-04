CREATE FUNCTION sales.validate_order_item_mapping() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    IF NEW.mapping_id IS NOT NULL
       AND NOT EXISTS (
           SELECT 1
           FROM inventory.meal_inventory_mappings m
           WHERE m.mapping_id = NEW.mapping_id
             AND m.meal_id = NEW.meal_id
             AND m.is_active = TRUE
       )
    THEN
        RAISE EXCEPTION
            'Selected inventory mapping is inactive or does not belong to this meal.';
    END IF;

    RETURN NEW;
END;
$$;

