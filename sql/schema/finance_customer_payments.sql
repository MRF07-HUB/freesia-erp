CREATE TABLE finance.customer_payments (
    payment_id integer NOT NULL,
    payment_reference character varying(50) NOT NULL,
    invoice_id integer NOT NULL,
    customer_id integer NOT NULL,
    payment_amount numeric(14,2) NOT NULL,
    currency_code character varying(3) DEFAULT 'NGN'::character varying NOT NULL,
    payment_method character varying(30) NOT NULL,
    payment_date timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    payment_status character varying(20) DEFAULT 'Pending'::character varying NOT NULL,
    recorded_by integer NOT NULL,
    verified_by integer,
    verification_date timestamp with time zone,
    payment_notes text,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_customer_payment_amount CHECK ((payment_amount > (0)::numeric)),
    CONSTRAINT chk_customer_payment_currency CHECK ((length(TRIM(BOTH FROM currency_code)) = 3)),
    CONSTRAINT chk_customer_payment_method CHECK (((payment_method)::text = ANY ((ARRAY['Bank Transfer'::character varying, 'Cash'::character varying, 'POS/Card'::character varying])::text[]))),
    CONSTRAINT chk_customer_payment_status CHECK (((payment_status)::text = ANY ((ARRAY['Pending'::character varying, 'Verified'::character varying, 'Rejected'::character varying, 'Reversed'::character varying])::text[])))
);

ALTER TABLE finance.customer_payments OWNER TO postgres;

ALTER TABLE finance.customer_payments ALTER COLUMN payment_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME finance.customer_payments_payment_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);