CREATE TABLE inventory.expired_stock (
    expired_stock_id integer NOT NULL,
    expiry_reference character varying(50) NOT NULL,
    batch_id integer NOT NULL,
    item_id integer NOT NULL,
    storage_location_id integer,
    expired_quantity numeric(15,3) NOT NULL,
    expiry_date date NOT NULL,
    identified_by integer NOT NULL,
    verified_by integer,
    approved_by integer,
    disposal_status character varying(20) DEFAULT 'Pending'::character varying NOT NULL,
    disposal_date timestamp with time zone,
    disposal_notes text,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_expired_stock_quantity CHECK ((expired_quantity > (0)::numeric)),
    CONSTRAINT chk_expired_stock_status CHECK (((disposal_status)::text = ANY ((ARRAY['Pending'::character varying, 'Approved'::character varying, 'Disposed'::character varying, 'Rejected'::character varying, 'Cancelled'::character varying])::text[])))
);

ALTER TABLE inventory.expired_stock OWNER TO postgres;

ALTER TABLE inventory.expired_stock ALTER COLUMN expired_stock_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME inventory.expired_stock_expired_stock_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);