
CREATE TABLE finance.journal_reversals (
    reversal_id integer NOT NULL,
    original_journal_entry_id integer NOT NULL,
    reversal_journal_entry_id integer NOT NULL,
    reversal_reason text NOT NULL,
    requested_by integer NOT NULL,
    approved_by integer,
    reversal_date date NOT NULL,
    reversal_status character varying(20) DEFAULT 'Pending'::character varying NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_journal_not_reversed_by_itself CHECK ((original_journal_entry_id <> reversal_journal_entry_id)),
    CONSTRAINT chk_journal_reversal_reason CHECK ((length(TRIM(BOTH FROM reversal_reason)) > 0)),
    CONSTRAINT chk_journal_reversal_status CHECK (((reversal_status)::text = ANY ((ARRAY['Pending'::character varying, 'Approved'::character varying, 'Rejected'::character varying, 'Completed'::character varying])::text[])))
);

ALTER TABLE finance.journal_reversals OWNER TO postgres;

ALTER TABLE finance.journal_reversals ALTER COLUMN reversal_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME finance.journal_reversals_reversal_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);
