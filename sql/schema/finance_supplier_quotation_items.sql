CREATE TABLE finance.supplier_quotation_items (
    quotation_item_id integer NOT NULL,
    quotation_id integer NOT NULL,
    purchase_request_item_id integer NOT NULL,
    quoted_quantity numeric(14,3) NOT NULL,
    unit_of_measure character varying(30) NOT NULL,
    quoted_unit_price numeric(14,2) NOT NULL,
    quoted_line_total numeric(16,2) GENERATED ALWAYS AS ((quoted_quantity * quoted_unit_price)) STORED,
    item_notes text,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_quoted_quantity CHECK ((quoted_quantity > (0)::numeric)),
    CONSTRAINT chk_quoted_unit CHECK ((length(TRIM(BOTH FROM unit_of_measure)) > 0)),
    CONSTRAINT chk_quoted_unit_price CHECK ((quoted_unit_price >= (0)::numeric))
);

ALTER TABLE finance.supplier_quotation_items OWNER TO postgres;

ALTER TABLE finance.supplier_quotation_items ALTER COLUMN quotation_item_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME finance.supplier_quotation_items_quotation_item_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);