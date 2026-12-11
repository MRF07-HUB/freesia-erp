CREATE TABLE sales.order_assignments (
    assignment_id integer NOT NULL,
    order_id integer NOT NULL,
    department_id integer NOT NULL,
    assigned_employee_id integer,
    assigned_by integer NOT NULL,
    task_description text NOT NULL,
    assignment_status character varying(20) DEFAULT 'Pending'::character varying NOT NULL,
    assigned_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    due_date timestamp with time zone,
    completed_at timestamp with time zone,
    completion_notes text,
    CONSTRAINT chk_order_assignment_status CHECK (((assignment_status)::text = ANY ((ARRAY['Pending'::character varying, 'In Progress'::character varying, 'Completed'::character varying, 'Cancelled'::character varying])::text[]))),
    CONSTRAINT chk_order_assignment_task CHECK ((length(TRIM(BOTH FROM task_description)) > 0))
);

ALTER TABLE sales.order_assignments OWNER TO postgres;

ALTER TABLE sales.order_assignments ALTER COLUMN assignment_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME sales.order_assignments_assignment_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);