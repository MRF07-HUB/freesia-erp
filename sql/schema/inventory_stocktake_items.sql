CREATE TABLE inventory.stocktake_items (
    stocktake_item_id integer NOT NULL,
    stocktake_id integer NOT NULL,
    item_id integer NOT NULL,
    storage_location_id integer NOT NULL,
    system_quantity numeric(15,3) NOT NULL,
    physical_quantity numeric(15,3) NOT NULL,
    variance_quantity numeric(15,3) GENERATED ALWAYS AS ((physical_quantity - system_quantity)) STORED,
    counted_by integer NOT NULL,
    counting_date timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    remarks text,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_stocktake_quantities CHECK (
        ((system_quantity >= (0)::numeric) AND (physical_quantity >= (0)::numeric))
    )
);

ALTER TABLE inventory.stocktake_items OWNER TO postgres;

ALTER TABLE inventory.stocktake_items
    ALTER COLUMN stocktake_item_id ADD GENERATED ALWAYS AS IDENTITY (
        SEQUENCE NAME inventory.stocktake_items_stocktake_item_id_seq
        START WITH 1
        INCREMENT BY 1
        NO MINVALUE
        NO MAXVALUE
        CACHE 1
    );