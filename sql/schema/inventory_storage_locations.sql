CREATE TABLE inventory.storage_locations (
    storage_location_id integer NOT NULL,
    warehouse_id integer NOT NULL,
    location_name character varying(100) NOT NULL,
    location_code character varying(30) NOT NULL,
    storage_condition character varying(30) DEFAULT 'Normal'::character varying NOT NULL,
    temperature_min numeric(6,2),
    temperature_max numeric(6,2),
    description text,
    is_active boolean DEFAULT true NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    allows_available_stock boolean DEFAULT true NOT NULL,
    CONSTRAINT chk_storage_condition CHECK (
        ((storage_condition)::text = ANY (
            (ARRAY[
                'Normal'::character varying,
                'Refrigerated'::character varying,
                'Frozen'::character varying,
                'Dry'::character varying,
                'Other'::character varying
            ])::text[]
        ))
    ),
    CONSTRAINT chk_storage_location_name CHECK (
        (length(TRIM(BOTH FROM location_name)) > 0)
    ),
    CONSTRAINT chk_storage_temperature CHECK (
        ((temperature_min IS NULL) OR (temperature_max IS NULL) OR (temperature_max >= temperature_min))
    )
);

ALTER TABLE inventory.storage_locations OWNER TO postgres;

ALTER TABLE inventory.storage_locations
    ALTER COLUMN storage_location_id ADD GENERATED ALWAYS AS IDENTITY (
        SEQUENCE NAME inventory.storage_locations_storage_location_id_seq
        START WITH 1
        INCREMENT BY 1
        NO MINVALUE
        NO MAXVALUE
        CACHE 1
    );