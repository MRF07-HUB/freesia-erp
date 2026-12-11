CREATE TABLE sales.order_internal_notes (
    note_id integer NOT NULL,
    order_id integer NOT NULL,
    note_category character varying(40) NOT NULL,
    note_content text NOT NULL,
    created_by integer NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    is_confidential boolean DEFAULT false NOT NULL,
    CONSTRAINT chk_order_note_category CHECK (((note_category)::text = ANY ((ARRAY['Production'::character varying, 'Customer Service'::character varying, 'Finance'::character varying, 'Quality Control'::character varying, 'Inventory'::character varying, 'Dispatch'::character varying, 'Management'::character varying, 'Other'::character varying])::text[]))),
    CONSTRAINT chk_order_note_content CHECK ((length(TRIM(BOTH FROM note_content)) > 0))
);

ALTER TABLE sales.order_internal_notes OWNER TO postgres;

ALTER TABLE sales.order_internal_notes ALTER COLUMN note_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME sales.order_internal_notes_note_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);