
CREATE TABLE sales.customers (
    customer_id integer NOT NULL,
    customer_name character varying(150) NOT NULL,
    customer_type character varying(20) DEFAULT 'Individual'::character varying NOT NULL,
    email character varying(150),
    customer_status character varying(20) DEFAULT 'Active'::character varying NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    created_by integer,
    updated_by integer,
    CONSTRAINT chk_customer_name CHECK ((length(TRIM(BOTH FROM customer_name)) > 0)),
    CONSTRAINT chk_customer_status CHECK (((customer_status)::text = ANY ((ARRAY['Active'::character varying, 'Inactive'::character varying])::text[]))),
    CONSTRAINT chk_customer_type CHECK (((customer_type)::text = ANY ((ARRAY['Individual'::character varying, 'Business'::character varying])::text[])))
);
