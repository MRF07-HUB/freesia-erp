CREATE TABLE finance.bank_statement_transactions (
    bank_transaction_id integer NOT NULL,
    bank_account_reference character varying(50) NOT NULL,
    statement_reference character varying(100) NOT NULL,
    transaction_reference character varying(100),
    transaction_date date NOT NULL,
    transaction_description text,
    transaction_type character varying(20) NOT NULL,
    transaction_amount numeric(14,2) NOT NULL,
    reconciliation_status character varying(20) DEFAULT 'Unmatched'::character varying NOT NULL,
    imported_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_bank_reconciliation_status CHECK (((reconciliation_status)::text = ANY ((ARRAY['Unmatched'::character varying, 'Matched'::character varying, 'Discrepancy'::character varying, 'Excluded'::character varying])::text[]))),
    CONSTRAINT chk_bank_transaction_amount CHECK ((transaction_amount > (0)::numeric)),
    CONSTRAINT chk_bank_transaction_type CHECK (((transaction_type)::text = ANY ((ARRAY['Credit'::character varying, 'Debit'::character varying])::text[])))
);

ALTER TABLE finance.bank_statement_transactions OWNER TO postgres;

CREATE SEQUENCE finance.bank_statement_transactions_bank_transaction_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;