
CREATE TABLE finance.supplier_credit_notes (
    credit_note_id integer NOT NULL,
    credit_note_reference character varying(50) NOT NULL,
    supplier_id integer NOT NULL,
    supplier_invoice_id integer,
    credit_note_number character varying(100) NOT NULL,
    credit_note_date date DEFAULT CURRENT_DATE NOT NULL,
    credit_amount numeric(14,2) NOT NULL,
    currency_id integer NOT NULL,
    credit_reason character varying(30) NOT NULL,
    approval_status character varying(20) DEFAULT 'Pending'::character varying NOT NULL,
    prepared_by integer NOT NULL,
    approved_by integer,
    approval_date timestamp with time zone,
    credit_notes text,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_supplier_credit_amount CHECK ((credit_amount > (0)::numeric)),
    CONSTRAINT chk_supplier_credit_approval CHECK (((approval_status)::text = ANY ((ARRAY['Pending'::character varying, 'Approved'::character varying, 'Rejected'::character varying])::text[]))),
    CONSTRAINT chk_supplier_credit_reason CHECK (((credit_reason)::text = ANY ((ARRAY['Damaged Goods'::character varying, 'Returned Goods'::character varying, 'Overcharge'::character varying, 'Discount'::character varying, 'Other'::character varying])::text[])))
);

ALTER TABLE finance.supplier_credit_notes OWNER TO postgres;

ALTER TABLE finance.supplier_credit_notes ALTER COLUMN credit_note_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME finance.supplier_credit_notes_credit_note_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);
