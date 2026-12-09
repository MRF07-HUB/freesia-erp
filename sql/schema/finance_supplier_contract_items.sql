
CREATE TABLE finance.supplier_contract_items (
    contract_item_id integer NOT NULL,
    contract_id integer NOT NULL,
    item_description character varying(200) NOT NULL,
    agreed_unit_price numeric(14,2) NOT NULL,
    unit_of_measure character varying(30) NOT NULL,
    minimum_order_quantity numeric(14,3),
    maximum_order_quantity numeric(14,3),
    item_notes text,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_contract_item_description CHECK ((length(TRIM(BOTH FROM item_description)) > 0)),
    CONSTRAINT chk_contract_item_price CHECK ((agreed_unit_price >= (0)::numeric)),
    CONSTRAINT chk_contract_item_unit CHECK ((length(TRIM(BOTH FROM unit_of_measure)) > 0)),
    CONSTRAINT chk_contract_maximum_quantity CHECK (((maximum_order_quantity IS NULL) OR (maximum_order_quantity > (0)::numeric))),
    CONSTRAINT chk_contract_minimum_quantity CHECK (((minimum_order_quantity IS NULL) OR (minimum_order_quantity > (0)::numeric))),
    CONSTRAINT chk_contract_quantity_range CHECK (((minimum_order_quantity IS NULL) OR (maximum_order_quantity IS NULL) OR (maximum_order_quantity >= minimum_order_quantity)))
);

ALTER TABLE finance.supplier_contract_items OWNER TO postgres;

ALTER TABLE finance.supplier_contract_items ALTER COLUMN contract_item_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME finance.supplier_contract_items_contract_item_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);
