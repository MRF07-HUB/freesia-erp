CREATE TABLE hr.employee_leave_requests (
    leave_request_id integer NOT NULL,
    employee_id integer NOT NULL,
    leave_type character varying(30) NOT NULL,
    start_date date NOT NULL,
    end_date date NOT NULL,
    reason text NOT NULL,
    request_date timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    approval_status character varying(20) DEFAULT 'Pending'::character varying NOT NULL,
    approved_by integer,
    approval_date timestamp with time zone,
    approval_comments text,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_leave_dates CHECK ((end_date >= start_date)),
    CONSTRAINT chk_leave_status CHECK (((approval_status)::text = ANY ((ARRAY['Pending'::character varying, 'Approved'::character varying, 'Rejected'::character varying, 'Cancelled'::character varying])::text[]))),
    CONSTRAINT chk_leave_type CHECK ((length(TRIM(BOTH FROM leave_type)) > 0))
);