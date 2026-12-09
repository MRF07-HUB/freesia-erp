
CREATE TABLE inventory.goods_receipt_items (
    goods_receipt_item_id integer NOT NULL,
    goods_receipt_id integer NOT NULL,
    purchase_order_item_id integer NOT NULL,
    item_id integer NOT NULL,
    ordered_quantity numeric(15,3) NOT NULL,
    received_quantity numeric(15,3) NOT NULL,
    accepted_quantity numeric(15,3) DEFAULT 0 NOT NULL,
    rejected_quantity numeric(15,3) DEFAULT 0 NOT NULL,
    unit_id integer NOT NULL,
    inspection_notes text,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_goods_receipt_item_quantities CHECK (((ordered_quantity > (0)::numeric) AND (received_quantity >= (0)::numeric) AND (accepted_quantity >= (0)::numeric) AND (rejected_quantity >= (0)::numeric) AND ((accepted_quantity + rejected_quantity) <= received_quantity)))
);
