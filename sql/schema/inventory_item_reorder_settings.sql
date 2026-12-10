CREATE TABLE inventory.item_reorder_settings (
    reorder_setting_id integer NOT NULL,
    item_id integer NOT NULL,
    preferred_supplier_id integer,
    reorder_level numeric(15,3) NOT NULL,
    reorder_quantity numeric(15,3) NOT NULL,
    maximum_stock_level numeric(15,3),
    lead_time_days integer,
    is_active boolean DEFAULT true NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_maximum_stock CHECK (((maximum_stock_level IS NULL) OR (maximum_stock_level >= reorder_level))),
    CONSTRAINT chk_reorder_level CHECK ((reorder_level >= (0)::numeric)),
    CONSTRAINT chk_reorder_quantity CHECK ((reorder_quantity > (0)::numeric)),
    CONSTRAINT chk_supplier_lead_time CHECK (((lead_time_days IS NULL) OR (lead_time_days >= 0)))
);

ALTER TABLE inventory.item_reorder_settings OWNER TO postgres;

ALTER TABLE inventory.item_reorder_settings ALTER COLUMN reorder_setting_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME inventory.item_reorder_settings_reorder_setting_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);