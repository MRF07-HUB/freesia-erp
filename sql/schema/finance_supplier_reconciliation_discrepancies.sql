CREATE TABLE finance.supplier_reconciliation_discrepancies (
    discrepancy_id integer NOT NULL,
    reconciliation_id integer NOT NULL,
    discrepancy_type character varying(30) NOT NULL,
    reference_number character varying(100),
    discrepancy_amount numeric(14,2) NOT NULL,
    discrepancy_description text NOT NULL,
    resolution_status character varying(20) DEFAULT 'Outstanding'::character varying NOT NULL,
    resolution_action text,
    resolved_by integer,
    resolution_date timestamp with time zone,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_supplier_discrepancy_amount CHECK ((discrepancy_amount <> (0)::numeric)),
    CONSTRAINT chk_supplier_discrepancy_description CHECK ((length(TRIM(BOTH FROM discrepancy_description)) > 0)),
    CONSTRAINT chk_supplier_discrepancy_status CHECK (((resolution_status)::text = ANY ((ARRAY['Outstanding'::character varying, 'Under Investigation'::character varying, 'Resolved'::character varying, 'Written Off'::character varying])::text[]))),
    CONSTRAINT chk_supplier_discrepancy_type CHECK (((discrepancy_type)::text = ANY ((ARRAY['Missing Invoice'::character varying, 'Missing Payment'::character varying, 'Missing Credit Note'::character varying, 'Incorrect Amount'::character varying, 'Duplicate Transaction'::character varying, 'Other'::character varying])::text[])))
);

ALTER TABLE finance.supplier_reconciliation_discrepancies OWNER TO postgres;

ALTER TABLE finance.supplier_reconciliation_discrepancies ALTER COLUMN discrepancy_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME finance.supplier_reconciliation_discrepancies_discrepancy_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);