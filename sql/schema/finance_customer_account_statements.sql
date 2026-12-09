CREATE TABLE finance.customer_account_statements (
    statement_id integer NOT NULL,
    statement_reference character varying(50) NOT NULL,
    customer_id integer NOT NULL,
    period_start date NOT NULL,
    period_end date NOT NULL,
    opening_balance numeric(14,2) DEFAULT 0 NOT NULL,
    total_invoices numeric(14,2) DEFAULT 0 NOT NULL,
    total_payments numeric(14,2) DEFAULT 0 NOT NULL,
    total_refunds numeric(14,2) DEFAULT 0 NOT NULL,
    closing_balance numeric(14,2) DEFAULT 0 NOT NULL,
    generated_by integer NOT NULL,
    generated_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_statement_period CHECK ((period_end >= period_start))
);

ALTER TABLE finance.customer_account_statements OWNER TO postgres;

ALTER TABLE finance.customer_account_statements ALTER COLUMN statement_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME finance.customer_account_statements_statement_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);