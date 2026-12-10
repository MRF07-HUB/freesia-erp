CREATE TABLE inventory.inventory_documents (
    inventory_document_id integer NOT NULL,
    document_reference character varying(50) NOT NULL,
    document_type character varying(40) NOT NULL,
    reference_type character varying(50) NOT NULL,
    reference_id integer NOT NULL,
    file_name character varying(255) NOT NULL,
    file_location text NOT NULL,
    uploaded_by integer NOT NULL,
    upload_date timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    document_notes text,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_inventory_document_type CHECK (((document_type)::text = ANY ((ARRAY['Delivery Note'::character varying, 'Inspection Report'::character varying, 'Stock Adjustment Approval'::character varying, 'Wastage Report'::character varying, 'Stocktake Report'::character varying, 'Disposal Approval'::character varying, 'Other'::character varying])::text[])))
);

ALTER TABLE inventory.inventory_documents OWNER TO postgres;

ALTER TABLE inventory.inventory_documents ALTER COLUMN inventory_document_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME inventory.inventory_documents_inventory_document_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);