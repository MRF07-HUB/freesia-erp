CREATE TABLE inventory.item_unit_conversions (
    item_unit_conversion_id integer NOT NULL,
    item_id integer NOT NULL,
    from_unit_id integer NOT NULL,
    to_unit_id integer NOT NULL,
    conversion_factor numeric(15,6) NOT NULL,
    is_default_purchase_unit boolean DEFAULT false NOT NULL,
    description text,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_item_conversion_factor CHECK ((conversion_factor > (0)::numeric)),
    CONSTRAINT chk_item_conversion_units CHECK ((from_unit_id <> to_unit_id))
);

ALTER TABLE inventory.item_unit_conversions OWNER TO postgres;

ALTER TABLE inventory.item_unit_conversions ALTER COLUMN item_unit_conversion_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME inventory.item_unit_conversions_item_unit_conversion_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);