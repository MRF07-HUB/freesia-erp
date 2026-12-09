
CREATE TABLE finance.purchase_order_items (
    purchase_order_item_id integer NOT NULL,
    purchase_order_id integer NOT NULL,
    purchase_request_item_id integer,
    item_description character varying(200) NOT NULL,
    ordered_quantity numeric(14,3) NOT NULL,
    unit_of_measure character varying(30) NOT NULL,
    agreed_unit_price numeric(14,2) NOT NULL,
    line_total numeric(16,2) GENERATED ALWAYS AS ((ordered_quantity * agreed_unit_price)) STORED,
    item_notes text,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_purchase_order_item_description CHECK ((length(TRIM(BOTH FROM item_description)) > 0)),
    CONSTRAINT chk_purchase_order_quantity CHECK ((ordered_quantity > (0)::numeric)),
    CONSTRAINT chk_purchase_order_unit CHECK ((length(TRIM(BOTH FROM unit_of_measure)) > 0)),
    CONSTRAINT chk_purchase_order_unit_price CHECK ((agreed_unit_price >= (0)::numeric))
);

ALTER TABLE finance.purchase_order_items OWNER TO postgres;

ALTER TABLE finance.purchase_order_items ALTER COLUMN purchase_order_item_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME finance.purchase_order_items_purchase_order_item_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);
