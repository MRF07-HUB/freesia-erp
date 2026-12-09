
CREATE TABLE finance.petty_cash_claim_documents (
    document_id integer NOT NULL,
    claim_id integer NOT NULL,
    document_type character varying(40) NOT NULL,
    document_name character varying(200) NOT NULL,
    file_location text NOT NULL,
    uploaded_by integer NOT NULL,
    uploaded_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    document_notes text,
    CONSTRAINT chk_petty_claim_document_location CHECK ((length(TRIM(BOTH FROM file_location)) > 0)),
    CONSTRAINT chk_petty_claim_document_name CHECK ((length(TRIM(BOTH FROM document_name)) > 0)),
    CONSTRAINT chk_petty_claim_document_type CHECK (((document_type)::text = ANY ((ARRAY['Purchase Receipt'::character varying, 'Invoice'::character varying, 'Payment Evidence'::character varying, 'Other'::character varying])::text[])))
);

ALTER TABLE finance.petty_cash_claim_documents OWNER TO postgres;

ALTER TABLE finance.petty_cash_claim_documents ALTER COLUMN document_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME finance.petty_cash_claim_documents_document_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);
