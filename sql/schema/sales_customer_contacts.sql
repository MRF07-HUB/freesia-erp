CREATE TABLE sales.customer_contacts (
    contact_id integer NOT NULL,
    customer_id integer NOT NULL,
    contact_type character varying(20) DEFAULT 'Phone'::character varying NOT NULL,
    contact_value character varying(150) NOT NULL,
    is_primary boolean DEFAULT false NOT NULL,
    is_active boolean DEFAULT true NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    created_by integer,
    CONSTRAINT chk_contact_type CHECK (((contact_type)::text = ANY ((ARRAY['Phone'::character varying, 'Email'::character varying, 'WhatsApp'::character varying])::text[]))),
    CONSTRAINT chk_contact_value CHECK ((length(TRIM(BOTH FROM contact_value)) > 0))
);

ALTER TABLE sales.customer_contacts OWNER TO postgres;

ALTER TABLE sales.customer_contacts ALTER COLUMN contact_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME sales.customer_contacts_contact_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);