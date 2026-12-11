CREATE TABLE sales.customer_complaints (
    complaint_id integer NOT NULL,
    order_id integer NOT NULL,
    customer_id integer NOT NULL,
    complaint_category character varying(40) NOT NULL,
    complaint_description text NOT NULL,
    complaint_status character varying(20) DEFAULT 'Open'::character varying NOT NULL,
    received_by integer NOT NULL,
    assigned_to integer,
    resolution_details text,
    received_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    resolved_at timestamp with time zone,
    CONSTRAINT chk_complaint_category CHECK (((complaint_category)::text = ANY ((ARRAY['Meal Quality'::character varying, 'Packaging'::character varying, 'Quantity'::character varying, 'Delivery'::character varying, 'Other'::character varying])::text[]))),
    CONSTRAINT chk_complaint_description CHECK ((length(TRIM(BOTH FROM complaint_description)) > 0)),
    CONSTRAINT chk_complaint_status CHECK (((complaint_status)::text = ANY ((ARRAY['Open'::character varying, 'Under Investigation'::character varying, 'Resolved'::character varying, 'Closed'::character varying])::text[])))
);

ALTER TABLE sales.customer_complaints OWNER TO postgres;

ALTER TABLE sales.customer_complaints ALTER COLUMN complaint_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME sales.customer_complaints_complaint_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);