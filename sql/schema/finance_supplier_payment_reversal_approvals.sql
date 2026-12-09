CREATE TABLE finance.supplier_payment_reversal_approvals (
    reversal_approval_id integer NOT NULL,
    reversal_id integer NOT NULL,
    approval_status character varying(30) NOT NULL,
    action_by integer NOT NULL,
    action_date timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    approval_comments text,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_reversal_approval_status CHECK (((approval_status)::text = ANY ((ARRAY['Approved'::character varying, 'Rejected'::character varying, 'Returned for Revision'::character varying])::text[])))
);

ALTER TABLE finance.supplier_payment_reversal_approvals OWNER TO postgres;

CREATE SEQUENCE finance.supplier_payment_reversal_approvals_reversal_approval_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;