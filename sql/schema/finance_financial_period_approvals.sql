CREATE TABLE finance.financial_period_approvals (
    period_approval_id integer NOT NULL,
    period_closure_id integer NOT NULL,
    approval_stage character varying(30) NOT NULL,
    approval_status character varying(20) DEFAULT 'Pending'::character varying NOT NULL,
    requested_by integer NOT NULL,
    approved_by integer,
    approval_notes text NOT NULL,
    requested_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    decided_at timestamp with time zone,
    CONSTRAINT chk_financial_period_approval_decision CHECK (((((approval_status)::text = 'Pending'::text) AND (approved_by IS NULL) AND (decided_at IS NULL)) OR (((approval_status)::text = ANY ((ARRAY['Approved'::character varying, 'Rejected'::character varying])::text[])) AND (approved_by IS NOT NULL) AND (decided_at IS NOT NULL)))),
    CONSTRAINT chk_financial_period_approval_notes CHECK ((btrim(approval_notes) <> ''::text)),
    CONSTRAINT chk_financial_period_approval_stage CHECK (((approval_stage)::text = ANY ((ARRAY['Financial Review'::character varying, 'Management Approval'::character varying, 'Final Closure'::character varying])::text[]))),
    CONSTRAINT chk_financial_period_approval_status CHECK (((approval_status)::text = ANY ((ARRAY['Pending'::character varying, 'Approved'::character varying, 'Rejected'::character varying])::text[])))
);

ALTER TABLE finance.financial_period_approvals OWNER TO postgres;

CREATE SEQUENCE finance.financial_period_approvals_period_approval_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;