CREATE TABLE inventory.stock_reservations (
    reservation_id integer NOT NULL,
    reservation_reference character varying(50) NOT NULL,
    order_id integer NOT NULL,
    item_id integer NOT NULL,
    batch_id integer,
    storage_location_id integer NOT NULL,
    reserved_quantity numeric(15,3) NOT NULL,
    released_quantity numeric(15,3) DEFAULT 0 NOT NULL,
    reservation_status character varying(20) DEFAULT 'Active'::character varying NOT NULL,
    reserved_by integer NOT NULL,
    reservation_date timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_reservation_quantities CHECK (
        reserved_quantity > 0
        AND released_quantity >= 0
        AND released_quantity <= reserved_quantity
    ),
    CONSTRAINT chk_reservation_status CHECK (
        reservation_status = ANY (
            ARRAY[
                'Active',
                'Partially Released',
                'Released',
                'Consumed',
                'Cancelled'
            ]
        )
    )
);

ALTER TABLE inventory.stock_reservations OWNER TO postgres;

ALTER TABLE inventory.stock_reservations
    ALTER COLUMN reservation_id ADD GENERATED ALWAYS AS IDENTITY (
        SEQUENCE NAME inventory.stock_reservations_reservation_id_seq
        START WITH 1
        INCREMENT BY 1
        NO MINVALUE
        NO MAXVALUE
        CACHE 1
    );