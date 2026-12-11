CREATE TABLE sales.returned_meal_inspections (
    inspection_id integer NOT NULL,
    delivery_id integer NOT NULL,
    inspected_by_qc integer NOT NULL,
    inspected_by_storekeeper integer NOT NULL,
    inspection_date timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    product_condition text NOT NULL,
    temperature_record numeric(5,2),
    inspection_result character varying(30) NOT NULL,
    management_decision character varying(30),
    decision_by integer,
    decision_date timestamp with time zone,
    inspection_notes text,
    CONSTRAINT chk_return_inspection_result CHECK (((inspection_result)::text = ANY ((ARRAY['Acceptable'::character varying, 'Damaged'::character varying, 'Temperature Concern'::character varying, 'Expired'::character varying, 'Rejected'::character varying])::text[]))),
    CONSTRAINT chk_return_management_decision CHECK (((management_decision IS NULL) OR ((management_decision)::text = ANY ((ARRAY['Return to Stock'::character varying, 'Dispose'::character varying, 'Further Investigation'::character varying, 'Other'::character varying])::text[])))),
    CONSTRAINT chk_return_product_condition CHECK ((length(TRIM(BOTH FROM product_condition)) > 0))
);

ALTER TABLE sales.returned_meal_inspections OWNER TO postgres;

ALTER TABLE sales.returned_meal_inspections ALTER COLUMN inspection_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME sales.returned_meal_inspections_inspection_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);