CREATE TABLE production.quality_inspections (
    inspection_id integer NOT NULL,
    production_order_id integer NOT NULL,
    inspection_stage character varying(30) NOT NULL,
    inspection_result character varying(20) NOT NULL,
    findings text,
    corrective_action text,
    inspected_by integer,
    inspection_date timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    production_batch_id integer,
    quantity_inspected numeric(12,3),
    quantity_passed numeric(12,3),
    quantity_rejected numeric(12,3),
    CONSTRAINT chk_quality_inspection_quantities CHECK ((((quantity_inspected IS NULL) AND (quantity_passed IS NULL) AND (quantity_rejected IS NULL)) OR ((quantity_inspected > (0)::numeric) AND (quantity_passed >= (0)::numeric) AND (quantity_rejected >= (0)::numeric) AND ((quantity_passed + quantity_rejected) <= quantity_inspected)))),
    CONSTRAINT chk_quality_inspection_result_consistency CHECK ((((quantity_inspected IS NULL) AND (quantity_passed IS NULL) AND (quantity_rejected IS NULL)) OR (((inspection_result)::text = 'Pending'::text) AND (quantity_passed = (0)::numeric) AND (quantity_rejected = (0)::numeric)) OR (((inspection_result)::text = 'Passed'::text) AND (quantity_passed > quantity_rejected)) OR (((inspection_result)::text = 'Failed'::text) AND (quantity_rejected >= quantity_passed)))),
    CONSTRAINT quality_inspections_inspection_result_check CHECK (((inspection_result)::text = ANY ((ARRAY['Passed'::character varying, 'Failed'::character varying, 'Pending'::character varying])::text[]))),
    CONSTRAINT quality_inspections_inspection_stage_check CHECK (((inspection_stage)::text = ANY ((ARRAY['Pre-Production'::character varying, 'Post-Production'::character varying, 'Pre-Packaging'::character varying, 'Post-Packaging'::character varying])::text[])))
);

ALTER TABLE production.quality_inspections OWNER TO postgres;

ALTER TABLE production.quality_inspections ALTER COLUMN inspection_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME production.quality_inspections_inspection_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);