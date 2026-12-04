CREATE TABLE finance.chart_of_accounts (
    account_id integer NOT NULL,
    account_code character varying(20) NOT NULL,
    account_name character varying(150) NOT NULL,
    account_type character varying(20) NOT NULL,
    parent_account_id integer,
    account_description text,
    is_control_account boolean DEFAULT false NOT NULL,
    is_active boolean DEFAULT true NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_account_code CHECK ((length(TRIM(BOTH FROM account_code)) > 0)),
    CONSTRAINT chk_account_name CHECK ((length(TRIM(BOTH FROM account_name)) > 0)),
    CONSTRAINT chk_account_not_own_parent CHECK (((parent_account_id IS NULL) OR (parent_account_id <> account_id))),
    CONSTRAINT chk_account_type CHECK (((account_type)::text = ANY ((ARRAY['Asset'::character varying, 'Liability'::character varying, 'Equity'::character varying, 'Income'::character varying, 'Expense'::character varying])::text[])))
);

ALTER TABLE finance.chart_of_accounts OWNER TO postgres;

ALTER TABLE finance.chart_of_accounts ALTER COLUMN account_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME finance.chart_of_accounts_account_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);