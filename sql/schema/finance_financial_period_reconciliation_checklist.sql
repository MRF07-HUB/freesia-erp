CREATE TABLE finance.financial_period_reconciliation_checklist (
    checklist_id integer NOT NULL,
    period_closure_id integer NOT NULL,
    control_reference character varying(50) NOT NULL,
    control_name character varying(150) NOT NULL,
    control_description text,
    completion_status character varying(20) DEFAULT 'Pending'::character varying NOT NULL,
    completed_by integer,
    reviewed_by integer,
    completion_notes text,
    evidence_reference character varying(150),
    completed_at timestamp with time zone,
    reviewed_at timestamp with time zone,
    review_status character varying(20) DEFAULT 'Pending'::character varying NOT NULL,
    review_notes text,
    is_mandatory boolean DEFAULT true NOT NULL,
    CONSTRAINT chk_period_checklist_status CHECK (((completion_status)::text = ANY ((ARRAY['Pending'::character varying, 'In Progress'::character varying, 'Completed'::character varying, 'Requires Attention'::character varying, 'Not Applicable'::character varying])::text[]))),
    CONSTRAINT chk_period_control_review_status CHECK (((review_status)::text = ANY ((ARRAY['Pending'::character varying, 'Approved'::character varying, 'Rejected'::character varying])::text[])))
);

ALTER TABLE finance.financial_period_reconciliation_checklist OWNER TO postgres;

CREATE SEQUENCE finance.financial_period_reconciliation_checklist_checklist_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;