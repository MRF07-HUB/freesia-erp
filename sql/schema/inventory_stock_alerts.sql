CREATE TABLE inventory.stock_alerts (
    stock_alert_id integer NOT NULL,
    alert_reference character varying(50) NOT NULL,
    item_id integer NOT NULL,
    storage_location_id integer,
    current_quantity numeric(15,3) NOT NULL,
    minimum_stock_level numeric(15,3) NOT NULL,
    alert_type character varying(30) NOT NULL,
    alert_status character varying(20) DEFAULT 'Open'::character varying NOT NULL,
    generated_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    acknowledged_by integer,
    acknowledged_at timestamp with time zone,
    resolved_at timestamp with time zone,
    alert_notes text,
    CONSTRAINT chk_stock_alert_quantities CHECK (
        current_quantity >= 0
        AND minimum_stock_level >= 0
    ),
    CONSTRAINT chk_stock_alert_status CHECK (
        alert_status = ANY (
            ARRAY['Open', 'Acknowledged', 'Resolved', 'Cancelled']
        )
    ),
    CONSTRAINT chk_stock_alert_type CHECK (
        alert_type = ANY (
            ARRAY['Low Stock', 'Out of Stock', 'Reorder Required']
        )
    )
);

ALTER TABLE inventory.stock_alerts OWNER TO postgres;

ALTER TABLE inventory.stock_alerts
    ALTER COLUMN stock_alert_id ADD GENERATED ALWAYS AS IDENTITY (
        SEQUENCE NAME inventory.stock_alerts_stock_alert_id_seq
        START WITH 1
        INCREMENT BY 1
        NO MINVALUE
        NO MAXVALUE
        CACHE 1
    );