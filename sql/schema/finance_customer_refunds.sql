CREATE TABLE finance.customer_refunds (
    refund_id integer NOT NULL,
    refund_reference character varying(50) NOT NULL,
    payment_id integer NOT NULL,
    invoice_id integer NOT NULL,
    customer_id integer NOT NULL,
    refund_amount numeric(14,2) NOT NULL,
    refund_reason text NOT NULL,
    refund_status character varying(20) DEFAULT 'Pending'::character varying NOT NULL,
    requested_by integer NOT NULL,
    reviewed_by integer,
    approved_by integer,
    request_date timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    approval_date timestamp with time zone,
    refund_date date,
    refund_notes text,
    CONSTRAINT chk_customer_refund_amount CHECK ((refund_amount > (0)::numeric)),
    CONSTRAINT chk_customer_refund_reason CHECK ((length(TRIM(BOTH FROM refund_reason)) > 0)),
    CONSTRAINT chk_customer_refund_status CHECK (((refund_status)::text = ANY ((ARRAY['Pending'::character varying, 'Under Review'::character varying, 'Approved'::character varying, 'Rejected'::character varying, 'Processed'::character varying])::text[])))
);

ALTER TABLE finance.customer_refunds OWNER TO postgres;

ALTER TABLE finance.customer_refunds ALTER COLUMN refund_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME finance.customer_refunds_refund_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);