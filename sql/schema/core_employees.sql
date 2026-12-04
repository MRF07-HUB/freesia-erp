CREATE TABLE core.employees (
    employee_id integer NOT NULL,
    first_name character varying(50) NOT NULL,
    last_name character varying(50) NOT NULL,
    department_id integer,
    organizational_unit_id integer,
    job_title character varying(100) NOT NULL,
    phone_number character varying(20),
    email character varying(100),
    address text,
    employment_date date NOT NULL,
    employment_status character varying(20) DEFAULT 'Active'::character varying NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    reports_to_employee_id integer,
    CONSTRAINT chk_employee_assignment CHECK ((((department_id IS NOT NULL) AND (organizational_unit_id IS NULL)) OR ((department_id IS NULL) AND (organizational_unit_id IS NOT NULL)))),
    CONSTRAINT chk_employment_status CHECK (((employment_status)::text = ANY ((ARRAY['Active'::character varying, 'Inactive'::character varying, 'Resigned'::character varying, 'Terminated'::character varying])::text[])))
);


ALTER TABLE core.employees OWNER TO postgres;

--
-- TOC entry 227 (class 1259 OID 32806)
-- Name: employees_employee_id_seq; Type: SEQUENCE; Schema: core; Owner: postgres
--

ALTER TABLE core.employees ALTER COLUMN employee_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME core.employees_employee_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);
