CREATE TABLE inventory.items (
    item_id integer NOT NULL,
    item_name character varying(150) NOT NULL,
    item_code character varying(50) NOT NULL,
    category_id integer NOT NULL,
    stock_unit_id integer NOT NULL,
    description text,
    minimum_stock_level numeric(15,3) DEFAULT 0 NOT NULL,
    is_perishable boolean DEFAULT false NOT NULL,
    requires_temperature_control boolean DEFAULT false NOT NULL,
    is_active boolean DEFAULT true NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_inventory_item_name CHECK ((length(TRIM(BOTH FROM item_name)) > 0)),
    CONSTRAINT chk_inventory_minimum_stock CHECK ((minimum_stock_level >= (0)::numeric))
);

ALTER TABLE inventory.items OWNER TO postgres;

ALTER TABLE inventory.items ALTER COLUMN item_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME inventory.items_item_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);