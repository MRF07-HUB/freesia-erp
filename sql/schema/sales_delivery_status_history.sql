CREATE TABLE sales.delivery_status_history (
    delivery_status_history_id integer NOT NULL,
    delivery_id integer NOT NULL,
    previous_status character varying(30),
    new_status character varying(30) NOT NULL,
    status_reason text,
    changed_by integer NOT NULL,
    changed_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_delivery_history_status CHECK (((new_status)::text = ANY ((ARRAY['Pending'::character varying, 'Ready for Dispatch'::character varying, 'Dispatched'::character varying, 'In Transit'::character varying, 'Delivered'::character varying, 'Failed'::character varying, 'Returned'::character varying, 'Redelivery Required'::character varying])::text[])))
);

ALTER TABLE sales.delivery_status_history OWNER TO postgres;

ALTER TABLE sales.delivery_status_history ALTER COLUMN delivery_status_history_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME sales.delivery_status_history_delivery_status_history_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);