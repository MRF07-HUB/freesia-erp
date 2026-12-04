CREATE TABLE finance.bank_reconciliation_matches (
    reconciliation_match_id integer NOT NULL,
    bank_transaction_id integer NOT NULL,
    supplier_payment_id integer NOT NULL,
    matched_amount numeric(14,2) NOT NULL,
    matching_status character varying(20) DEFAULT 'Matched'::character varying NOT NULL,
    matched_by integer NOT NULL,
    matched_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    matching_notes text,
    CONSTRAINT chk_reconciliation_match_amount CHECK ((matched_amount > (0)::numeric)),
    CONSTRAINT chk_reconciliation_match_status CHECK (((matching_status)::text = ANY ((ARRAY['Matched'::character varying, 'Discrepancy'::character varying, 'Reversed'::character varying])::text[])))
);

ALTER TABLE finance.bank_reconciliation_matches OWNER TO postgres;

CREATE SEQUENCE finance.bank_reconciliation_matches_reconciliation_match_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;