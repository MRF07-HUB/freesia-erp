CREATE TABLE sales.customer_addresses (
    address_id integer NOT NULL,
    customer_id integer NOT NULL,
    address_label character varying(50),
    contact_person character varying(150),
    contact_phone character varying(20),
    address_line text NOT NULL,
    city character varying(100) NOT NULL,
    state character varying(100),
    country character varying(100) DEFAULT 'Nigeria'::character varying NOT NULL,
    delivery_instructions text,
    is_default boolean DEFAULT false NOT NULL,
    is_active boolean DEFAULT true NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    created_by integer,
    CONSTRAINT chk_address_city CHECK ((length(TRIM(BOTH FROM city)) > 0)),
    CONSTRAINT chk_address_line CHECK ((length(TRIM(BOTH FROM address_line)) > 0))
);

ALTER TABLE sales.customer_addresses OWNER TO postgres;

ALTER TABLE sales.customer_addresses ALTER COLUMN address_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME sales.customer_addresses_address_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);