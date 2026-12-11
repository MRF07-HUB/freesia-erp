CREATE TABLE sales.order_delivery_addresses (
    order_delivery_address_id integer NOT NULL,
    order_id integer NOT NULL,
    address_label character varying(50),
    contact_person character varying(150),
    contact_phone character varying(20),
    address_line text NOT NULL,
    city character varying(100) NOT NULL,
    state character varying(100),
    country character varying(100) NOT NULL,
    delivery_instructions text,
    captured_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_order_delivery_address CHECK ((length(TRIM(BOTH FROM address_line)) > 0)),
    CONSTRAINT chk_order_delivery_city CHECK ((length(TRIM(BOTH FROM city)) > 0))
);

ALTER TABLE sales.order_delivery_addresses OWNER TO postgres;

ALTER TABLE sales.order_delivery_addresses ALTER COLUMN order_delivery_address_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME sales.order_delivery_addresses_order_delivery_address_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);