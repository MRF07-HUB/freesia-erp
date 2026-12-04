CREATE TABLE core.user_accounts (
    user_id integer NOT NULL,
    employee_id integer NOT NULL,
    username character varying(80) NOT NULL,
    password_hash text NOT NULL,
    role_id integer NOT NULL,
    account_status character varying(20) DEFAULT 'Active'::character varying NOT NULL,
    last_login timestamp with time zone,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT user_accounts_account_status_check CHECK (((account_status)::text = ANY ((ARRAY['Active'::character varying, 'Locked'::character varying, 'Disabled'::character varying])::text[])))
);

ALTER TABLE core.user_accounts OWNER TO postgres;

ALTER TABLE core.user_accounts ALTER COLUMN user_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME core.user_accounts_user_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);