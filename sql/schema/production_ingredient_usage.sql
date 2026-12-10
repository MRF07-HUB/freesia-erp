CREATE TABLE production.ingredient_usage (
    usage_id integer NOT NULL,
    production_order_id integer NOT NULL,
    item_id integer NOT NULL,
    planned_quantity numeric(12,3) NOT NULL,
    actual_quantity numeric(12,3) NOT NULL,
    unit_id integer NOT NULL,
    recorded_by integer,
    recorded_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    production_batch_id integer,
    CONSTRAINT ingredient_usage_actual_quantity_check CHECK ((actual_quantity >= (0)::numeric)),
    CONSTRAINT ingredient_usage_planned_quantity_check CHECK ((planned_quantity >= (0)::numeric))
);

ALTER TABLE production.ingredient_usage OWNER TO postgres;

ALTER TABLE production.ingredient_usage ALTER COLUMN usage_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME production.ingredient_usage_usage_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);