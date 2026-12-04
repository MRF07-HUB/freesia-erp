CREATE TABLE finance.bank_statements (
    bank_statement_id integer NOT NULL,
    bank_account_id integer NOT NULL,
    statement_reference character varying(100) NOT NULL,
    statement_start_date date NOT NULL,
    statement_end_date date NOT NULL,
    opening_balance numeric(14,2) NOT NULL,
    closing_balance numeric(14,2) NOT NULL,
    uploaded_file_location text,
    uploaded_by integer NOT NULL,
    uploaded_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    statement_status character varying(20) DEFAULT 'Uploaded'::character varying NOT NULL,
    CONSTRAINT chk_bank_statement_dates CHECK ((statement_end_date >= statement_start_date)),
    CONSTRAINT chk_bank_statement_status CHECK (((statement_status)::text = ANY ((ARRAY['Uploaded'::character varying, 'Under Review'::character varying, 'Reconciled'::character varying, 'Discrepancy'::character varying])::text[])))
);

ALTER TABLE finance.bank_statements OWNER TO postgres;

ALTER TABLE finance.bank_statements ALTER COLUMN bank_statement_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME finance.bank_statements_bank_statement_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);