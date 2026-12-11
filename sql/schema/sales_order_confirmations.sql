CREATE TABLE sales.order_confirmations (
    confirmation_id integer NOT NULL,
    order_id integer NOT NULL,
    confirmed_by integer NOT NULL,
    confirmation_status character varying(20) DEFAULT 'Pending'::character varying NOT NULL,
    confirmed_total numeric(14,2),
    confirmation_notes text,
    confirmed_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_confirmation_status CHECK (((confirmation_status)::text = ANY ((ARRAY['Pending'::character varying, 'Confirmed'::character varying, 'Rejected'::character varying])::text[]))),
    CONSTRAINT chk_confirmed_total CHECK (((confirmed_total IS NULL) OR (confirmed_total >= (0)::numeric)))
);

ALTER TABLE sales.order_confirmations OWNER TO postgres;

ALTER TABLE sales.order_confirmations ALTER COLUMN confirmation_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME sales.order_confirmations_confirmation_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);