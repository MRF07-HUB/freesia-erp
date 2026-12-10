CREATE TABLE production.equipment (
    equipment_id integer NOT NULL,
    equipment_name character varying(150) NOT NULL,
    equipment_code character varying(50) NOT NULL,
    equipment_category character varying(80),
    storage_location_id integer,
    purchase_date date,
    equipment_status character varying(30) DEFAULT 'Operational'::character varying NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT equipment_equipment_status_check CHECK (((equipment_status)::text = ANY ((ARRAY['Operational'::character varying, 'Under Maintenance'::character varying, 'Out of Service'::character varying, 'Retired'::character varying])::text[])))
);

ALTER TABLE production.equipment OWNER TO postgres;

ALTER TABLE production.equipment ALTER COLUMN equipment_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME production.equipment_equipment_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);