
CREATE TABLE finance.supplier_account_transactions (
    transaction_id integer NOT NULL,
    supplier_id integer NOT NULL,
    transaction_reference character varying(50) NOT NULL,
    transaction_type character varying(30) NOT NULL,
    supplier_invoice_id integer,
    supplier_payment_id integer,
    credit_note_id integer,
    transaction_date timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    debit_amount numeric(14,2) DEFAULT 0 NOT NULL,
    credit_amount numeric(14,2) DEFAULT 0 NOT NULL,
    currency_id integer NOT NULL,
    transaction_description text,
    recorded_by integer NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_supplier_transaction_amounts CHECK (((debit_amount >= (0)::numeric) AND (credit_amount >= (0)::numeric) AND (NOT ((debit_amount > (0)::numeric) AND (credit_amount > (0)::numeric))) AND ((debit_amount > (0)::numeric) OR (credit_amount > (0)::numeric)))),
    CONSTRAINT chk_supplier_transaction_type CHECK (((transaction_type)::text = ANY ((ARRAY['Invoice'::character varying, 'Payment'::character varying, 'Credit Note'::character varying, 'Adjustment'::character varying])::text[])))
);

ALTER TABLE finance.supplier_account_transactions OWNER TO postgres;

ALTER TABLE finance.supplier_account_transactions ALTER COLUMN transaction_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME finance.supplier_account_transactions_transaction_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);
