CREATE TABLE finance.currencies (
    currency_id integer NOT NULL,
    currency_code character varying(3) NOT NULL,
    currency_name character varying(100) NOT NULL,
    currency_symbol character varying(10),
    is_base_currency boolean DEFAULT false NOT NULL,
    is_active boolean DEFAULT true NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_currency_code CHECK (((length(TRIM(BOTH FROM currency_code)) = 3) AND ((currency_code)::text = upper((currency_code)::text)))),
    CONSTRAINT chk_currency_name CHECK ((length(TRIM(BOTH FROM currency_name)) > 0))
);

ALTER TABLE finance.currencies OWNER TO postgres;

ALTER TABLE finance.currencies ALTER COLUMN currency_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME finance.currencies_currency_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);