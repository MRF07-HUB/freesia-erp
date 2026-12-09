
CREATE TABLE finance.journal_entries (
    journal_entry_id integer NOT NULL,
    journal_reference character varying(50) NOT NULL,
    financial_period_id integer NOT NULL,
    journal_date date NOT NULL,
    description text NOT NULL,
    source_type character varying(50),
    source_reference character varying(100),
    entry_status character varying(20) DEFAULT 'Draft'::character varying NOT NULL,
    prepared_by integer NOT NULL,
    approved_by integer,
    posted_by integer,
    posted_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_journal_description CHECK ((length(TRIM(BOTH FROM description)) > 0)),
    CONSTRAINT chk_journal_entry_status CHECK (((entry_status)::text = ANY ((ARRAY['Draft'::character varying, 'Pending Approval'::character varying, 'Approved'::character varying, 'Posted'::character varying, 'Reversed'::character varying])::text[])))
);

ALTER TABLE finance.journal_entries OWNER TO postgres;

ALTER TABLE finance.journal_entries ALTER COLUMN journal_entry_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME finance.journal_entries_journal_entry_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);
