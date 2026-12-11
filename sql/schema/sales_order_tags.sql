CREATE TABLE sales.order_tags (
    tag_id integer NOT NULL,
    tag_name character varying(80) NOT NULL,
    tag_description text,
    is_active boolean DEFAULT true NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_order_tag_name CHECK ((length(TRIM(BOTH FROM tag_name)) > 0))
);

ALTER TABLE sales.order_tags OWNER TO postgres;

ALTER TABLE sales.order_tags ALTER COLUMN tag_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME sales.order_tags_tag_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);