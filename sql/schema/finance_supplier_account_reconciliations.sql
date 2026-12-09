
CREATE TABLE finance.supplier_account_reconciliations (
    reconciliation_id integer NOT NULL,
    reconciliation_reference character varying(50) NOT NULL,
    supplier_id integer NOT NULL,
    statement_start_date date NOT NULL,
    statement_end_date date NOT NULL,
    supplier_statement_balance numeric(14,2) NOT NULL,
    erp_account_balance numeric(14,2) NOT NULL,
    balance_difference numeric(14,2) GENERATED ALWAYS AS ((supplier_statement_balance - erp_account_balance)) STORED,
    reconciliation_status character varying(20) DEFAULT 'Pending'::character varying NOT NULL,
    prepared_by integer NOT NULL,
    reviewed_by integer,
    reconciliation_date timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    reconciliation_notes text,
    CONSTRAINT chk_supplier_reconciliation_dates CHECK ((statement_end_date >= statement_start_date)),
    CONSTRAINT chk_supplier_reconciliation_status CHECK (((reconciliation_status)::text = ANY ((ARRAY['Pending'::character varying, 'Matched'::character varying, 'Discrepancy'::character varying, 'Resolved'::character varying])::text[])))
);

ALTER TABLE finance.supplier_account_reconciliations OWNER TO postgres;

ALTER TABLE finance.supplier_account_reconciliations ALTER COLUMN reconciliation_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME finance.supplier_account_reconciliations_reconciliation_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);
