CREATE TABLE inventory.unit_conversions (
    conversion_id integer NOT NULL,
    from_unit_id integer NOT NULL,
    to_unit_id integer NOT NULL,
    conversion_factor numeric(15,6) NOT NULL,
    description text,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_conversion_factor CHECK (
        (conversion_factor > (0)::numeric)
    ),
    CONSTRAINT chk_different_units CHECK (
        (from_unit_id <> to_unit_id)
    )
);

ALTER TABLE inventory.unit_conversions OWNER TO postgres;

ALTER TABLE inventory.unit_conversions
    ALTER COLUMN conversion_id ADD GENERATED ALWAYS AS IDENTITY (
        SEQUENCE NAME inventory.unit_conversions_conversion_id_seq
        START WITH 1
        INCREMENT BY 1
        NO MINVALUE
        NO MAXVALUE
        CACHE 1
    );