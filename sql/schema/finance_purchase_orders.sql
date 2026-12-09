
CREATE TABLE finance.purchase_orders (
    purchase_order_id integer NOT NULL,
    purchase_order_reference character varying(50) NOT NULL,
    purchase_request_id integer NOT NULL,
    supplier_id integer NOT NULL,
    selection_id integer,
    order_date date DEFAULT CURRENT_DATE NOT NULL,
    expected_delivery_date date,
    currency_id integer NOT NULL,
    order_total numeric(14,2) NOT NULL,
    payment_terms text,
    delivery_address text,
    purchase_order_status character varying(25) DEFAULT 'Draft'::character varying NOT NULL,
    prepared_by integer NOT NULL,
    approved_by integer,
    approval_date timestamp with time zone,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_purchase_order_status CHECK (((purchase_order_status)::text = ANY ((ARRAY['Draft'::character varying, 'Pending Approval'::character varying, 'Approved'::character varying, 'Sent to Supplier'::character varying, 'Partially Received'::character varying, 'Fully Received'::character varying, 'Cancelled'::character varying, 'Closed'::character varying])::text[]))),
    CONSTRAINT chk_purchase_order_total CHECK ((order_total >= (0)::numeric))
);

ALTER TABLE finance.purchase_orders OWNER TO postgres;

ALTER TABLE finance.purchase_orders ALTER COLUMN purchase_order_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME finance.purchase_orders_purchase_order_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);
