CREATE TABLE sales.customer_orders (
    order_id integer NOT NULL,
    order_reference character varying(30) NOT NULL,
    customer_id integer NOT NULL,
    delivery_address_id integer,
    order_channel character varying(20) NOT NULL,
    order_date timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    expected_production_date date,
    expected_delivery_date date,
    order_status character varying(30) DEFAULT 'Pending'::character varying NOT NULL,
    order_notes text,
    created_by integer NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_order_channel CHECK (((order_channel)::text = ANY ((ARRAY['WhatsApp'::character varying, 'Phone'::character varying])::text[]))),
    CONSTRAINT chk_order_dates CHECK (((expected_delivery_date IS NULL) OR (expected_production_date IS NULL) OR (expected_delivery_date >= expected_production_date))),
    CONSTRAINT chk_order_status CHECK (((order_status)::text = ANY ((ARRAY['Pending'::character varying, 'Under Review'::character varying, 'Confirmed'::character varying, 'Awaiting Payment'::character varying, 'Ready for Production'::character varying, 'In Production'::character varying, 'Completed'::character varying, 'Cancelled'::character varying])::text[])))
);