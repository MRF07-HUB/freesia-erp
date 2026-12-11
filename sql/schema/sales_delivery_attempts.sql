CREATE TABLE sales.delivery_attempts (
    delivery_attempt_id integer NOT NULL,
    delivery_id integer NOT NULL,
    attempt_number integer NOT NULL,
    attempt_date timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    attempt_status character varying(30) NOT NULL,
    failure_reason text,
    handled_by integer,
    next_action character varying(30),
    next_action_date date,
    attempt_notes text,
    CONSTRAINT chk_delivery_attempt_number CHECK ((attempt_number > 0)),
    CONSTRAINT chk_delivery_attempt_status CHECK (((attempt_status)::text = ANY ((ARRAY['Successful'::character varying, 'Failed'::character varying, 'Customer Unavailable'::character varying, 'Customer Unreachable'::character varying, 'Rescheduled'::character varying])::text[])))
);

ALTER TABLE sales.delivery_attempts OWNER TO postgres;

ALTER TABLE sales.delivery_attempts ALTER COLUMN delivery_attempt_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME sales.delivery_attempts_delivery_attempt_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);