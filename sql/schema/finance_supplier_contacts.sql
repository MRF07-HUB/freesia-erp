
CREATE TABLE finance.supplier_contacts (
    supplier_contact_id integer NOT NULL,
    supplier_id integer NOT NULL,
    contact_person character varying(150),
    contact_type character varying(20) NOT NULL,
    contact_value character varying(150) NOT NULL,
    job_title character varying(100),
    is_primary boolean DEFAULT false NOT NULL,
    is_active boolean DEFAULT true NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_supplier_contact_type CHECK (((contact_type)::text = ANY ((ARRAY['Phone'::character varying, 'Email'::character varying, 'WhatsApp'::character varying, 'Other'::character varying])::text[]))),
    CONSTRAINT chk_supplier_contact_value CHECK ((length(TRIM(BOTH FROM contact_value)) > 0))
);

ALTER TABLE finance.supplier_contacts OWNER TO postgres;

ALTER TABLE finance.supplier_contacts ALTER COLUMN supplier_contact_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME finance.supplier_contacts_supplier_contact_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);
