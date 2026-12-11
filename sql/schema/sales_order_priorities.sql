CREATE TABLE sales.order_priorities (
    priority_id integer NOT NULL,
    order_id integer NOT NULL,
    priority_level character varying(20) DEFAULT 'Normal'::character varying NOT NULL,
    priority_reason text NOT NULL,
    assigned_by integer NOT NULL,
    assigned_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    reviewed_by integer,
    review_date timestamp with time zone,
    CONSTRAINT chk_order_priority_level CHECK (((priority_level)::text = ANY ((ARRAY['Low'::character varying, 'Normal'::character varying, 'High'::character varying, 'Urgent'::character varying])::text[]))),
    CONSTRAINT chk_order_priority_reason CHECK ((length(TRIM(BOTH FROM priority_reason)) > 0))
);

ALTER TABLE sales.order_priorities OWNER TO postgres;

ALTER TABLE sales.order_priorities ALTER COLUMN priority_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME sales.order_priorities_priority_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);