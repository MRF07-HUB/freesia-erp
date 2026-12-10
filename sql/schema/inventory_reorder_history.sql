CREATE TABLE inventory.reorder_history (
    reorder_history_id integer NOT NULL,
    item_id integer NOT NULL,
    reorder_setting_id integer,
    stock_alert_id integer,
    replenishment_request_id integer,
    stock_quantity_at_alert numeric(15,3) NOT NULL,
    reorder_level numeric(15,3) NOT NULL,
    suggested_quantity numeric(15,3) NOT NULL,
    reorder_date timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    recorded_by integer,
    reorder_status character varying(20) DEFAULT 'Pending'::character varying NOT NULL,
    notes text,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_reorder_history_quantities CHECK (
        stock_quantity_at_alert >= 0
        AND reorder_level >= 0
        AND suggested_quantity > 0
    ),
    CONSTRAINT chk_reorder_history_status CHECK (
        reorder_status = ANY (
            ARRAY['Pending', 'Requested', 'Ordered', 'Received', 'Cancelled']
        )
    )
);

ALTER TABLE inventory.reorder_history OWNER TO postgres;

ALTER TABLE inventory.reorder_history
    ALTER COLUMN reorder_history_id ADD GENERATED ALWAYS AS IDENTITY (
        SEQUENCE NAME inventory.reorder_history_reorder_history_id_seq
        START WITH 1
        INCREMENT BY 1
        NO MINVALUE
        NO MAXVALUE
        CACHE 1
    );