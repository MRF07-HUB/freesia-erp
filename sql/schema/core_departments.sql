CREATE TABLE core.departments (
    department_id integer NOT NULL,
    department_name character varying(100) NOT NULL,
    department_code character varying(20) NOT NULL,
    description text,
    is_active boolean DEFAULT true NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    manager_employee_id integer,
    CONSTRAINT chk_department_name CHECK ((length(TRIM(BOTH FROM department_name)) > 0))
);


ALTER TABLE core.departments OWNER TO postgres;

--
-- TOC entry 223 (class 1259 OID 32778)
-- Name: departments_department_id_seq; Type: SEQUENCE; Schema: core; Owner: postgres
--

ALTER TABLE core.departments ALTER COLUMN department_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME core.departments_department_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);