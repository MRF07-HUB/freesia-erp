CREATE TABLE finance.supplier_documents (
    supplier_document_id integer NOT NULL,
    supplier_id integer NOT NULL,
    document_type character varying(50) NOT NULL,
    document_reference character varying(100),
    document_name character varying(200) NOT NULL,
    file_location text NOT NULL,
    issue_date date,
    expiry_date date,
    verification_status character varying(20) DEFAULT 'Pending'::character varying NOT NULL,
    verified_by integer,
    verification_date timestamp with time zone,
    uploaded_by integer NOT NULL,
    uploaded_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    document_notes text,
    CONSTRAINT chk_supplier_document_dates CHECK (((expiry_date IS NULL) OR (issue_date IS NULL) OR (expiry_date >= issue_date))),
    CONSTRAINT chk_supplier_document_location CHECK ((length(TRIM(BOTH FROM file_location)) > 0)),
    CONSTRAINT chk_supplier_document_name CHECK ((length(TRIM(BOTH FROM document_name)) > 0)),
    CONSTRAINT chk_supplier_document_status CHECK (((verification_status)::text = ANY ((ARRAY['Pending'::character varying, 'Verified'::character varying, 'Rejected'::character varying, 'Expired'::character varying])::text[])))
);

ALTER TABLE finance.supplier_documents OWNER TO postgres;

ALTER TABLE finance.supplier_documents ALTER COLUMN supplier_document_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME finance.supplier_documents_supplier_document_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);