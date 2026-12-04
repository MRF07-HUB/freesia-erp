CREATE TABLE finance.bank_statement_closure_cycles (
    closure_cycle_id integer NOT NULL,
    closure_id integer NOT NULL,
    cycle_number integer NOT NULL,
    statement_reference character varying(100) NOT NULL,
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
    CONSTRAINT chk_closure_cycle_number CHECK ((cycle_number > 1)),
    CONSTRAINT chk_closure_cycle_reconciled CHECK (((total_transactions = matched_transactions) AND (discrepancy_transactions = 0) AND (unmatched_transactions = 0)))
);

ALTER TABLE finance.bank_statement_closure_cycles OWNER TO postgres;

CREATE SEQUENCE finance.bank_statement_closure_cycles_closure_cycle_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;