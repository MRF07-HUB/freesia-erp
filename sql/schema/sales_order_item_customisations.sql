CREATE TABLE sales.order_item_customisations (
    customisation_id integer NOT NULL,
    order_item_id integer NOT NULL,
    customisation_description text NOT NULL,
    additional_quantity numeric(12,3) DEFAULT 0 NOT NULL,
    additional_unit character varying(20),
    additional_price numeric(12,2) DEFAULT 0 NOT NULL,
    approved_by integer,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_customisation_description CHECK ((length(TRIM(BOTH FROM customisation_description)) > 0)),
    CONSTRAINT chk_customisation_price CHECK ((additional_price >= (0)::numeric)),
    CONSTRAINT chk_customisation_quantity CHECK ((additional_quantity >= (0)::numeric))
);

ALTER TABLE sales.order_item_customisations OWNER TO postgres;

ALTER TABLE sales.order_item_customisations ALTER COLUMN customisation_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME sales.order_item_customisations_customisation_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);