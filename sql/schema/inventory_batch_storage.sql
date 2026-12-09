CREATE TABLE inventory.batch_storage (
    batch_storage_id integer NOT NULL,
    batch_id integer NOT NULL,
    storage_location_id integer NOT NULL,
    quantity_stored numeric(15,3) NOT NULL,
    last_updated timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_batch_storage_quantity CHECK ((quantity_stored >= (0)::numeric))
);

ALTER TABLE inventory.batch_storage OWNER TO postgres;

ALTER TABLE inventory.batch_storage ALTER COLUMN batch_storage_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME inventory.batch_storage_batch_storage_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);