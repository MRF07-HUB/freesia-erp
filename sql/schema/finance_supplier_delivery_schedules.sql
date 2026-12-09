CREATE TABLE finance.supplier_delivery_schedules (
    delivery_schedule_id integer NOT NULL,
    supplier_id integer NOT NULL,
    supplier_branch_id integer,
    purchase_order_id integer,
    scheduled_delivery_date date NOT NULL,
    expected_delivery_time time without time zone,
    delivery_frequency character varying(20),
    delivery_status character varying(20) DEFAULT 'Scheduled'::character varying NOT NULL,
    confirmed_by_supplier boolean DEFAULT false NOT NULL,
    recorded_by integer NOT NULL,
    delivery_notes text,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_supplier_delivery_frequency CHECK (((delivery_frequency IS NULL) OR ((delivery_frequency)::text = ANY ((ARRAY['One Time'::character varying, 'Daily'::character varying, 'Weekly'::character varying, 'Monthly'::character varying])::text[])))),
    CONSTRAINT chk_supplier_delivery_schedule_status CHECK (((delivery_status)::text = ANY ((ARRAY['Scheduled'::character varying, 'Confirmed'::character varying, 'Delayed'::character varying, 'Delivered'::character varying, 'Cancelled'::character varying])::text[])))
);

ALTER TABLE finance.supplier_delivery_schedules OWNER TO postgres;

ALTER TABLE finance.supplier_delivery_schedules ALTER COLUMN delivery_schedule_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME finance.supplier_delivery_schedules_delivery_schedule_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);