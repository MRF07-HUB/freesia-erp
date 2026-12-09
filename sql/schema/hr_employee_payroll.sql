CREATE TABLE hr.employee_payroll (
    payroll_id integer NOT NULL,
    employee_id integer NOT NULL,
    payroll_month date NOT NULL,
    basic_salary numeric(12,2) NOT NULL,
    allowances numeric(12,2) DEFAULT 0 NOT NULL,
    deductions numeric(12,2) DEFAULT 0 NOT NULL,
    gross_salary numeric(12,2) GENERATED ALWAYS AS ((basic_salary + allowances)) STORED,
    net_salary numeric(12,2) GENERATED ALWAYS AS (((basic_salary + allowances) - deductions)) STORED,
    prepared_by integer,
    approved_by integer,
    approval_status character varying(20) DEFAULT 'Pending'::character varying NOT NULL,
    payment_date date,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_payroll_status CHECK (((approval_status)::text = ANY ((ARRAY['Pending'::character varying, 'Approved'::character varying, 'Rejected'::character varying, 'Paid'::character varying])::text[]))),
    CONSTRAINT chk_salary_values CHECK (((basic_salary >= (0)::numeric) AND (allowances >= (0)::numeric) AND (deductions >= (0)::numeric) AND (deductions <= (basic_salary + allowances))))
);