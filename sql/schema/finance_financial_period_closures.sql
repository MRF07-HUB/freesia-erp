CREATE TABLE finance.financial_period_closures (
    period_closure_id integer NOT NULL,
    closure_reference character varying(50) NOT NULL,
    period_start date NOT NULL,
    period_end date NOT NULL,
    closure_status character varying(20) DEFAULT 'Draft'::character varying NOT NULL,
    prepared_by integer NOT NULL,
    reviewed_by integer,
    approved_by integer,
    closure_notes text,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    submitted_at timestamp with time zone,
    reviewed_at timestamp with time zone,
    approved_at timestamp with time zone,
    closed_at timestamp with time zone,
    CONSTRAINT chk_financial_period_dates CHECK ((period_end >= period_start)),
    CONSTRAINT chk_financial_period_status CHECK (((closure_status)::text = ANY ((ARRAY['Draft'::character varying, 'Under Review'::character varying, 'Approved'::character varying, 'Closed'::character varying, 'Reopened'::character varying])::text[])))
);

ALTER TABLE finance.financial_period_closures OWNER TO postgres;

CREATE SEQUENCE finance.financial_period_closures_period_closure_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;