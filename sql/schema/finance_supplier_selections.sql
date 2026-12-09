CREATE TABLE finance.supplier_selections (
    selection_id integer NOT NULL,
    selection_reference character varying(50) NOT NULL,
    purchase_request_id integer NOT NULL,
    quotation_id integer NOT NULL,
    supplier_id integer NOT NULL,
    selection_reason text NOT NULL,
    selected_by integer NOT NULL,
    selection_date timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    selection_status character varying(20) DEFAULT 'Pending'::character varying NOT NULL,
    reviewed_by integer,
    review_date timestamp with time zone,
    review_comments text,
    CONSTRAINT chk_supplier_selection_reason CHECK ((length(TRIM(BOTH FROM selection_reason)) > 0)),
    CONSTRAINT chk_supplier_selection_status CHECK (((selection_status)::text = ANY ((ARRAY['Pending'::character varying, 'Approved'::character varying, 'Rejected'::character varying])::text[])))
);

ALTER TABLE finance.supplier_selections OWNER TO postgres;

ALTER TABLE finance.supplier_selections ALTER COLUMN selection_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME finance.supplier_selections_selection_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);