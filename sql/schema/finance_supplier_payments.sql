CREATE TABLE finance.supplier_payments (
    supplier_payment_id integer NOT NULL,
    payment_reference character varying(50) NOT NULL,
    supplier_invoice_id integer NOT NULL,
    supplier_id integer NOT NULL,
    payment_amount numeric(14,2) NOT NULL,
    currency_id integer NOT NULL,
    payment_method character varying(30) DEFAULT 'Bank Transfer'::character varying NOT NULL,
    payment_date timestamp with time zone,
    payment_status character varying(20) DEFAULT 'Pending'::character varying NOT NULL,
    prepared_by integer NOT NULL,
    approved_by integer,
    approval_date timestamp with time zone,
    payment_notes text,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_supplier_payment_amount CHECK ((payment_amount > (0)::numeric)),
    CONSTRAINT chk_supplier_payment_method CHECK (((payment_method)::text = 'Bank Transfer'::text)),
    CONSTRAINT chk_supplier_payment_status CHECK (((payment_status)::text = ANY ((ARRAY['Pending'::character varying, 'Approved'::character varying, 'Paid'::character varying, 'Rejected'::character varying, 'Reversed'::character varying])::text[])))
);

ALTER TABLE finance.supplier_payments OWNER TO postgres;

ALTER TABLE finance.supplier_payments ALTER COLUMN supplier_payment_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME finance.supplier_payments_supplier_payment_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);