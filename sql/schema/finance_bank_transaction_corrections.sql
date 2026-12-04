CREATE TABLE finance.bank_transaction_corrections (
    correction_id integer NOT NULL,
    bank_transaction_id integer NOT NULL,
    correction_reference character varying(100) NOT NULL,
    correction_reason text NOT NULL,
    original_transaction_reference character varying(100),
    proposed_transaction_reference character varying(100),
    original_transaction_date date,
    proposed_transaction_date date,
    original_transaction_amount numeric(14,2),
    proposed_transaction_amount numeric(14,2),
    original_transaction_description text,
    proposed_transaction_description text,
    requested_by integer NOT NULL,
    approval_status character varying(20) DEFAULT 'Pending'::character varying NOT NULL,
    approved_by integer,
    approval_notes text,
    requested_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    approved_at timestamp with time zone,
    CONSTRAINT chk_bank_correction_amounts CHECK ((((original_transaction_amount IS NULL) OR (original_transaction_amount > (0)::numeric)) AND ((proposed_transaction_amount IS NULL) OR (proposed_transaction_amount > (0)::numeric)))),
    CONSTRAINT chk_bank_correction_status CHECK (((approval_status)::text = ANY ((ARRAY['Pending'::character varying, 'Approved'::character varying, 'Rejected'::character varying])::text[])))
);

ALTER TABLE finance.bank_transaction_corrections OWNER TO postgres;

CREATE SEQUENCE finance.bank_transaction_corrections_correction_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;

ALTER SEQUENCE finance.bank_transaction_corrections_correction_id_seq OWNER TO postgres;