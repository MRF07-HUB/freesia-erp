
CREATE TABLE finance.purchase_requests (
    purchase_request_id integer NOT NULL,
    request_reference character varying(50) NOT NULL,
    department_id integer NOT NULL,
    requested_by integer NOT NULL,
    request_date timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    required_date date,
    request_reason text NOT NULL,
    priority_level character varying(20) DEFAULT 'Normal'::character varying NOT NULL,
    approval_status character varying(20) DEFAULT 'Pending'::character varying NOT NULL,
    approved_by integer,
    approval_date timestamp with time zone,
    approval_comments text,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_purchase_request_priority CHECK (((priority_level)::text = ANY ((ARRAY['Low'::character varying, 'Normal'::character varying, 'High'::character varying, 'Urgent'::character varying])::text[]))),
    CONSTRAINT chk_purchase_request_reason CHECK ((length(TRIM(BOTH FROM request_reason)) > 0)),
    CONSTRAINT chk_purchase_request_status CHECK (((approval_status)::text = ANY ((ARRAY['Pending'::character varying, 'Approved'::character varying, 'Rejected'::character varying, 'Cancelled'::character varying])::text[])))
);

ALTER TABLE finance.purchase_requests OWNER TO postgres;

ALTER TABLE finance.purchase_requests ALTER COLUMN purchase_request_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME finance.purchase_requests_purchase_request_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);
