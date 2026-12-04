CREATE TABLE finance.cash_deposits (
    cash_deposit_id integer NOT NULL,
    deposit_reference character varying(50) NOT NULL,
    reconciliation_id integer NOT NULL,
    bank_account_id integer NOT NULL,
    deposit_amount numeric(14,2) NOT NULL,
    deposit_date date NOT NULL,
    bank_transaction_id integer,
    deposited_by integer NOT NULL,
    verified_by integer,
    deposit_status character varying(20) DEFAULT 'Pending'::character varying NOT NULL,
    deposit_notes text,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_cash_deposit_amount CHECK ((deposit_amount > (0)::numeric)),
    CONSTRAINT chk_cash_deposit_status CHECK (((deposit_status)::text = ANY ((ARRAY['Pending'::character varying, 'Deposited'::character varying, 'Verified'::character varying, 'Rejected'::character varying])::text[])))
);

ALTER TABLE finance.cash_deposits OWNER TO postgres;

ALTER TABLE finance.cash_deposits ALTER COLUMN cash_deposit_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME finance.cash_deposits_cash_deposit_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);