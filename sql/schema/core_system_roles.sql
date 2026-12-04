CREATE TABLE core.system_roles (
    role_id integer NOT NULL,
    role_name character varying(80) NOT NULL,
    role_description text,
    is_active boolean DEFAULT true NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);

ALTER TABLE core.system_roles OWNER TO postgres;

ALTER TABLE core.system_roles ALTER COLUMN role_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME core.system_roles_role_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);