CREATE TABLE sales.order_deliveries (
    delivery_id integer NOT NULL,
    order_id integer NOT NULL,
    carrier_name character varying(150),
    carrier_reference character varying(100),
    dispatch_date timestamp with time zone,
    expected_delivery_date date,
    actual_delivery_date timestamp with time zone,
    delivery_status character varying(30) DEFAULT 'Pending'::character varying NOT NULL,
    verified_by integer,
    authorised_by integer,
    carrier_confirmation boolean DEFAULT false NOT NULL,
    customer_confirmation boolean DEFAULT false NOT NULL,
    delivery_notes text,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_delivery_status CHECK (((delivery_status)::text = ANY ((ARRAY['Pending'::character varying, 'Ready for Dispatch'::character varying, 'Dispatched'::character varying, 'In Transit'::character varying, 'Delivered'::character varying, 'Failed'::character varying, 'Returned'::character varying, 'Redelivery Required'::character varying])::text[])))
);

ALTER TABLE sales.order_deliveries OWNER TO postgres;

ALTER TABLE sales.order_deliveries ALTER COLUMN delivery_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME sales.order_deliveries_delivery_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);