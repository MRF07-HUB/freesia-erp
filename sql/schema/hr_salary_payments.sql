CREATE TABLE hr.salary_payments (
    salary_payment_id integer NOT NULL,
    payroll_id integer NOT NULL,
    payment_amount numeric(12,2) NOT NULL,
    payment_date date NOT NULL,
    payment_method character varying(30) NOT NULL,
    payment_reference character varying(100),
    recorded_by integer NOT NULL,
    payment_status character varying(20) DEFAULT 'Completed'::character varying NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_salary_payment_amount CHECK ((payment_amount > (0)::numeric)),
    CONSTRAINT chk_salary_payment_method CHECK (((payment_method)::text = ANY ((ARRAY['Bank Transfer'::character varying, 'Cash'::character varying, 'POS/Card'::character varying])::text[]))),
    CONSTRAINT chk_salary_payment_status CHECK (((payment_status)::text = ANY ((ARRAY['Pending'::character varying, 'Completed'::character varying, 'Failed'::character varying, 'Reversed'::character varying])::text[])))
);