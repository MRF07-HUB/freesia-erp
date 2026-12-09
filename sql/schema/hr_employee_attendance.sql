CREATE TABLE hr.employee_attendance (
    attendance_id integer NOT NULL,
    employee_id integer NOT NULL,
    attendance_date date NOT NULL,
    time_in time without time zone,
    time_out time without time zone,
    attendance_status character varying(20) DEFAULT 'Present'::character varying NOT NULL,
    remarks text,
    recorded_by integer,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_attendance_status CHECK (((attendance_status)::text = ANY ((ARRAY['Present'::character varying, 'Absent'::character varying, 'Late'::character varying, 'On Leave'::character varying, 'Half Day'::character varying])::text[]))),
    CONSTRAINT chk_attendance_times CHECK (((time_in IS NULL) OR (time_out IS NULL) OR (time_out > time_in)))
);