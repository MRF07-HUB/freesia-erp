
CREATE TABLE finance.petty_cash_transactions (
    petty_cash_transaction_id integer NOT NULL,
    transaction_reference character varying(50) NOT NULL,
    petty_cash_fund_id integer NOT NULL,
    transaction_type character varying(30) NOT NULL,
    transaction_amount numeric(14,2) NOT NULL,
    transaction_date timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    transaction_description text NOT NULL,
    related_employee_id integer,
    related_expense_request_id integer,
    recorded_by integer NOT NULL,
    approved_by integer,
    transaction_status character varying(20) DEFAULT 'Pending'::character varying NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_petty_cash_transaction_amount CHECK ((transaction_amount > (0)::numeric)),
    CONSTRAINT chk_petty_cash_transaction_description CHECK ((length(TRIM(BOTH FROM transaction_description)) > 0)),
    CONSTRAINT chk_petty_cash_transaction_status CHECK (((transaction_status)::text = ANY ((ARRAY['Pending'::character varying, 'Approved'::character varying, 'Completed'::character varying, 'Rejected'::character varying, 'Reversed'::character varying])::text[]))),
    CONSTRAINT chk_petty_cash_transaction_type CHECK (((transaction_type)::text = ANY ((ARRAY['Cash Issued'::character varying, 'Expense'::character varying, 'Cash Returned'::character varying, 'Replenishment'::character varying, 'Adjustment'::character varying])::text[])))
);

ALTER TABLE finance.petty_cash_transactions OWNER TO postgres;

ALTER TABLE finance.petty_cash_transactions ALTER COLUMN petty_cash_transaction_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME finance.petty_cash_transactions_petty_cash_transaction_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);
