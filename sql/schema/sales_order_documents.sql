CREATE TABLE sales.order_documents (
    document_id integer NOT NULL,
    order_id integer NOT NULL,
    document_name character varying(200) NOT NULL,
    document_type character varying(40) NOT NULL,
    file_location text NOT NULL,
    uploaded_by integer NOT NULL,
    uploaded_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    document_description text,
    is_active boolean DEFAULT true NOT NULL,
    CONSTRAINT chk_order_document_location CHECK ((length(TRIM(BOTH FROM file_location)) > 0)),
    CONSTRAINT chk_order_document_name CHECK ((length(TRIM(BOTH FROM document_name)) > 0)),
    CONSTRAINT chk_order_document_type CHECK (((document_type)::text = ANY ((ARRAY['Customer Instruction'::character varying, 'Payment Evidence'::character varying, 'Delivery Document'::character varying, 'Order Specification'::character varying, 'Other'::character varying])::text[])))
);

ALTER TABLE sales.order_documents OWNER TO postgres;

ALTER TABLE sales.order_documents ALTER COLUMN document_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME sales.order_documents_document_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);