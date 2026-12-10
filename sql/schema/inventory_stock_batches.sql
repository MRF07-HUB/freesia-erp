CREATE TABLE inventory.stock_batches (
    batch_id integer NOT NULL,
    item_id integer NOT NULL,
    goods_receipt_item_id integer,
    batch_number character varying(100) NOT NULL,
    supplier_batch_number character varying(100),
    manufacturing_date date,
    received_date date DEFAULT CURRENT_DATE NOT NULL,
    expiry_date date,
    batch_quantity numeric(15,3) NOT NULL,
    remaining_quantity numeric(15,3) NOT NULL,
    batch_status character varying(20) DEFAULT 'Available'::character varying NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    production_batch_id integer,
    CONSTRAINT chk_batch_dates CHECK (
        expiry_date IS NULL
        OR manufacturing_date IS NULL
        OR expiry_date >= manufacturing_date
    ),
    CONSTRAINT chk_batch_quantities CHECK (
        batch_quantity > 0
        AND remaining_quantity >= 0
        AND remaining_quantity <= batch_quantity
    ),
    CONSTRAINT chk_batch_status CHECK (
        batch_status = ANY (
            ARRAY[
                'Available',
                'Reserved',
                'Quarantined',
                'Expired',
                'Depleted',
                'Disposed'
            ]
        )
    )
);

ALTER TABLE inventory.stock_batches OWNER TO postgres;

ALTER TABLE inventory.stock_batches
    ALTER COLUMN batch_id ADD GENERATED ALWAYS AS IDENTITY (
        SEQUENCE NAME inventory.stock_batches_batch_id_seq
        START WITH 1
        INCREMENT BY 1
        NO MINVALUE
        NO MAXVALUE
        CACHE 1
    );