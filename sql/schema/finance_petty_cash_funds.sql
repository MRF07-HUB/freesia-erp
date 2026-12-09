
CREATE TABLE finance.petty_cash_funds (
    petty_cash_fund_id integer NOT NULL,
    fund_reference character varying(50) NOT NULL,
    fund_name character varying(100) NOT NULL,
    fund_location character varying(150),
    opening_balance numeric(14,2) DEFAULT 0 NOT NULL,
    current_balance numeric(14,2) DEFAULT 0 NOT NULL,
    currency_code character varying(3) DEFAULT 'NGN'::character varying NOT NULL,
    custodian_employee_id integer NOT NULL,
    fund_status character varying(20) DEFAULT 'Active'::character varying NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_petty_cash_currency CHECK ((length(TRIM(BOTH FROM currency_code)) = 3)),
    CONSTRAINT chk_petty_cash_current_balance CHECK ((current_balance >= (0)::numeric)),
    CONSTRAINT chk_petty_cash_fund_name CHECK ((length(TRIM(BOTH FROM fund_name)) > 0)),
    CONSTRAINT chk_petty_cash_opening_balance CHECK ((opening_balance >= (0)::numeric)),
    CONSTRAINT chk_petty_cash_status CHECK (((fund_status)::text = ANY ((ARRAY['Active'::character varying, 'Inactive'::character varying, 'Closed'::character varying])::text[])))
);

ALTER TABLE finance.petty_cash_funds OWNER TO postgres;

ALTER TABLE finance.petty_cash_funds ALTER COLUMN petty_cash_fund_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME finance.petty_cash_funds_petty_cash_fund_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);
