CREATE TABLE finance.goods_received_note_items (
    grn_item_id integer NOT NULL,
    grn_id integer NOT NULL,
    purchase_order_item_id integer NOT NULL,
    quantity_received numeric(14,3) NOT NULL,
    quantity_accepted numeric(14,3) DEFAULT 0 NOT NULL,
    quantity_rejected numeric(14,3) DEFAULT 0 NOT NULL,
    unit_of_measure character varying(30) NOT NULL,
    rejection_reason text,
    item_notes text,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_grn_item_unit CHECK ((length(TRIM(BOTH FROM unit_of_measure)) > 0)),
    CONSTRAINT chk_grn_quantity_accepted CHECK ((quantity_accepted >= (0)::numeric)),
    CONSTRAINT chk_grn_quantity_balance CHECK (((quantity_accepted + quantity_rejected) <= quantity_received)),
    CONSTRAINT chk_grn_quantity_received CHECK ((quantity_received > (0)::numeric)),
    CONSTRAINT chk_grn_quantity_rejected CHECK ((quantity_rejected >= (0)::numeric))
);

ALTER TABLE finance.goods_received_note_items OWNER TO postgres;

ALTER TABLE finance.goods_received_note_items ALTER COLUMN grn_item_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME finance.goods_received_note_items_grn_item_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);