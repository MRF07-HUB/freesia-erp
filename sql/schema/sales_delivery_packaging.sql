CREATE TABLE sales.delivery_packaging (
    delivery_packaging_id integer NOT NULL,
    delivery_id integer NOT NULL,
    packaging_description character varying(150) NOT NULL,
    packaging_category character varying(40) NOT NULL,
    quantity_used numeric(12,3) NOT NULL,
    unit_of_measure character varying(20) NOT NULL,
    unit_cost numeric(12,2) DEFAULT 0 NOT NULL,
    total_cost numeric(14,2) GENERATED ALWAYS AS ((quantity_used * unit_cost)) STORED,
    recorded_by integer NOT NULL,
    recorded_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_delivery_packaging_category CHECK (((packaging_category)::text = ANY ((ARRAY['Insulated Pack'::character varying, 'Ice Pack'::character varying, 'Carton'::character varying, 'Nylon'::character varying, 'Label'::character varying, 'Other'::character varying])::text[]))),
    CONSTRAINT chk_delivery_packaging_cost CHECK ((unit_cost >= (0)::numeric)),
    CONSTRAINT chk_delivery_packaging_description CHECK ((length(TRIM(BOTH FROM packaging_description)) > 0)),
    CONSTRAINT chk_delivery_packaging_quantity CHECK ((quantity_used > (0)::numeric))
);

ALTER TABLE sales.delivery_packaging OWNER TO postgres;

ALTER TABLE sales.delivery_packaging ALTER COLUMN delivery_packaging_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME sales.delivery_packaging_delivery_packaging_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);