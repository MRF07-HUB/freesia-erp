CREATE TABLE finance.supplier_quotations (
    quotation_id integer NOT NULL,
    quotation_reference character varying(50) NOT NULL,
    purchase_request_id integer NOT NULL,
    supplier_id integer NOT NULL,
    quotation_date date NOT NULL,
    validity_date date,
    currency_id integer NOT NULL,
    quoted_total numeric(14,2) NOT NULL,
    delivery_period character varying(100),
    payment_terms text,
    quotation_status character varying(20) DEFAULT 'Received'::character varying NOT NULL,
    received_by integer NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_quotation_dates CHECK (((validity_date IS NULL) OR (validity_date >= quotation_date))),
    CONSTRAINT chk_quotation_status CHECK (((quotation_status)::text = ANY ((ARRAY['Received'::character varying, 'Under Review'::character varying, 'Selected'::character varying, 'Rejected'::character varying, 'Expired'::character varying])::text[]))),
    CONSTRAINT chk_quotation_total CHECK ((quoted_total >= (0)::numeric))
);

ALTER TABLE finance.supplier_quotations OWNER TO postgres;

ALTER TABLE finance.supplier_quotations ALTER COLUMN quotation_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME finance.supplier_quotations_quotation_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);