CREATE TABLE finance.bank_reconciliation_match_history (
    match_history_id integer NOT NULL,
    original_match_id integer NOT NULL,
    bank_transaction_id integer NOT NULL,
    supplier_payment_id integer NOT NULL,
    matched_amount numeric(14,2) NOT NULL,
    matching_status character varying(20) NOT NULL,
    originally_matched_by integer NOT NULL,
    originally_matched_at timestamp with time zone NOT NULL,
    matching_notes text,
    history_action character varying(30) NOT NULL,
    action_reason text NOT NULL,
    action_by integer NOT NULL,
    action_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_match_history_action CHECK (((history_action)::text = ANY ((ARRAY['Released for Correction'::character varying, 'Superseded by Rematching'::character varying])::text[])))
);

ALTER TABLE finance.bank_reconciliation_match_history OWNER TO postgres;

CREATE SEQUENCE finance.bank_reconciliation_match_history_match_history_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;