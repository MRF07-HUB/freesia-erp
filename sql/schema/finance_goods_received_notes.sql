CREATE TABLE finance.goods_received_notes (
    grn_id integer NOT NULL,
    grn_reference character varying(50) NOT NULL,
    purchase_order_id integer NOT NULL,
    supplier_id integer NOT NULL,
    received_date timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    received_by integer NOT NULL,
    delivery_note_reference character varying(100),
    inspection_status character varying(20) DEFAULT 'Pending'::character varying NOT NULL,
    grn_status character varying(20) DEFAULT 'Draft'::character varying NOT NULL,
    inspection_notes text,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_grn_inspection_status CHECK (((inspection_status)::text = ANY ((ARRAY['Pending'::character varying, 'Passed'::character varying, 'Failed'::character varying, 'Partially Passed'::character varying])::text[]))),
    CONSTRAINT chk_grn_status CHECK (((grn_status)::text = ANY ((ARRAY['Draft'::character varying, 'Under Inspection'::character varying, 'Accepted'::character varying, 'Partially Accepted'::character varying, 'Rejected'::character varying, 'Cancelled'::character varying])::text[])))
);

ALTER TABLE finance.goods_received_notes OWNER TO postgres;

ALTER TABLE finance.goods_received_notes ALTER COLUMN grn_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME finance.goods_received_notes_grn_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);