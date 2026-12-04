CREATE TABLE finance.bank_statement_reopenings (
    reopening_id integer NOT NULL,
    statement_reference character varying(100) NOT NULL,
    reopening_reason text NOT NULL,
    requested_by integer NOT NULL,
    approval_status character varying(20) DEFAULT 'Pending'::character varying NOT NULL,
    approved_by integer,
    approval_notes text,
    requested_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    approved_at timestamp with time zone,
    CONSTRAINT chk_bank_statement_reopening_status CHECK (((approval_status)::text = ANY ((ARRAY['Pending'::character varying, 'Approved'::character varying, 'Rejected'::character varying])::text[])))
);

ALTER TABLE finance.bank_statement_reopenings OWNER TO postgres;

CREATE SEQUENCE finance.bank_statement_reopenings_reopening_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;