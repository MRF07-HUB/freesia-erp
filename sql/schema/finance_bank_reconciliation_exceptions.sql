CREATE TABLE finance.bank_reconciliation_exceptions (
    exception_id integer NOT NULL,
    bank_transaction_id integer NOT NULL,
    exception_reference character varying(50) NOT NULL,
    exception_type character varying(40) NOT NULL,
    exception_description text NOT NULL,
    assigned_to integer,
    investigation_status character varying(25) DEFAULT 'Open'::character varying NOT NULL,
    investigation_notes text,
    resolution_action text,
    resolved_by integer,
    resolved_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    related_bank_transaction_id integer,
    CONSTRAINT chk_bank_exception_status CHECK (((investigation_status)::text = ANY ((ARRAY['Open'::character varying, 'Under Investigation'::character varying, 'Resolved'::character varying, 'Escalated'::character varying])::text[]))),
    CONSTRAINT chk_bank_exception_type CHECK (((exception_type)::text = ANY ((ARRAY['Reversed Payment'::character varying, 'Amount Mismatch'::character varying, 'Missing ERP Payment'::character varying, 'Duplicate Bank Transaction'::character varying, 'Unidentified Transaction'::character varying, 'Other'::character varying])::text[])))
);

ALTER TABLE finance.bank_reconciliation_exceptions OWNER TO postgres;

CREATE SEQUENCE finance.bank_reconciliation_exceptions_exception_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;