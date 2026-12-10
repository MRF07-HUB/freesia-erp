CREATE TABLE inventory.stock_balances (
    stock_balance_id integer NOT NULL,
    item_id integer NOT NULL,
    storage_location_id integer NOT NULL,
    quantity_on_hand numeric(15,3) DEFAULT 0 NOT NULL,
    quantity_reserved numeric(15,3) DEFAULT 0 NOT NULL,
    quantity_available numeric(15,3),
    last_updated timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_stock_quantities CHECK (
        quantity_on_hand >= 0
        AND quantity_reserved >= 0
        AND quantity_reserved <= quantity_on_hand
    )
);

ALTER TABLE inventory.stock_balances OWNER TO postgres;

ALTER TABLE inventory.stock_balances
    ALTER COLUMN stock_balance_id ADD GENERATED ALWAYS AS IDENTITY (
        SEQUENCE NAME inventory.stock_balances_stock_balance_id_seq
        START WITH 1
        INCREMENT BY 1
        NO MINVALUE
        NO MAXVALUE
        CACHE 1
    );