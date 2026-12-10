CREATE TABLE inventory.stock_reconciliation_items (
    reconciliation_item_id integer NOT NULL,
    reconciliation_id integer NOT NULL,
    stocktake_item_id integer NOT NULL,
    item_id integer NOT NULL,
    system_quantity numeric(15,3) NOT NULL,
    physical_quantity numeric(15,3) NOT NULL,
    variance_quantity numeric(15,3)
        GENERATED ALWAYS AS ((physical_quantity - system_quantity)) STORED,
    investigation_notes text,
    resolution_status character varying(20) DEFAULT 'Pending'::character varying NOT NULL,
    resolved_by integer,
    resolved_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_reconciliation_item_quantities CHECK (
        system_quantity >= 0
        AND physical_quantity >= 0
    ),
    CONSTRAINT chk_reconciliation_item_status CHECK (
        resolution_status = ANY (
            ARRAY['Pending', 'Investigating', 'Resolved', 'Disputed']
        )
    )
);

ALTER TABLE inventory.stock_reconciliation_items OWNER TO postgres;

ALTER TABLE inventory.stock_reconciliation_items
    ALTER COLUMN reconciliation_item_id ADD GENERATED ALWAYS AS IDENTITY (
        SEQUENCE NAME inventory.stock_reconciliation_items_reconciliation_item_id_seq
        START WITH 1
        INCREMENT BY 1
        NO MINVALUE
        NO MAXVALUE
        CACHE 1
    );