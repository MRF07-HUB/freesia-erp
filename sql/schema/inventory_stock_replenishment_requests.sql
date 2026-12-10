CREATE TABLE inventory.stock_replenishment_requests (
    replenishment_request_id integer NOT NULL,
    replenishment_reference character varying(50) NOT NULL,
    stock_alert_id integer,
    purchase_request_id integer,
    item_id integer NOT NULL,
    requested_quantity numeric(15,3) NOT NULL,
    request_status character varying(20) DEFAULT 'Pending'::character varying NOT NULL,
    requested_by integer NOT NULL,
    request_date timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    remarks text,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_replenishment_quantity CHECK (
        requested_quantity > 0
    ),
    CONSTRAINT chk_replenishment_status CHECK (
        request_status = ANY (
            ARRAY[
                'Pending',
                'Submitted',
                'Approved',
                'Rejected',
                'Ordered',
                'Received',
                'Cancelled'
            ]
        )
    )
);

ALTER TABLE inventory.stock_replenishment_requests OWNER TO postgres;

ALTER TABLE inventory.stock_replenishment_requests
    ALTER COLUMN replenishment_request_id ADD GENERATED ALWAYS AS IDENTITY (
        SEQUENCE NAME inventory.stock_replenishment_requests_replenishment_request_id_seq
        START WITH 1
        INCREMENT BY 1
        NO MINVALUE
        NO MAXVALUE
        CACHE 1
    );