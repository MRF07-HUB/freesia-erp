
CREATE TABLE finance.supplier_contracts (
    contract_id integer NOT NULL,
    contract_reference character varying(50) NOT NULL,
    supplier_id integer NOT NULL,
    contract_title character varying(150) NOT NULL,
    contract_start_date date NOT NULL,
    contract_end_date date,
    contract_value numeric(14,2),
    currency_id integer,
    payment_terms text,
    delivery_terms text,
    contract_status character varying(20) DEFAULT 'Draft'::character varying NOT NULL,
    prepared_by integer NOT NULL,
    approved_by integer,
    approval_date timestamp with time zone,
    contract_document_location text,
    contract_notes text,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_supplier_contract_dates CHECK (((contract_end_date IS NULL) OR (contract_end_date >= contract_start_date))),
    CONSTRAINT chk_supplier_contract_status CHECK (((contract_status)::text = ANY ((ARRAY['Draft'::character varying, 'Pending Approval'::character varying, 'Active'::character varying, 'Expired'::character varying, 'Terminated'::character varying, 'Cancelled'::character varying])::text[]))),
    CONSTRAINT chk_supplier_contract_title CHECK ((length(TRIM(BOTH FROM contract_title)) > 0)),
    CONSTRAINT chk_supplier_contract_value CHECK (((contract_value IS NULL) OR (contract_value >= (0)::numeric)))
);

ALTER TABLE finance.supplier_contracts OWNER TO postgres;

ALTER TABLE finance.supplier_contracts ALTER COLUMN contract_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME finance.supplier_contracts_contract_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);
