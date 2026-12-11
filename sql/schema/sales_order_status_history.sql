CREATE TABLE sales.order_status_history (
    status_history_id integer NOT NULL,
    order_id integer NOT NULL,
    previous_status character varying(30),
    new_status character varying(30) NOT NULL,
    change_reason text,
    changed_by integer NOT NULL,
    changed_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_order_history_status CHECK (((new_status)::text = ANY ((ARRAY['Pending'::character varying, 'Under Review'::character varying, 'Confirmed'::character varying, 'Awaiting Payment'::character varying, 'Ready for Production'::character varying, 'In Production'::character varying, 'Completed'::character varying, 'Cancelled'::character varying])::text[])))
);

ALTER TABLE sales.order_status_history OWNER TO postgres;

ALTER TABLE sales.order_status_history ALTER COLUMN status_history_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME sales.order_status_history_status_history_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);