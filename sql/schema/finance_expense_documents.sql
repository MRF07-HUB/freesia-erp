CREATE TABLE finance.expense_documents (
    expense_document_id integer NOT NULL,
    expense_request_id integer NOT NULL,
    expense_payment_id integer,
    document_type character varying(40) NOT NULL,
    document_name character varying(200) NOT NULL,
    file_location text NOT NULL,
    uploaded_by integer NOT NULL,
    uploaded_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    document_notes text,
    CONSTRAINT chk_expense_document_location CHECK ((length(TRIM(BOTH FROM file_location)) > 0)),
    CONSTRAINT chk_expense_document_name CHECK ((length(TRIM(BOTH FROM document_name)) > 0)),
    CONSTRAINT chk_expense_document_type CHECK (((document_type)::text = ANY ((ARRAY['Quotation'::character varying, 'Supplier Invoice'::character varying, 'Receipt'::character varying, 'Payment Evidence'::character varying, 'Other'::character varying])::text[])))
);

ALTER TABLE finance.expense_documents OWNER TO postgres;

ALTER TABLE finance.expense_documents ALTER COLUMN expense_document_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME finance.expense_documents_expense_document_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);