CREATE TABLE finance.bank_reconciliation_adjustments (
    adjustment_id integer NOT NULL,
    bank_reconciliation_id integer NOT NULL,
    adjustment_reference character varying(50) NOT NULL,
    adjustment_type character varying(40) NOT NULL,
    adjustment_description text NOT NULL,
    adjustment_amount numeric(14,2) NOT NULL,
    adjustment_direction character varying(10) NOT NULL,
    adjustment_status character varying(20) DEFAULT 'Pending'::character varying NOT NULL,
    recorded_by integer NOT NULL,
    approved_by integer,
    adjustment_date date NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_bank_adjustment_amount CHECK ((adjustment_amount > (0)::numeric)),
    CONSTRAINT chk_bank_adjustment_description CHECK ((length(TRIM(BOTH FROM adjustment_description)) > 0)),
    CONSTRAINT chk_bank_adjustment_direction CHECK (((adjustment_direction)::text = ANY ((ARRAY['Credit'::character varying, 'Debit'::character varying])::text[]))),
    CONSTRAINT chk_bank_adjustment_status CHECK (((adjustment_status)::text = ANY ((ARRAY['Pending'::character varying, 'Approved'::character varying, 'Rejected'::character varying, 'Posted'::character varying])::text[]))),
    CONSTRAINT chk_bank_adjustment_type CHECK (((adjustment_type)::text = ANY ((ARRAY['Bank Charges'::character varying, 'Bank Interest'::character varying, 'Direct Debit'::character varying, 'Other'::character varying])::text[])))
);

ALTER TABLE finance.bank_reconciliation_adjustments OWNER TO postgres;

ALTER TABLE finance.bank_reconciliation_adjustments ALTER COLUMN adjustment_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME finance.bank_reconciliation_adjustments_adjustment_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);