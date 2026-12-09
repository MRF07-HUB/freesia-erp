CREATE TABLE finance.supplier_delivery_inspections (
    inspection_id integer NOT NULL,
    grn_id integer NOT NULL,
    grn_item_id integer NOT NULL,
    inspection_type character varying(20) NOT NULL,
    inspection_result character varying(20) NOT NULL,
    inspected_by integer NOT NULL,
    inspection_date timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    findings text,
    corrective_action text,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_supplier_inspection_result CHECK (((inspection_result)::text = ANY ((ARRAY['Passed'::character varying, 'Failed'::character varying, 'Partially Passed'::character varying])::text[]))),
    CONSTRAINT chk_supplier_inspection_type CHECK (((inspection_type)::text = ANY ((ARRAY['Quantity'::character varying, 'Quality'::character varying])::text[])))
);

ALTER TABLE finance.supplier_delivery_inspections OWNER TO postgres;

ALTER TABLE finance.supplier_delivery_inspections ALTER COLUMN inspection_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME finance.supplier_delivery_inspections_inspection_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);