
CREATE TABLE finance.supplier_branch_contacts (
    branch_contact_id integer NOT NULL,
    supplier_branch_id integer NOT NULL,
    contact_name character varying(150) NOT NULL,
    job_title character varying(100),
    department character varying(100),
    phone_number character varying(30),
    email character varying(100),
    contact_role character varying(30) NOT NULL,
    is_primary_contact boolean DEFAULT false NOT NULL,
    is_active boolean DEFAULT true NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_supplier_branch_contact_name CHECK ((length(TRIM(BOTH FROM contact_name)) > 0)),
    CONSTRAINT chk_supplier_branch_contact_role CHECK (((contact_role)::text = ANY ((ARRAY['Sales'::character varying, 'Delivery'::character varying, 'Accounts'::character varying, 'Management'::character varying, 'General'::character varying, 'Other'::character varying])::text[])))
);

ALTER TABLE finance.supplier_branch_contacts OWNER TO postgres;

ALTER TABLE finance.supplier_branch_contacts ALTER COLUMN branch_contact_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME finance.supplier_branch_contacts_branch_contact_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);
