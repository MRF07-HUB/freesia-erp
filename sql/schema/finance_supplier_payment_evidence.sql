CREATE TABLE finance.supplier_payment_evidence (
    evidence_id integer NOT NULL,
    supplier_payment_id integer NOT NULL,
    evidence_type character varying(30) NOT NULL,
    evidence_reference character varying(100),
    file_name character varying(255),
    file_location text,
    uploaded_by integer NOT NULL,
    uploaded_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    evidence_notes text,
    CONSTRAINT chk_supplier_payment_evidence_source CHECK (((evidence_reference IS NOT NULL) OR (file_location IS NOT NULL))),
    CONSTRAINT chk_supplier_payment_evidence_type CHECK (((evidence_type)::text = ANY ((ARRAY['Bank Transfer Receipt'::character varying, 'Bank Confirmation'::character varying, 'Other'::character varying])::text[])))
);

ALTER TABLE finance.supplier_payment_evidence OWNER TO postgres;

ALTER TABLE finance.supplier_payment_evidence ALTER COLUMN evidence_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME finance.supplier_payment_evidence_evidence_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);