CREATE TABLE finance.supplier_payment_reversals (
    reversal_id integer NOT NULL,
    reversal_reference character varying(50) NOT NULL,
    supplier_payment_id integer NOT NULL,
    reversal_reason character varying(100) NOT NULL,
    reversal_date date DEFAULT CURRENT_DATE NOT NULL,
    recorded_by integer NOT NULL,
    reversal_evidence_reference character varying(100),
    reversal_notes text,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_payment_reversal_reason CHECK (((reversal_reason)::text = ANY ((ARRAY['Bank Reversal'::character varying, 'Incorrect Payment'::character varying, 'Duplicate Payment'::character varying, 'Wrong Supplier'::character varying, 'Payment Returned'::character varying, 'Other'::character varying])::text[])))
);

ALTER TABLE finance.supplier_payment_reversals OWNER TO postgres;

CREATE SEQUENCE finance.supplier_payment_reversals_reversal_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;