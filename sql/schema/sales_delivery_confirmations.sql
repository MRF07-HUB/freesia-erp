CREATE TABLE sales.delivery_confirmations (
    confirmation_id integer NOT NULL,
    delivery_id integer NOT NULL,
    confirmation_source character varying(20) NOT NULL,
    confirmed_by_name character varying(150),
    confirmation_reference character varying(150),
    confirmation_date timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    confirmation_notes text,
    recorded_by integer NOT NULL,
    CONSTRAINT chk_delivery_confirmation_source CHECK (((confirmation_source)::text = ANY ((ARRAY['Carrier'::character varying, 'Customer'::character varying])::text[])))
);

ALTER TABLE sales.delivery_confirmations OWNER TO postgres;

ALTER TABLE sales.delivery_confirmations ALTER COLUMN confirmation_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME sales.delivery_confirmations_confirmation_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);