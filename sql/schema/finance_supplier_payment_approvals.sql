CREATE TABLE finance.supplier_payment_approvals (
    approval_id integer NOT NULL,
    supplier_payment_id integer NOT NULL,
    approval_status character varying(20) NOT NULL,
    action_by integer NOT NULL,
    action_date timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    approval_comments text,
    CONSTRAINT chk_supplier_payment_approval_status CHECK (((approval_status)::text = ANY ((ARRAY['Approved'::character varying, 'Rejected'::character varying, 'Returned for Revision'::character varying])::text[])))
);

ALTER TABLE finance.supplier_payment_approvals OWNER TO postgres;

ALTER TABLE finance.supplier_payment_approvals ALTER COLUMN approval_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME finance.supplier_payment_approvals_approval_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);