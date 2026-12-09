CREATE TABLE finance.customer_payment_status_history (
    history_id integer NOT NULL,
    payment_id integer NOT NULL,
    previous_status character varying(30),
    new_status character varying(30) NOT NULL,
    changed_by integer NOT NULL,
    change_reason text NOT NULL,
    changed_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);

ALTER TABLE finance.customer_payment_status_history OWNER TO postgres;

CREATE SEQUENCE finance.customer_payment_status_history_history_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;