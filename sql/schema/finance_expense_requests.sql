CREATE TABLE finance.expense_requests (
    expense_request_id integer NOT NULL,
    expense_reference character varying(50) NOT NULL,
    department_id integer NOT NULL,
    requested_by integer NOT NULL,
    expense_category character varying(100) NOT NULL,
    expense_description text NOT NULL,
    requested_amount numeric(14,2) NOT NULL,
    currency_code character varying(3) DEFAULT 'NGN'::character varying NOT NULL,
    request_date timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    required_date date,
    approval_status character varying(20) DEFAULT 'Pending'::character varying NOT NULL,
    approved_by integer,
    approval_date timestamp with time zone,
    approval_comments text,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_expense_request_amount CHECK ((requested_amount > (0)::numeric)),
    CONSTRAINT chk_expense_request_category CHECK ((length(TRIM(BOTH FROM expense_category)) > 0)),
    CONSTRAINT chk_expense_request_currency CHECK ((length(TRIM(BOTH FROM currency_code)) = 3)),
    CONSTRAINT chk_expense_request_description CHECK ((length(TRIM(BOTH FROM expense_description)) > 0)),
    CONSTRAINT chk_expense_request_status CHECK (((approval_status)::text = ANY ((ARRAY['Pending'::character varying, 'Approved'::character varying, 'Rejected'::character varying, 'Cancelled'::character varying])::text[])))
);

ALTER TABLE finance.expense_requests OWNER TO postgres;

ALTER TABLE finance.expense_requests ALTER COLUMN expense_request_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME finance.expense_requests_expense_request_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);