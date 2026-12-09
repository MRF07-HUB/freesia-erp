CREATE TABLE finance.expense_payments (
    expense_payment_id integer NOT NULL,
    payment_reference character varying(50) NOT NULL,
    expense_request_id integer NOT NULL,
    bank_account_id integer NOT NULL,
    payment_amount numeric(14,2) NOT NULL,
    payment_date date NOT NULL,
    bank_transaction_id integer,
    payment_status character varying(20) DEFAULT 'Pending'::character varying NOT NULL,
    processed_by integer NOT NULL,
    verified_by integer,
    payment_notes text,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_expense_payment_amount CHECK ((payment_amount > (0)::numeric)),
    CONSTRAINT chk_expense_payment_status CHECK (((payment_status)::text = ANY ((ARRAY['Pending'::character varying, 'Completed'::character varying, 'Failed'::character varying, 'Reversed'::character varying])::text[])))
);

ALTER TABLE finance.expense_payments OWNER TO postgres;

ALTER TABLE finance.expense_payments ALTER COLUMN expense_payment_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME finance.expense_payments_expense_payment_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);