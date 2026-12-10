CREATE TABLE inventory.quality_releases (
    quality_release_id integer NOT NULL,
    production_batch_id integer NOT NULL,
    inspection_id integer NOT NULL,
    stock_batch_id integer NOT NULL,
    requested_quantity numeric(12,3) NOT NULL,
    source_location_id integer NOT NULL,
    destination_location_id integer NOT NULL,
    submitted_by integer NOT NULL,
    inventory_approval_id integer,
    executed_by integer,
    release_status character varying(30) DEFAULT 'Pending'::character varying NOT NULL,
    submitted_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    released_at timestamp with time zone,
    stock_movement_id integer,
    CONSTRAINT chk_quality_release_locations CHECK ((source_location_id <> destination_location_id)),
    CONSTRAINT chk_quality_release_quantity CHECK ((requested_quantity > (0)::numeric)),
    CONSTRAINT chk_quality_release_status CHECK (((release_status)::text = ANY ((ARRAY['Pending'::character varying, 'Approved'::character varying, 'Rejected'::character varying, 'Released'::character varying, 'Cancelled'::character varying])::text[])))
);

ALTER TABLE inventory.quality_releases OWNER TO postgres;

ALTER TABLE inventory.quality_releases ALTER COLUMN quality_release_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME inventory.quality_releases_quality_release_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);