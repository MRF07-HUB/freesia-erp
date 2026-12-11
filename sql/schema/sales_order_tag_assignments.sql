CREATE TABLE sales.order_tag_assignments (
    order_tag_assignment_id integer NOT NULL,
    order_id integer NOT NULL,
    tag_id integer NOT NULL,
    assigned_by integer NOT NULL,
    assigned_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);

ALTER TABLE sales.order_tag_assignments OWNER TO postgres;

ALTER TABLE sales.order_tag_assignments ALTER COLUMN order_tag_assignment_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME sales.order_tag_assignments_order_tag_assignment_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);