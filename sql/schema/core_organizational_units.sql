CREATE TABLE core.organizational_units (
    organizational_unit_id integer NOT NULL,
    unit_name character varying(100) NOT NULL,
    unit_code character varying(20) NOT NULL,
    description text,
    is_active boolean DEFAULT true NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_unit_name CHECK ((length(TRIM(BOTH FROM unit_name)) > 0))
);


ALTER TABLE core.organizational_units OWNER TO postgres;

--
-- TOC entry 225 (class 1259 OID 32792)
-- Name: organizational_units_organizational_unit_id_seq; Type: SEQUENCE; Schema: core; Owner: postgres
--

ALTER TABLE core.organizational_units ALTER COLUMN organizational_unit_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME core.organizational_units_organizational_unit_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);
