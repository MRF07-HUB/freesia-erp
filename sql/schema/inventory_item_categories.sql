CREATE TABLE inventory.item_categories (
    category_id integer NOT NULL,
    category_name character varying(100) NOT NULL,
    category_code character varying(30) NOT NULL,
    description text,
    is_active boolean DEFAULT true NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_inventory_category_name CHECK ((length(TRIM(BOTH FROM category_name)) > 0))
);

ALTER TABLE inventory.item_categories OWNER TO postgres;

ALTER TABLE inventory.item_categories ALTER COLUMN category_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME inventory.item_categories_category_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);