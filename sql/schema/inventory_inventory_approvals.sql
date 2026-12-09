CREATE TABLE inventory.inventory_approvals (
    inventory_approval_id integer NOT NULL,
    reference_type character varying(50) NOT NULL,
    reference_id integer NOT NULL,
    approval_level integer DEFAULT 1 NOT NULL,
    approval_status character varying(20) DEFAULT 'Pending'::character varying NOT NULL,
    submitted_by integer NOT NULL,
    reviewed_by integer,
    submission_date timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    decision_date timestamp with time zone,
    approval_comments text,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_inventory_approval_level CHECK ((approval_level > 0)),
    CONSTRAINT chk_inventory_approval_status CHECK (((approval_status)::text = ANY ((ARRAY['Pending'::character varying, 'Approved'::character varying, 'Rejected'::character varying, 'Returned for Revision'::character varying, 'Cancelled'::character varying])::text[])))
);

ALTER TABLE inventory.inventory_approvals OWNER TO postgres;

ALTER TABLE inventory.inventory_approvals ALTER COLUMN inventory_approval_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME inventory.inventory_approvals_inventory_approval_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);