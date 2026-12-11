CREATE TABLE sales.order_approvals (
    approval_id integer NOT NULL,
    order_id integer NOT NULL,
    approval_type character varying(40) NOT NULL,
    requested_by integer NOT NULL,
    approver_id integer NOT NULL,
    approval_status character varying(20) DEFAULT 'Pending'::character varying NOT NULL,
    request_reason text NOT NULL,
    approval_comments text,
    requested_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    decided_at timestamp with time zone,
    CONSTRAINT chk_order_approval_reason CHECK ((length(TRIM(BOTH FROM request_reason)) > 0)),
    CONSTRAINT chk_order_approval_status CHECK (((approval_status)::text = ANY ((ARRAY['Pending'::character varying, 'Approved'::character varying, 'Rejected'::character varying])::text[]))),
    CONSTRAINT chk_order_approval_type CHECK (((approval_type)::text = ANY ((ARRAY['Order Confirmation'::character varying, 'Modification'::character varying, 'Cancellation'::character varying, 'Price Adjustment'::character varying, 'Special Request'::character varying, 'Other'::character varying])::text[])))
);

ALTER TABLE sales.order_approvals OWNER TO postgres;

ALTER TABLE sales.order_approvals ALTER COLUMN approval_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME sales.order_approvals_approval_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);