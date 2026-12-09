CREATE TABLE inventory.expiry_monitoring (
    expiry_monitoring_id integer NOT NULL,
    batch_id integer NOT NULL,
    item_id integer NOT NULL,
    expiry_date date NOT NULL,
    alert_stage character varying(20) NOT NULL,
    alert_status character varying(20) DEFAULT 'Open'::character varying NOT NULL,
    generated_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    acknowledged_by integer,
    acknowledged_at timestamp with time zone,
    action_taken text,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_expiry_alert_stage CHECK (((alert_stage)::text = ANY ((ARRAY['30 Days'::character varying, '14 Days'::character varying, '7 Days'::character varying, 'Expiry Date'::character varying, 'Expired'::character varying])::text[]))),
    CONSTRAINT chk_expiry_alert_status CHECK (((alert_status)::text = ANY ((ARRAY['Open'::character varying, 'Acknowledged'::character varying, 'Resolved'::character varying, 'Cancelled'::character varying])::text[])))
);

ALTER TABLE inventory.expiry_monitoring OWNER TO postgres;

ALTER TABLE inventory.expiry_monitoring ALTER COLUMN expiry_monitoring_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME inventory.expiry_monitoring_expiry_monitoring_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);