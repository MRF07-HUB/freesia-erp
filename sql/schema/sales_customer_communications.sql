CREATE TABLE sales.customer_communications (
    communication_id integer NOT NULL,
    customer_id integer NOT NULL,
    order_id integer,
    communication_channel character varying(20) NOT NULL,
    communication_direction character varying(10) NOT NULL,
    communication_subject character varying(150),
    communication_summary text NOT NULL,
    communicated_by integer NOT NULL,
    communication_date timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    follow_up_required boolean DEFAULT false NOT NULL,
    follow_up_date date,
    CONSTRAINT chk_communication_channel CHECK (((communication_channel)::text = ANY ((ARRAY['WhatsApp'::character varying, 'Phone'::character varying])::text[]))),
    CONSTRAINT chk_communication_direction CHECK (((communication_direction)::text = ANY ((ARRAY['Incoming'::character varying, 'Outgoing'::character varying])::text[]))),
    CONSTRAINT chk_communication_summary CHECK ((length(TRIM(BOTH FROM communication_summary)) > 0))
);

ALTER TABLE sales.customer_communications OWNER TO postgres;

ALTER TABLE sales.customer_communications ALTER COLUMN communication_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME sales.customer_communications_communication_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);