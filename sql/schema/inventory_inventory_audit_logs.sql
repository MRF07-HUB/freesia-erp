CREATE TABLE inventory.inventory_audit_logs (
    audit_log_id integer NOT NULL,
    reference_type character varying(50) NOT NULL,
    reference_id integer NOT NULL,
    action_type character varying(30) NOT NULL,
    previous_values jsonb,
    new_values jsonb,
    changed_by integer NOT NULL,
    change_reason text,
    change_date timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_inventory_audit_action CHECK (((action_type)::text = ANY ((ARRAY['INSERT'::character varying, 'UPDATE'::character varying, 'DELETE'::character varying, 'APPROVAL'::character varying, 'REJECTION'::character varying, 'CANCELLATION'::character varying])::text[])))
);

ALTER TABLE inventory.inventory_audit_logs OWNER TO postgres;

ALTER TABLE inventory.inventory_audit_logs ALTER COLUMN audit_log_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME inventory.inventory_audit_logs_audit_log_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1