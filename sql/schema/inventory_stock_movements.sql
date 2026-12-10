CREATE TABLE inventory.stock_movements (
    stock_movement_id integer NOT NULL,
    item_id integer NOT NULL,
    movement_type character varying(30) NOT NULL,
    quantity numeric(15,3) NOT NULL,
    from_location_id integer,
    to_location_id integer,
    movement_date timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    reference_type character varying(50),
    reference_id integer,
    movement_reason text,
    recorded_by integer NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    batch_id integer,
    CONSTRAINT chk_stock_movement_locations CHECK (
        from_location_id IS DISTINCT FROM to_location_id
    ),
    CONSTRAINT chk_stock_movement_quantity CHECK (
        quantity > 0
    ),
    CONSTRAINT chk_stock_movement_type CHECK (
        movement_type = ANY (
            ARRAY[
                'Receipt',
                'Issue',
                'Return',
                'Transfer',
                'Adjustment In',
                'Adjustment Out',
                'Wastage',
                'Reservation',
                'Reservation Release'
            ]
        )
    )
);

ALTER TABLE inventory.stock_movements OWNER TO postgres;

ALTER TABLE inventory.stock_movements
    ALTER COLUMN stock_movement_id ADD GENERATED ALWAYS AS IDENTITY (
        SEQUENCE NAME inventory.stock_movements_stock_movement_id_seq
        START WITH 1
        INCREMENT BY 1
        NO MINVALUE
        NO MAXVALUE
        CACHE 1
    );