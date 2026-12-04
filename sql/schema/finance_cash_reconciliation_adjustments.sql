CREATE TABLE finance.cash_reconciliation_adjustments (
    adjustment_id integer NOT NULL,
    reconciliation_id integer NOT NULL,
    adjustment_reference character varying(50) NOT NULL,
    adjustment_type character varying(30) NOT NULL,
    adjustment_amount numeric(14,2) NOT NULL,
    adjustment_reason text NOT NULL,
    investigated_by integer NOT NULL,
    approved_by integer,
    approval_status character varying(20) DEFAULT 'Pending'::character varying NOT NULL,
    adjustment_date timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_cash_adjustment_amount CHECK ((adjustment_amount > (0)::numeric)),
    CONSTRAINT chk_cash_adjustment_reason CHECK ((length(TRIM(BOTH FROM adjustment_reason)) > 0)),
    CONSTRAINT chk_cash_adjustment_status CHECK (((approval_status)::text = ANY ((ARRAY['Pending'::character varying, 'Approved'::character varying, 'Rejected'::character varying])::text[]))),
    CONSTRAINT chk_cash_adjustment_type CHECK (((adjustment_type)::text = ANY ((ARRAY['Cash Shortage'::character varying, 'Cash Surplus'::character varying, 'Correction'::character varying, 'Other'::character varying])::text[])))
);

ALTER TABLE finance.cash_reconciliation_adjustments OWNER TO postgres;

ALTER TABLE finance.cash_reconciliation_adjustments ALTER COLUMN adjustment_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME finance.cash_reconciliation_adjustments_adjustment_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);