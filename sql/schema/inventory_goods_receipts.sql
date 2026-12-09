
CREATE TABLE inventory.goods_receipts (
    goods_receipt_id integer NOT NULL,
    receipt_reference character varying(50) NOT NULL,
    purchase_order_id integer NOT NULL,
    supplier_id integer NOT NULL,
    receipt_date timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    delivery_note_number character varying(100),
    received_by integer NOT NULL,
    inspection_status character varying(20) DEFAULT 'Pending'::character varying NOT NULL,
    receipt_status character varying(20) DEFAULT 'Draft'::character varying NOT NULL,
    remarks text,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    posting_status character varying(20) DEFAULT 'Pending'::character varying NOT NULL,
    posted_at timestamp with time zone,
    CONSTRAINT chk_goods_receipt_inspection CHECK (((inspection_status)::text = ANY ((ARRAY['Pending'::character varying, 'Passed'::character varying, 'Failed'::character varying, 'Partially Passed'::character varying])::text[]))),
    CONSTRAINT chk_goods_receipt_posting_status CHECK (((posting_status)::text = ANY ((ARRAY['Pending'::character varying, 'Posted'::character varying])::text[]))),
    CONSTRAINT chk_goods_receipt_status CHECK (((receipt_status)::text = ANY ((ARRAY['Draft'::character varying, 'Received'::character varying, 'Cancelled'::character varying])::text[])))
);
