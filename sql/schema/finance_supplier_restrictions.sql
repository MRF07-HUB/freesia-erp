CREATE TABLE finance.supplier_restrictions (
    restriction_id integer NOT NULL,
    supplier_id integer NOT NULL,
    restriction_reference character varying(50) NOT NULL,
    restriction_type character varying(20) NOT NULL,
    restriction_reason text NOT NULL,
    effective_date date DEFAULT CURRENT_DATE NOT NULL,
    review_date date,
    restriction_status character varying(20) DEFAULT 'Pending Approval'::character varying NOT NULL,
    requested_by integer NOT NULL,
    approved_by integer,
    approval_date timestamp with time zone,
    reinstated_by integer,
    reinstatement_date timestamp with time zone,
    management_comments text,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_supplier_restriction_reason CHECK ((length(TRIM(BOTH FROM restriction_reason)) > 0)),
    CONSTRAINT chk_supplier_restriction_review_date CHECK (((review_date IS NULL) OR (review_date >= effective_date))),
    CONSTRAINT chk_supplier_restriction_status CHECK (((restriction_status)::text = ANY ((ARRAY['Pending Approval'::character varying, 'Active'::character varying, 'Under Review'::character varying, 'Lifted'::character varying, 'Rejected'::character varying])::text[]))),
    CONSTRAINT chk_supplier_restriction_type CHECK (((restriction_type)::text = ANY ((ARRAY['Temporary Suspension'::character varying, 'Permanent Blacklist'::character varying])::text[])))
);

ALTER TABLE finance.supplier_restrictions OWNER TO postgres;

ALTER TABLE finance.supplier_restrictions ALTER COLUMN restriction_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME finance.supplier_restrictions_restriction_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);