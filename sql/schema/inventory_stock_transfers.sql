CREATE TABLE inventory.stock_transfers (
    stock_transfer_id integer NOT NULL,
    transfer_reference character varying(50) NOT NULL,
    item_id integer NOT NULL,
    batch_id integer,
    from_location_id integer NOT NULL,
    to_location_id integer NOT NULL,
    transfer_quantity numeric(15,3) NOT NULL,
    requested_by integer NOT NULL,
    approved_by integer,
    dispatched_by integer,
    received_by integer,
    transfer_status character varying(20) DEFAULT 'Pending'::character varying NOT NULL,
    request_date timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    dispatch_date timestamp with time zone,
    receipt_date timestamp with time zone,
    transfer_notes text,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_transfer_locations CHECK (
        (from_location_id <> to_location_id)
    ),
    CONSTRAINT chk_transfer_quantity CHECK (
        (transfer_quantity > (0)::numeric)
    ),
    CONSTRAINT chk_transfer_status CHECK (
        ((transfer_status)::text = ANY (
            (ARRAY[
                'Pending'::character varying,
                'Approved'::character varying,
                'In Transit'::character varying,
                'Received'::character varying,
                'Rejected'::character varying,
                'Cancelled'::character varying
            ])::text[]
        ))
    )
);

ALTER TABLE inventory.stock_transfers OWNER TO postgres;

ALTER TABLE inventory.stock_transfers
    ALTER COLUMN stock_transfer_id ADD GENERATED ALWAYS AS IDENTITY (
        SEQUENCE NAME inventory.stock_transfers_stock_transfer_id_seq
        START WITH 1
        INCREMENT BY 1
        NO MINVALUE
        NO MAXVALUE
        CACHE 1
    );