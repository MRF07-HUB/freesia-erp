CREATE TABLE sales.customer_follow_ups (
    follow_up_id integer NOT NULL,
    customer_id integer NOT NULL,
    order_id integer,
    communication_id integer,
    follow_up_subject character varying(150) NOT NULL,
    follow_up_details text,
    assigned_to integer NOT NULL,
    due_date timestamp with time zone NOT NULL,
    follow_up_status character varying(20) DEFAULT 'Pending'::character varying NOT NULL,
    completed_at timestamp with time zone,
    completion_notes text,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_follow_up_status CHECK (((follow_up_status)::text = ANY ((ARRAY['Pending'::character varying, 'In Progress'::character varying, 'Completed'::character varying, 'Cancelled'::character varying])::text[]))),
    CONSTRAINT chk_follow_up_subject CHECK ((length(TRIM(BOTH FROM follow_up_subject)) > 0))
);

ALTER TABLE sales.customer_follow_ups OWNER TO postgres;

ALTER TABLE sales.customer_follow_ups ALTER COLUMN follow_up_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME sales.customer_follow_ups_follow_up_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);