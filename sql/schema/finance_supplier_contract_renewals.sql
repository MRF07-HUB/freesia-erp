
CREATE TABLE finance.supplier_contract_renewals (
    renewal_id integer NOT NULL,
    contract_id integer NOT NULL,
    renewal_reference character varying(50) NOT NULL,
    current_expiry_date date NOT NULL,
    proposed_start_date date NOT NULL,
    proposed_end_date date,
    proposed_contract_value numeric(14,2),
    renewal_status character varying(20) DEFAULT 'Pending'::character varying NOT NULL,
    requested_by integer NOT NULL,
    reviewed_by integer,
    review_date timestamp with time zone,
    renewal_comments text,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_contract_renewal_dates CHECK (((proposed_end_date IS NULL) OR (proposed_end_date >= proposed_start_date))),
    CONSTRAINT chk_contract_renewal_status CHECK (((renewal_status)::text = ANY ((ARRAY['Pending'::character varying, 'Approved'::character varying, 'Rejected'::character varying, 'Completed'::character varying, 'Cancelled'::character varying])::text[]))),
    CONSTRAINT chk_contract_renewal_value CHECK (((proposed_contract_value IS NULL) OR (proposed_contract_value >= (0)::numeric)))
);

ALTER TABLE finance.supplier_contract_renewals OWNER TO postgres;

ALTER TABLE finance.supplier_contract_renewals ALTER COLUMN renewal_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME finance.supplier_contract_renewals_renewal_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);
