CREATE TABLE production.equipment_maintenance (
    maintenance_id integer NOT NULL,
    equipment_id integer NOT NULL,
    maintenance_type character varying(50) NOT NULL,
    maintenance_description text,
    maintenance_date date NOT NULL,
    next_maintenance_date date,
    maintenance_cost numeric(12,2) DEFAULT 0,
    maintenance_status character varying(30) DEFAULT 'Pending'::character varying NOT NULL,
    performed_by character varying(150),
    recorded_by integer,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT equipment_maintenance_maintenance_status_check CHECK (((maintenance_status)::text = ANY ((ARRAY['Pending'::character varying, 'In Progress'::character varying, 'Completed'::character varying, 'Cancelled'::character varying])::text[])))
);

ALTER TABLE production.equipment_maintenance OWNER TO postgres;

ALTER TABLE production.equipment_maintenance ALTER COLUMN maintenance_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME production.equipment_maintenance_maintenance_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);