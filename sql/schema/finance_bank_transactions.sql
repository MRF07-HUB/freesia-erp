CREATE TABLE finance.bank_transactions (
    bank_transaction_id integer NOT NULL,
    bank_account_id integer NOT NULL,
    transaction_reference character varying(100) NOT NULL,
    transaction_date date NOT NULL,
    transaction_type character varying(20) NOT NULL,
    transaction_description text NOT NULL,
    transaction_amount numeric(14,2) NOT NULL,
    currency_code character varying(3) DEFAULT 'NGN'::character varying NOT NULL,
    source_type character varying(40),
    recorded_by integer NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_bank_transaction_amount CHECK ((transaction_amount > (0)::numeric)),
    CONSTRAINT chk_bank_transaction_description CHECK ((length(TRIM(BOTH FROM transaction_description)) > 0)),
    CONSTRAINT chk_bank_transaction_type CHECK (((transaction_type)::text = ANY ((ARRAY['Credit'::character varying, 'Debit'::character varying])::text[])))
);

ALTER TABLE finance.bank_transactions OWNER TO postgres;

ALTER TABLE finance.bank_transactions ALTER COLUMN bank_transaction_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME finance.bank_transactions_bank_transaction_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);