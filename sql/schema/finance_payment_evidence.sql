
CREATE TABLE finance.payment_evidence (
    evidence_id integer NOT NULL,
    payment_id integer NOT NULL,
    evidence_type character varying(30) NOT NULL,
    file_name character varying(200) NOT NULL,
    file_location text NOT NULL,
    uploaded_by integer NOT NULL,
    uploaded_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    evidence_notes text,
    CONSTRAINT chk_payment_evidence_file CHECK (((length(TRIM(BOTH FROM file_name)) > 0) AND (length(TRIM(BOTH FROM file_location)) > 0))),
    CONSTRAINT chk_payment_evidence_type CHECK (((evidence_type)::text = ANY ((ARRAY['Bank Transfer Receipt'::character varying, 'POS Receipt'::character varying, 'Cash Receipt'::character varying, 'Other'::character varying])::text[])))
);

ALTER TABLE finance.payment_evidence OWNER TO postgres;

ALTER TABLE finance.payment_evidence ALTER COLUMN evidence_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME finance.payment_evidence_evidence_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);
