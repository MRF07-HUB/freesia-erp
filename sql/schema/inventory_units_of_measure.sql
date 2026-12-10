CREATE TABLE inventory.units_of_measure (
    unit_id integer NOT NULL,
    unit_name character varying(50) NOT NULL,
    unit_code character varying(20) NOT NULL,
    unit_type character varying(30) NOT NULL,
    description text,
    is_active boolean DEFAULT true NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_inventory_unit_name CHECK (
        (length(TRIM(BOTH FROM unit_name)) > 0)
    ),
    CONSTRAINT chk_inventory_unit_type CHECK (
        ((unit_type)::text = ANY (
            (ARRAY[
                'Weight'::character varying,
                'Volume'::character varying,
                'Count'::character varying,
                'Packaging'::character varying,
                'Other'::character varying
            ])::text[]
        ))
    )
);

ALTER TABLE inventory.units_of_measure OWNER TO postgres;

ALTER TABLE inventory.units_of_measure
    ALTER COLUMN unit_id ADD GENERATED ALWAYS AS IDENTITY (
        SEQUENCE NAME inventory.units_of_measure_unit_id_seq
        START WITH 1
        INCREMENT BY 1
        NO MINVALUE
        NO MAXVALUE
        CACHE 1
    );