CREATE TABLE finance.bank_reconciliations (
    bank_reconciliation_id integer NOT NULL,
    reconciliation_reference character varying(50) NOT NULL,
    bank_statement_id integer NOT NULL,
    reconciliation_date date NOT NULL,
    statement_closing_balance numeric(14,2) NOT NULL,
    erp_closing_balance numeric(14,2) NOT NULL,
    balance_difference numeric(14,2) GENERATED ALWAYS AS ((statement_closing_balance - erp_closing_balance)) STORED,
    performed_by integer NOT NULL,
    reviewed_by integer,
    reconciliation_status character varying(20) DEFAULT 'Pending'::character varying NOT NULL,
    review_date timestamp with time zone,
    reconciliation_notes text,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_bank_reconciliation_balances CHECK (((statement_closing_balance >= (0)::numeric) AND (erp_closing_balance >= (0)::numeric))),
    CONSTRAINT chk_bank_reconciliation_status CHECK (((reconciliation_status)::text = ANY ((ARRAY['Pending'::character varying, 'In Progress'::character varying, 'Reconciled'::character varying, 'Discrepancy'::character varying, 'Rejected'::character varying])::text[])))
);

ALTER TABLE finance.bank_reconciliations OWNER TO postgres;

ALTER TABLE finance.bank_reconciliations ALTER COLUMN bank_reconciliation_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME finance.bank_reconciliations_bank_reconciliation_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);