
CREATE TABLE finance.petty_cash_expense_claims (
    claim_id integer NOT NULL,
    claim_reference character varying(50) NOT NULL,
    petty_cash_fund_id integer NOT NULL,
    petty_cash_transaction_id integer,
    employee_id integer NOT NULL,
    expense_category character varying(100) NOT NULL,
    expense_description text NOT NULL,
    claimed_amount numeric(14,2) NOT NULL,
    claim_date date DEFAULT CURRENT_DATE NOT NULL,
    approval_status character varying(20) DEFAULT 'Pending'::character varying NOT NULL,
    reviewed_by integer,
    review_date timestamp with time zone,
    review_comments text,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_petty_cash_claim_amount CHECK ((claimed_amount > (0)::numeric)),
    CONSTRAINT chk_petty_cash_claim_description CHECK ((length(TRIM(BOTH FROM expense_description)) > 0)),
    CONSTRAINT chk_petty_cash_claim_status CHECK (((approval_status)::text = ANY ((ARRAY['Pending'::character varying, 'Approved'::character varying, 'Rejected'::character varying, 'Paid'::character varying])::text[])))
);

ALTER TABLE finance.petty_cash_expense_claims OWNER TO postgres;

ALTER TABLE finance.petty_cash_expense_claims ALTER COLUMN claim_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME finance.petty_cash_expense_claims_claim_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);
