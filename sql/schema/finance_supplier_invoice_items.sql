CREATE TABLE finance.supplier_invoice_items (
    supplier_invoice_item_id integer NOT NULL,
    supplier_invoice_id integer NOT NULL,
    purchase_order_item_id integer NOT NULL,
    item_description character varying(200) NOT NULL,
    invoiced_quantity numeric(14,3) NOT NULL,
    unit_of_measure character varying(30) NOT NULL,
    invoiced_unit_price numeric(14,2) NOT NULL,
    line_total numeric(16,2) GENERATED ALWAYS AS ((invoiced_quantity * invoiced_unit_price)) STORED,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_supplier_invoice_item_description CHECK ((length(TRIM(BOTH FROM item_description)) > 0)),
    CONSTRAINT chk_supplier_invoice_item_unit CHECK ((length(TRIM(BOTH FROM unit_of_measure)) > 0)),
    CONSTRAINT chk_supplier_invoice_quantity CHECK ((invoiced_quantity > (0)::numeric)),
    CONSTRAINT chk_supplier_invoice_unit_price CHECK ((invoiced_unit_price >= (0)::numeric))
);

ALTER TABLE finance.supplier_invoice_items OWNER TO postgres;

ALTER TABLE finance.supplier_invoice_items ALTER COLUMN supplier_invoice_item_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME finance.supplier_invoice_items_supplier_invoice_item_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);