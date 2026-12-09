CREATE TABLE finance.supplier_invoices (
    supplier_invoice_id integer NOT NULL,
    invoice_reference character varying(50) NOT NULL,
    supplier_id integer NOT NULL,
    purchase_order_id integer NOT NULL,
    supplier_invoice_number character varying(100) NOT NULL,
    invoice_date date NOT NULL,
    due_date date,
    invoice_amount numeric(14,2) NOT NULL,
    currency_id integer NOT NULL,
    verification_status character varying(20) DEFAULT 'Pending'::character varying NOT NULL,
    verified_by integer,
    verification_date timestamp with time zone,
    verification_notes text,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_supplier_invoice_amount CHECK ((invoice_amount > (0)::numeric)),
    CONSTRAINT chk_supplier_invoice_dates CHECK (((due_date IS NULL) OR (due_date >= invoice_date))),
    CONSTRAINT chk_supplier_invoice_status CHECK (((verification_status)::text = ANY ((ARRAY['Pending'::character varying, 'Verified'::character varying, 'Rejected'::character varying, 'Disputed'::character varying])::text[])))
);

ALTER TABLE finance.supplier_invoices OWNER TO postgres;

ALTER TABLE finance.supplier_invoices ALTER COLUMN supplier_invoice_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME finance.supplier_invoices_supplier_invoice_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);