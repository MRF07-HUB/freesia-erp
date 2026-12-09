
CREATE TABLE finance.supplier_credit_note_items (
    credit_note_item_id integer NOT NULL,
    credit_note_id integer NOT NULL,
    purchase_order_item_id integer,
    item_description character varying(200) NOT NULL,
    credited_quantity numeric(14,3) DEFAULT 0 NOT NULL,
    unit_of_measure character varying(30),
    credited_unit_amount numeric(14,2) NOT NULL,
    line_total numeric(16,2) GENERATED ALWAYS AS ((credited_quantity * credited_unit_amount)) STORED,
    adjustment_amount numeric(14,2) DEFAULT 0 NOT NULL,
    item_notes text,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_credit_item_adjustment CHECK ((adjustment_amount >= (0)::numeric)),
    CONSTRAINT chk_credit_item_description CHECK ((length(TRIM(BOTH FROM item_description)) > 0)),
    CONSTRAINT chk_credit_item_quantity CHECK ((credited_quantity >= (0)::numeric)),
    CONSTRAINT chk_credit_item_unit_amount CHECK ((credited_unit_amount >= (0)::numeric)),
    CONSTRAINT chk_credit_item_value CHECK (((credited_quantity > (0)::numeric) OR (adjustment_amount > (0)::numeric)))
);

ALTER TABLE finance.supplier_credit_note_items OWNER TO postgres;

ALTER TABLE finance.supplier_credit_note_items ALTER COLUMN credit_note_item_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME finance.supplier_credit_note_items_credit_note_item_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);
