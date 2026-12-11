CREATE TABLE sales.order_modification_requests (
    modification_id integer NOT NULL,
    order_id integer NOT NULL,
    requested_by_customer boolean DEFAULT true NOT NULL,
    modification_description text NOT NULL,
    additional_amount numeric(12,2) DEFAULT 0 NOT NULL,
    approval_status character varying(20) DEFAULT 'Pending'::character varying NOT NULL,
    requested_by_employee integer NOT NULL,
    reviewed_by integer,
    request_date timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    review_date timestamp with time zone,
    review_comments text,
    approved_fields jsonb,
    CONSTRAINT chk_modification_amount CHECK ((additional_amount >= (0)::numeric)),
    CONSTRAINT chk_modification_approved_fields CHECK (((approved_fields IS NULL) OR ((jsonb_typeof(approved_fields) = 'array'::text) AND (approved_fields <> '[]'::jsonb)))),
    CONSTRAINT chk_modification_description CHECK ((length(TRIM(BOTH FROM modification_description)) > 0)),
    CONSTRAINT chk_modification_status CHECK (((approval_status)::text = ANY ((ARRAY['Pending'::character varying, 'Approved'::character varying, 'Rejected'::character varying, 'Cancelled'::character varying])::text[])))
);

ALTER TABLE sales.order_modification_requests OWNER TO postgres;

ALTER TABLE sales.order_modification_requests ALTER COLUMN modification_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME sales.order_modification_requests_modification_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);