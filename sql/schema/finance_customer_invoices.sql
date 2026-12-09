CREATE TABLE finance.customer_invoices (
    invoice_id integer NOT NULL,
    invoice_reference character varying(30) NOT NULL,
    order_id integer NOT NULL,
    customer_id integer NOT NULL,
    invoice_date date DEFAULT CURRENT_DATE NOT NULL,
    due_date date,
    invoice_amount numeric(14,2) NOT NULL,
    currency_code character varying(3) DEFAULT 'NGN'::character varying NOT NULL,
    invoice_status character varying(20) DEFAULT 'Draft'::character varying NOT NULL,
    prepared_by integer NOT NULL,
    verified_by integer,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_invoice_amount CHECK ((invoice_amount > (0)::numeric)),
    CONSTRAINT chk_invoice_currency CHECK ((length(TRIM(BOTH FROM currency_code)) = 3)),
    CONSTRAINT chk_invoice_due_date CHECK (((due_date IS NULL) OR (due_date >= invoice_date))),
    CONSTRAINT chk_invoice_status CHECK (((invoice_status)::text = ANY ((ARRAY['Draft'::character varying, 'Issued'::character varying, 'Partially Paid'::character varying, 'Paid'::character varying, 'Cancelled'::character varying, 'Overdue'::character varying])::text[])))
);

ALTER TABLE finance.customer_invoices OWNER TO postgres;

ALTER TABLE finance.customer_invoices ALTER COLUMN invoice_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME finance.customer_invoices_invoice_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);