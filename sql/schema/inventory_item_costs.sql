CREATE TABLE inventory.item_costs (
    item_cost_id integer NOT NULL,
    item_id integer NOT NULL,
    cost_method character varying(20) DEFAULT 'Weighted Average'::character varying NOT NULL,
    unit_cost numeric(15,4) NOT NULL,
    currency_id integer NOT NULL,
    effective_date date NOT NULL,
    source_type character varying(40),
    source_reference_id integer,
    recorded_by integer NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_item_cost_method CHECK (((cost_method)::text = ANY ((ARRAY['FIFO'::character varying, 'Weighted Average'::character varying, 'Standard Cost'::character varying])::text[]))),
    CONSTRAINT chk_item_unit_cost CHECK ((unit_cost >= (0)::numeric))
);

ALTER TABLE inventory.item_costs OWNER TO postgres;

ALTER TABLE inventory.item_costs ALTER COLUMN item_cost_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME inventory.item_costs_item_cost_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);