CREATE TABLE sales.order_items (
    order_item_id integer NOT NULL,
    order_id integer NOT NULL,
    meal_id integer NOT NULL,
    quantity integer NOT NULL,
    portion_description character varying(100),
    unit_price numeric(12,2) NOT NULL,
    line_total numeric(14,2) GENERATED ALWAYS AS (((quantity)::numeric * unit_price)) STORED,
    special_instructions text,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    mapping_id integer,
    modification_id integer,
    CONSTRAINT chk_order_item_price CHECK ((unit_price >= (0)::numeric)),
    CONSTRAINT chk_order_item_quantity CHECK ((quantity > 0))
);