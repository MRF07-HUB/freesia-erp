CREATE TABLE production.production_batches (
    production_batch_id integer NOT NULL,
    batch_number character varying(50) NOT NULL,
    production_order_id integer NOT NULL,
    finished_item_id integer NOT NULL,
    recipe_id integer NOT NULL,
    planned_quantity integer NOT NULL,
    actual_quantity integer,
    output_unit_id integer NOT NULL,
    production_supervisor_id integer NOT NULL,
    production_date date NOT NULL,
    production_status character varying(30) DEFAULT 'Pending'::character varying NOT NULL,
    started_at timestamp with time zone,
    completed_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_batch_actual_quantity CHECK (((actual_quantity IS NULL) OR (actual_quantity >= 0))),
    CONSTRAINT chk_batch_completion_time CHECK (((completed_at IS NULL) OR (started_at IS NULL) OR (completed_at >= started_at))),
    CONSTRAINT chk_batch_planned_quantity CHECK ((planned_quantity > 0)),
    CONSTRAINT chk_batch_status CHECK (((production_status)::text = ANY ((ARRAY['Pending'::character varying, 'In Progress'::character varying, 'Completed'::character varying, 'On Hold'::character varying, 'Cancelled'::character varying])::text[])))
);

ALTER TABLE production.production_batches OWNER TO postgres;

CREATE SEQUENCE production.production_batches_production_batch_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;