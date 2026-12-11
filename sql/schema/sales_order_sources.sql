CREATE TABLE sales.order_sources (
    order_source_id integer NOT NULL,
    order_id integer NOT NULL,
    source_channel character varying(30) NOT NULL,
    referral_details character varying(200),
    recorded_by integer NOT NULL,
    recorded_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_order_source_channel CHECK (((source_channel)::text = ANY ((ARRAY['WhatsApp'::character varying, 'Phone'::character varying, 'Referral'::character varying, 'Repeat Customer'::character varying, 'Other'::character varying])::text[])))
);

ALTER TABLE sales.order_sources OWNER TO postgres;

ALTER TABLE sales.order_sources ALTER COLUMN order_source_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME sales.order_sources_order_source_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);