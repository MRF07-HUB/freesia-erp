CREATE TABLE sales.customer_feedback (
    feedback_id integer NOT NULL,
    customer_id integer NOT NULL,
    order_id integer,
    feedback_channel character varying(20) NOT NULL,
    rating integer,
    feedback_comments text,
    received_by integer,
    feedback_date timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_feedback_channel CHECK (((feedback_channel)::text = ANY ((ARRAY['WhatsApp'::character varying, 'Phone'::character varying])::text[]))),
    CONSTRAINT chk_feedback_rating CHECK (((rating IS NULL) OR ((rating >= 1) AND (rating <= 5)))
);

ALTER TABLE sales.customer_feedback OWNER TO postgres;

ALTER TABLE sales.customer_feedback ALTER COLUMN feedback_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME sales.customer_feedback_feedback_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);