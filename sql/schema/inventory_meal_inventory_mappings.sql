CREATE TABLE inventory.meal_inventory_mappings (
    mapping_id integer NOT NULL,
    meal_id integer NOT NULL,
    item_id integer NOT NULL,
    is_default boolean DEFAULT false NOT NULL,
    is_active boolean DEFAULT true NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);

ALTER TABLE inventory.meal_inventory_mappings OWNER TO postgres;

CREATE SEQUENCE inventory.meal_inventory_mappings_mapping_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;