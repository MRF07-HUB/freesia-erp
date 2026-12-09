
CREATE TABLE finance.supplier_communications (
    communication_id integer NOT NULL,
    supplier_id integer NOT NULL,
    communication_reference character varying(50) NOT NULL,
    communication_type character varying(30) NOT NULL,
    communication_date timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    subject character varying(200) NOT NULL,
    communication_details text NOT NULL,
    related_purchase_order_id integer,
    related_contract_id integer,
    recorded_by integer NOT NULL,
    follow_up_required boolean DEFAULT false NOT NULL,
    follow_up_date date,
    follow_up_status character varying(20) DEFAULT 'Not Required'::character varying NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_supplier_communication_details CHECK ((length(TRIM(BOTH FROM communication_details)) > 0)),
    CONSTRAINT chk_supplier_communication_subject CHECK ((length(TRIM(BOTH FROM subject)) > 0)),
    CONSTRAINT chk_supplier_communication_type CHECK (((communication_type)::text = ANY ((ARRAY['Phone Call'::character varying, 'Email'::character varying, 'Meeting'::character varying, 'WhatsApp'::character varying, 'Other'::character varying])::text[]))),
    CONSTRAINT chk_supplier_follow_up_date CHECK (((follow_up_required = true) OR (follow_up_date IS NULL))),
    CONSTRAINT chk_supplier_follow_up_status CHECK (((follow_up_status)::text = ANY ((ARRAY['Not Required'::character varying, 'Pending'::character varying, 'Completed'::character varying, 'Cancelled'::character varying])::text[])))
);

ALTER TABLE finance.supplier_communications OWNER TO postgres;

ALTER TABLE finance.supplier_communications ALTER COLUMN communication_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME finance.supplier_communications_communication_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);
