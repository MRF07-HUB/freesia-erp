CREATE TABLE inventory.temperature_logs (
    temperature_log_id integer NOT NULL,
    storage_location_id integer NOT NULL,
    temperature_reading numeric(6,2) NOT NULL,
    recorded_by integer NOT NULL,
    reading_period character varying(20) NOT NULL,
    reading_date timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    temperature_status character varying(20) DEFAULT 'Pending Review'::character varying NOT NULL,
    reported_to integer,
    corrective_action text,
    action_taken_by integer,
    action_date timestamp with time zone,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_temperature_log_status CHECK (
        ((temperature_status)::text = ANY (
            (ARRAY[
                'Within Range'::character varying,
                'Out of Range'::character varying,
                'Pending Review'::character varying,
                'Resolved'::character varying
            ])::text[]
        ))
    ),
    CONSTRAINT chk_temperature_reading_period CHECK (
        ((reading_period)::text = ANY (
            (ARRAY[
                'Morning'::character varying,
                'Evening'::character varying,
                'Other'::character varying
            ])::text[]
        ))
    )
);

ALTER TABLE inventory.temperature_logs OWNER TO postgres;

ALTER TABLE inventory.temperature_logs
    ALTER COLUMN temperature_log_id ADD GENERATED ALWAYS AS IDENTITY (
        SEQUENCE NAME inventory.temperature_logs_temperature_log_id_seq
        START WITH 1
        INCREMENT BY 1
        NO MINVALUE
        NO MAXVALUE
        CACHE 1
    );