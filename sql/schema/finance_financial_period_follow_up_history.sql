CREATE TABLE finance.financial_period_follow_up_history (
    history_id integer NOT NULL,
    follow_up_id integer NOT NULL,
    previous_status character varying(20),
    new_status character varying(20) NOT NULL,
    changed_by integer,
    change_notes text,
    changed_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    action_type character varying(30) DEFAULT 'Status Change'::character varying NOT NULL,
    CONSTRAINT chk_follow_up_history_new_status CHECK (((new_status)::text = ANY ((ARRAY['Open'::character varying, 'In Progress'::character varying, 'Resolved'::character varying, 'Closed'::character varying, 'Deferred'::character varying])::text[]))),
    CONSTRAINT financial_period_follow_up_history_action_type_check CHECK (((action_type)::text = ANY ((ARRAY['Status Change'::character varying, 'Reopening'::character varying])::text[])))
);

ALTER TABLE finance.financial_period_follow_up_history OWNER TO postgres;

CREATE SEQUENCE finance.financial_period_follow_up_history_history_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;

ALTER SEQUENCE finance.financial_period_follow_up_history_history_id_seq OWNER TO postgres;