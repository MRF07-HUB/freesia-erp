CREATE TABLE finance.suppliers (
    supplier_id integer NOT NULL,
    supplier_reference character varying(50) NOT NULL,
    supplier_name character varying(150) NOT NULL,
    supplier_type character varying(30) DEFAULT 'Individual'::character varying NOT NULL,
    contact_person character varying(150),
    phone_number character varying(30),
    email character varying(150),
    address text,
    city character varying(100),
    state character varying(100),
    country character varying(100) DEFAULT 'Nigeria'::character varying NOT NULL,
    currency_id integer NOT NULL,
    payment_terms character varying(100),
    supplier_status character varying(20) DEFAULT 'Active'::character varying NOT NULL,
    created_by integer NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_supplier_name CHECK ((length(TRIM(BOTH FROM supplier_name)) > 0)),
    CONSTRAINT chk_supplier_status CHECK (((supplier_status)::text = ANY ((ARRAY['Active'::character varying, 'Inactive'::character varying, 'Blacklisted'::character varying])::text[]))),
    CONSTRAINT chk_supplier_type CHECK (((supplier_type)::text = ANY ((ARRAY['Individual'::character varying, 'Business'::character varying])::text[])))
);

ALTER TABLE finance.suppliers OWNER TO postgres;

ALTER TABLE finance.suppliers ALTER COLUMN supplier_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME finance.suppliers_supplier_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);