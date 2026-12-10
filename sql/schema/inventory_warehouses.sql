CREATE TABLE inventory.warehouses (
    warehouse_id integer NOT NULL,
    warehouse_name character varying(100) NOT NULL,
    warehouse_code character varying(30) NOT NULL,
    warehouse_type character varying(30) NOT NULL,
    description text,
    is_active boolean DEFAULT true NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_warehouse_name CHECK (
        (length(TRIM(BOTH FROM warehouse_name)) > 0)
    ),
    CONSTRAINT chk_warehouse_type CHECK (
        ((warehouse_type)::text = ANY (
            (ARRAY[
                'Raw Materials'::character varying,
                'Finished Goods'::character varying,
                'Packaging'::character varying,
                'General Storage'::character varying,
                'Other'::character varying
            ])::text[]
        ))
    )
);

ALTER TABLE inventory.warehouses OWNER TO postgres;