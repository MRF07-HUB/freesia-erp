CREATE TABLE finance.company_bank_accounts (
    bank_account_id integer NOT NULL,
    bank_name character varying(150) NOT NULL,
    account_name character varying(150) NOT NULL,
    account_number character varying(50) NOT NULL,
    currency_code character varying(3) DEFAULT 'NGN'::character varying NOT NULL,
    opening_balance numeric(14,2) DEFAULT 0 NOT NULL,
    opening_balance_date date,
    account_status character varying(20) DEFAULT 'Active'::character varying NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_bank_account_number CHECK ((length(TRIM(BOTH FROM account_number)) > 0)),
    CONSTRAINT chk_bank_account_status CHECK (((account_status)::text = ANY ((ARRAY['Active'::character varying, 'Inactive'::character varying, 'Closed'::character varying])::text[]))),
    CONSTRAINT chk_bank_currency CHECK ((length(TRIM(BOTH FROM currency_code)) = 3)),
    CONSTRAINT chk_bank_opening_balance CHECK ((opening_balance >= (0)::numeric))
);

ALTER TABLE finance.company_bank_accounts OWNER TO postgres;

ALTER TABLE finance.company_bank_accounts ALTER COLUMN bank_account_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME finance.company_bank_accounts_bank_account_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);