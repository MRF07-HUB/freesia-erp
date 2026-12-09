CREATE TABLE finance.supplier_delivery_shortages (
    shortage_id integer NOT NULL,
    purchase_order_item_id integer NOT NULL,
    grn_item_id integer,
    shortage_quantity numeric(14,3) NOT NULL,
    unit_of_measure character varying(30) NOT NULL,
    shortage_reason character varying(30) NOT NULL,
    reported_by integer NOT NULL,
    reported_date timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    resolution_status character varying(20) DEFAULT 'Outstanding'::character varying NOT NULL,
    resolution_notes text,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_shortage_quantity CHECK ((shortage_quantity > (0)::numeric)),
    CONSTRAINT chk_shortage_reason CHECK (((shortage_reason)::text = ANY ((ARRAY['Supplier Short Delivery'::character varying, 'Damaged Goods'::character varying, 'Quality Rejection'::character varying, 'Other'::character varying])::text[]))),
    CONSTRAINT chk_shortage_resolution CHECK (((resolution_status)::text = ANY ((ARRAY['Outstanding'::character varying, 'Partially Resolved'::character varying, 'Resolved'::character varying, 'Cancelled'::character varying])::text[]))),
    CONSTRAINT chk_shortage_unit CHECK ((length(TRIM(BOTH FROM unit_of_measure)) > 0))
);

ALTER TABLE finance.supplier_delivery_shortages OWNER TO postgres;

ALTER TABLE finance.supplier_delivery_shortages ALTER COLUMN shortage_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME finance.supplier_delivery_shortages_shortage_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);