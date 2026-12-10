CREATE TABLE inventory.stock_adjustments (
    adjustment_id integer NOT NULL,
    adjustment_reference character varying(50) NOT NULL,
    item_id integer NOT NULL,
    storage_location_id integer NOT NULL,
    batch_id integer,
    adjustment_type character varying(30) NOT NULL,
    system_quantity numeric(15,3) NOT NULL,
    physical_quantity numeric(15,3) NOT NULL,
    adjustment_quantity numeric(15,3)
        GENERATED ALWAYS AS ((physical_quantity - system_quantity)) STORED,
    adjustment_reason text NOT NULL,
    requested_by integer NOT NULL,
    approved_by integer,
    approval_status character varying(20) DEFAULT 'Pending'::character varying NOT NULL,
    adjustment_date timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_adjustment_approval CHECK (
        approval_status = ANY (
            ARRAY['Pending', 'Approved', 'Rejected', 'Cancelled']
        )
    ),
    CONSTRAINT chk_adjustment_quantities CHECK (
        system_quantity >= 0
        AND physical_quantity >= 0
    ),
    CONSTRAINT chk_adjustment_type CHECK (
        adjustment_type = ANY (
            ARRAY[
                'Stock Correction',
                'Wastage',
                'Damage',
                'Expiry',
                'Stock Gain',
                'Stock Loss'
            ]
        )
    )
);

ALTER TABLE inventory.stock_adjustments OWNER TO postgres;

ALTER TABLE inventory.stock_adjustments
    ALTER COLUMN adjustment_id ADD GENERATED ALWAYS AS IDENTITY (
        SEQUENCE NAME inventory.stock_adjustments_adjustment_id_seq
        START WITH 1
        INCREMENT BY 1
        NO MINVALUE
        NO MAXVALUE
        CACHE 1
    );