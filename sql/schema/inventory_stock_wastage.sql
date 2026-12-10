CREATE TABLE inventory.stock_wastage (
    wastage_id integer NOT NULL,
    wastage_reference character varying(50) NOT NULL,
    item_id integer NOT NULL,
    batch_id integer,
    storage_location_id integer,
    order_id integer,
    wastage_stage character varying(30) NOT NULL,
    wastage_quantity numeric(15,3) NOT NULL,
    wastage_reason text NOT NULL,
    recorded_by integer NOT NULL,
    approved_by integer,
    verified_by integer,
    approval_status character varying(20) DEFAULT 'Pending'::character varying NOT NULL,
    wastage_date timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_wastage_approval CHECK (
        ((approval_status)::text = ANY (
            (ARRAY[
                'Pending'::character varying,
                'Approved'::character varying,
                'Rejected'::character varying,
                'Cancelled'::character varying
            ])::text[]
        ))
    ),
    CONSTRAINT chk_wastage_quantity CHECK (
        (wastage_quantity > (0)::numeric)
    ),
    CONSTRAINT chk_wastage_stage CHECK (
        ((wastage_stage)::text = ANY (
            (ARRAY[
                'Preparation'::character varying,
                'Cooking'::character varying,
                'Cooling'::character varying,
                'Packaging'::character varying,
                'Storage'::character varying,
                'Other'::character varying
            ])::text[]
        ))
    )
);

ALTER TABLE inventory.stock_wastage OWNER TO postgres;

ALTER TABLE inventory.stock_wastage
    ALTER COLUMN wastage_id ADD GENERATED ALWAYS AS IDENTITY (
        SEQUENCE NAME inventory.stock_wastage_wastage_id_seq
        START WITH 1
        INCREMENT BY 1
        NO MINVALUE
        NO MAXVALUE
        CACHE 1
    );