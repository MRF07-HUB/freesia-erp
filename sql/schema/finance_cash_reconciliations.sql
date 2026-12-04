CREATE TABLE finance.cash_reconciliations (
    reconciliation_id integer NOT NULL,
    reconciliation_reference character varying(50) NOT NULL,
    reconciliation_date date NOT NULL,
    system_cash_balance numeric(14,2) NOT NULL,
    physical_cash_count numeric(14,2) NOT NULL,
    variance_amount numeric(14,2) GENERATED ALWAYS AS ((physical_cash_count - system_cash_balance)) STORED,
    counted_by integer NOT NULL,
    verified_by integer,
    reconciliation_status character varying(20) DEFAULT 'Pending'::character varying NOT NULL,
    verification_date timestamp with time zone,
    reconciliation_notes text,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_cash_reconciliation_status CHECK (((reconciliation_status)::text = ANY ((ARRAY['Pending'::character varying, 'Verified'::character varying, 'Discrepancy'::character varying, 'Rejected'::character varying])::text[]))),
    CONSTRAINT chk_cash_system_balance CHECK ((system_cash_balance >= (0)::numeric)),
    CONSTRAINT chk_physical_cash CHECK ((physical_cash_count >= (0)::numeric))
);

ALTER TABLE finance.cash_reconciliations OWNER TO postgres;

ALTER TABLE finance.cash_reconciliations ALTER COLUMN reconciliation_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME finance.cash_reconciliations_reconciliation_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);