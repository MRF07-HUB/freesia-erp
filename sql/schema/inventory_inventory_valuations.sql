CREATE TABLE inventory.inventory_valuations (
    valuation_id integer NOT NULL,
    valuation_reference character varying(50) NOT NULL,
    item_id integer NOT NULL,
    storage_location_id integer,
    valuation_date date NOT NULL,
    quantity_valued numeric(15,3) NOT NULL,
    unit_cost numeric(15,4) NOT NULL,
    total_value numeric(18,4) GENERATED ALWAYS AS ((quantity_valued * unit_cost)) STORED,
    currency_id integer NOT NULL,
    valuation_method character varying(20) NOT NULL,
    prepared_by integer NOT NULL,
    approved_by integer,
    valuation_status character varying(20) DEFAULT 'Draft'::character varying NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_valuation_method CHECK (((valuation_method)::text = ANY ((ARRAY['FIFO'::character varying, 'Weighted Average'::character varying, 'Standard Cost'::character varying])::text[]))),
    CONSTRAINT chk_valuation_quantities CHECK (((quantity_valued >= (0)::numeric) AND (unit_cost >= (0)::numeric))),
    CONSTRAINT chk_valuation_status CHECK (((valuation_status)::text = ANY ((ARRAY['Draft'::character varying, 'Pending Approval'::character varying, 'Approved'::character varying, 'Rejected'::character varying])::text[])))
);

ALTER TABLE inventory.inventory_valuations OWNER TO postgres;

ALTER TABLE inventory.inventory_valuations ALTER COLUMN valuation_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME inventory.inventory_valuations_valuation_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);