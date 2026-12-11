CREATE TABLE sales.order_cancellations (
    cancellation_id integer NOT NULL,
    order_id integer NOT NULL,
    cancellation_reason text NOT NULL,
    requested_by integer NOT NULL,
    approval_status character varying(20) DEFAULT 'Pending'::character varying NOT NULL,
    approved_by integer,
    request_date timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    approval_date timestamp with time zone,
    approval_comments text,
    CONSTRAINT chk_cancellation_reason CHECK ((length(TRIM(BOTH FROM cancellation_reason)) > 0)),
    CONSTRAINT chk_cancellation_status CHECK (((approval_status)::text = ANY ((ARRAY['Pending'::character varying, 'Approved'::character varying, 'Rejected'::character varying])::text[])))
);

ALTER TABLE sales.order_cancellations OWNER TO postgres;

ALTER TABLE sales.order_cancellations ALTER COLUMN cancellation_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME sales.order_cancellations_cancellation_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);