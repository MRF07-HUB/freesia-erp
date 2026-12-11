CREATE TABLE sales.order_audit_log (
    audit_id integer NOT NULL,
    order_id integer NOT NULL,
    action_type character varying(30) NOT NULL,
    field_name character varying(100),
    old_value text,
    new_value text,
    change_reason text NOT NULL,
    changed_by integer NOT NULL,
    changed_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    modification_id integer,
    CONSTRAINT chk_order_audit_action CHECK (((action_type)::text = ANY ((ARRAY['Created'::character varying, 'Updated'::character varying, 'Cancelled'::character varying, 'Restored'::character varying])::text[]))),
    CONSTRAINT chk_order_audit_reason CHECK ((length(TRIM(BOTH FROM change_reason)) > 0))
);

ALTER TABLE sales.order_audit_log OWNER TO postgres;

ALTER TABLE sales.order_audit_log ALTER COLUMN audit_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME sales.order_audit_log_audit_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);