CREATE TABLE finance.exchange_rates (
    exchange_rate_id integer NOT NULL,
    from_currency_id integer NOT NULL,
    to_currency_id integer NOT NULL,
    exchange_rate numeric(18,6) NOT NULL,
    effective_date date NOT NULL,
    expiry_date date,
    approval_status character varying(20) DEFAULT 'Pending'::character varying NOT NULL,
    entered_by integer NOT NULL,
    approved_by integer,
    approval_date timestamp with time zone,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_exchange_rate_currencies CHECK ((from_currency_id <> to_currency_id)),
    CONSTRAINT chk_exchange_rate_dates CHECK (((expiry_date IS NULL) OR (expiry_date >= effective_date))),
    CONSTRAINT chk_exchange_rate_status CHECK (((approval_status)::text = ANY ((ARRAY['Pending'::character varying, 'Approved'::character varying, 'Rejected'::character varying])::text[]))),
    CONSTRAINT chk_exchange_rate_value CHECK ((exchange_rate > (0)::numeric))
);

ALTER TABLE finance.exchange_rates OWNER TO postgres;

ALTER TABLE finance.exchange_rates ALTER COLUMN exchange_rate_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME finance.exchange_rates_exchange_rate_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);