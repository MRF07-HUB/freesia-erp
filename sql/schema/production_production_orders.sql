CREATE TABLE production.production_orders (
    production_order_id integer NOT NULL,
    order_id integer NOT NULL,
    recipe_id integer NOT NULL,
    planned_quantity integer NOT NULL,
    actual_quantity integer,
    production_status character varying(30) DEFAULT 'Pending'::character varying NOT NULL,
    planned_start_date date,
    planned_completion_date date,
    actual_start_date timestamp with time zone,
    actual_completion_date timestamp with time zone,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT production_orders_actual_quantity_check CHECK ((actual_quantity >= 0)),
    CONSTRAINT production_orders_planned_quantity_check CHECK ((planned_quantity > 0)),
    CONSTRAINT production_orders_production_status_check CHECK (((production_status)::text = ANY ((ARRAY['Pending'::character varying, 'In Progress'::character varying, 'Completed'::character varying, 'On Hold'::character varying, 'Cancelled'::character varying])::text[])))
);

ALTER TABLE production.production_orders OWNER TO postgres;

ALTER TABLE production.production_orders ALTER COLUMN production_order_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME production.production_orders_production_order_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);