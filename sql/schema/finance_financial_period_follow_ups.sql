CREATE TABLE finance.financial_period_follow_ups (
    follow_up_id integer NOT NULL,
    period_closure_id integer NOT NULL,
    follow_up_reference character varying(50) NOT NULL,
    control_reference character varying(30),
    issue_title character varying(150) NOT NULL,
    issue_description text NOT NULL,
    priority character varying(20) DEFAULT 'Medium'::character varying NOT NULL,
    follow_up_status character varying(20) DEFAULT 'Open'::character varying NOT NULL,
    assigned_to integer NOT NULL,
    raised_by integer NOT NULL,
    due_date date,
    resolution_notes text,
    resolution_evidence_reference character varying(100),
    resolved_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    reopening_reason text,
    CONSTRAINT chk_follow_up_resolution_evidence CHECK ((((follow_up_status)::text <> ALL ((ARRAY['Resolved'::character varying, 'Closed'::character varying])::text[])) OR ((NULLIF(TRIM(BOTH FROM resolution_notes), ''::text) IS NOT NULL) AND (NULLIF(TRIM(BOTH FROM resolution_evidence_reference), ''::text) IS NOT NULL) AND (resolved_at IS NOT NULL)))),
    CONSTRAINT financial_period_follow_ups_follow_up_status_check CHECK (((follow_up_status)::text = ANY ((ARRAY['Open'::character varying, 'In Progress'::character varying, 'Resolved'::character varying, 'Closed'::character varying, 'Deferred'::character varying])::text[]))),
    CONSTRAINT financial_period_follow_ups_priority_check CHECK (((priority)::text = ANY ((ARRAY['Low'::character varying, 'Medium'::character varying, 'High'::character varying, 'Critical'::character varying])::text[])))
);

ALTER TABLE finance.financial_period_follow_ups OWNER TO postgres;

CREATE SEQUENCE finance.financial_period_follow_ups_follow_up_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;