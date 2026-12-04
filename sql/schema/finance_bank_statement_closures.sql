CREATE TABLE finance.bank_statement_closures (
    closure_id integer NOT NULL,
    statement_reference character varying(100) NOT NULL,
    bank_account_reference character varying(50) NOT NULL,
    closure_status character varying(20) DEFAULT 'Closed'::character varying NOT NULL,
    total_transactions integer NOT NULL,
    matched_transactions integer NOT NULL,
    discrepancy_transactions integer NOT NULL,
    unmatched_transactions integer NOT NULL,
    total_debits numeric(14,2) NOT NULL,
    total_credits numeric(14,2) NOT NULL,
    net_bank_movement numeric(14,2) NOT NULL,
    closed_by integer NOT NULL,
    closure_notes text,
    closed_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_statement_closure_counts CHECK (((total_transactions >= 0) AND (matched_transactions >= 0) AND (discrepancy_transactions >= 0) AND (unmatched_transactions >= 0))),
    CONSTRAINT chk_statement_closure_status CHECK (((closure_status)::text = ANY ((ARRAY['Closed'::character varying, 'Reopened'::character varying])::text[])))
);

ALTER TABLE finance.bank_statement_closures OWNER TO postgres;

CREATE SEQUENCE finance.bank_statement_closures_closure_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;