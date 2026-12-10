CREATE TABLE inventory.stock_receipt_inspections (
    inspection_id integer NOT NULL,
    goods_receipt_item_id integer NOT NULL,
    inspection_type character varying(30) NOT NULL,
    inspection_result character varying(20) NOT NULL,
    inspected_by integer NOT NULL,
    inspection_date timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    quantity_inspected numeric(15,3),
    inspection_notes text,
    corrective_action text,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_quantity_inspected CHECK (
        quantity_inspected IS NULL OR quantity_inspected >= 0
    ),
    CONSTRAINT chk_receipt_inspection_result CHECK (
        inspection_result = ANY (
            ARRAY['Passed', 'Failed', 'Conditional']
        )
    ),
    CONSTRAINT chk_receipt_inspection_type CHECK (
        inspection_type = ANY (
            ARRAY['Quantity', 'Quality', 'Packaging', 'Temperature', 'Other']
        )
    )
);

ALTER TABLE inventory.stock_receipt_inspections OWNER TO postgres;

ALTER TABLE inventory.stock_receipt_inspections
    ALTER COLUMN inspection_id ADD GENERATED ALWAYS AS IDENTITY (
        SEQUENCE NAME inventory.stock_receipt_inspections_inspection_id_seq
        START WITH 1
        INCREMENT BY 1
        NO MINVALUE
        NO MAXVALUE
        CACHE 1
    );