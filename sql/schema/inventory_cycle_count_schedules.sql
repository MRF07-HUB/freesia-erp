CREATE TABLE inventory.cycle_count_schedules (
    schedule_id integer NOT NULL,
    schedule_reference character varying(50) NOT NULL,
    item_id integer,
    storage_location_id integer,
    count_frequency character varying(20) NOT NULL,
    next_count_date date NOT NULL,
    assigned_to integer NOT NULL,
    schedule_status character varying(20) DEFAULT 'Active'::character varying NOT NULL,
    last_count_date date,
    instructions text,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_cycle_count_frequency CHECK (((count_frequency)::text = ANY ((ARRAY['Daily'::character varying, 'Weekly'::character varying, 'Monthly'::character varying, 'Quarterly'::character varying, 'Annually'::character varying])::text[]))),
    CONSTRAINT chk_cycle_count_status CHECK (((schedule_status)::text = ANY ((ARRAY['Active'::character varying, 'Paused'::character varying, 'Completed'::character varying, 'Cancelled'::character varying])::text[]))),
    CONSTRAINT chk_cycle_count_target CHECK (((item_id IS NOT NULL) OR (storage_location_id IS NOT NULL)))
);

ALTER TABLE inventory.cycle_count_schedules OWNER TO postgres;

ALTER TABLE inventory.cycle_count_schedules ALTER COLUMN schedule_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME inventory.cycle_count_schedules_schedule_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);