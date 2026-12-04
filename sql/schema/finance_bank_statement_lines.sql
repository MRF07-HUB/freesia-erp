CREATE TABLE finance.bank_statement_lines (
    statement_line_id integer NOT NULL,
    bank_statement_id integer NOT NULL,
    transaction_date date NOT NULL,
    bank_reference character varying(150),
    transaction_description text NOT NULL,
    debit_amount numeric(14,2) DEFAULT 0 NOT NULL,
    credit_amount numeric(14,2) DEFAULT 0 NOT NULL,
    statement_balance numeric(14,2),
    matched_bank_transaction_id integer,
    matching_status character varying(20) DEFAULT 'Unmatched'::character varying NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_statement_line_amounts CHECK ((((debit_amount > (0)::numeric) AND (credit_amount = (0)::numeric)) OR ((credit_amount > (0)::numeric) AND (debit_amount = (0)::numeric)))),
    CONSTRAINT chk_statement_line_balance CHECK (((statement_balance IS NULL) OR (statement_balance >= (0)::numeric))),
    CONSTRAINT chk_statement_line_description CHECK ((length(TRIM(BOTH FROM transaction_description)) > 0)),
    CONSTRAINT chk_statement_line_matching_status CHECK (((matching_status)::text = ANY ((ARRAY['Unmatched'::character varying, 'Matched'::character varying, 'Missing in ERP'::character varying, 'Duplicate'::character varying, 'Under Investigation'::character varying])::text[])))
);

ALTER TABLE finance.bank_statement_lines OWNER TO postgres;

ALTER TABLE finance.bank_statement_lines ALTER COLUMN statement_line_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME finance.bank_statement_lines_statement_line_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);