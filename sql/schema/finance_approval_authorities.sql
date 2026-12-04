CREATE TABLE finance.approval_authorities (
    authority_id integer NOT NULL,
    employee_id integer NOT NULL,
    approval_stage character varying(30) NOT NULL,
    authorized_from date DEFAULT CURRENT_DATE NOT NULL,
    authorized_until date,
    granted_by integer NOT NULL,
    authorization_reference character varying(100),
    authority_notes text NOT NULL,
    is_active boolean DEFAULT true NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    period_closure_id integer,
    CONSTRAINT approval_authorities_approval_stage_check CHECK (((approval_stage)::text = ANY ((ARRAY['Financial Review'::character varying, 'Management Approval'::character varying, 'Final Closure'::character varying])::text[]))),
    CONSTRAINT chk_authority_dates CHECK (((authorized_until IS NULL) OR (authorized_until >= authorized_from))),
    CONSTRAINT chk_authority_notes CHECK ((length(TRIM(BOTH FROM authority_notes)) > 0))
);

ALTER TABLE finance.approval_authorities OWNER TO postgres;

CREATE SEQUENCE finance.approval_authorities_authority_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;