
CREATE TABLE finance.supplier_branches (
    supplier_branch_id integer NOT NULL,
    supplier_id integer NOT NULL,
    branch_name character varying(150) NOT NULL,
    branch_code character varying(30),
    contact_person character varying(100),
    phone_number character varying(30),
    email character varying(100),
    address text NOT NULL,
    city character varying(100),
    state character varying(100),
    country character varying(100) DEFAULT 'Nigeria'::character varying NOT NULL,
    is_primary_branch boolean DEFAULT false NOT NULL,
    is_active boolean DEFAULT true NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_supplier_branch_address CHECK ((length(TRIM(BOTH FROM address)) > 0)),
    CONSTRAINT chk_supplier_branch_name CHECK ((length(TRIM(BOTH FROM branch_name)) > 0))
);

ALTER TABLE finance.supplier_branches OWNER TO postgres;

ALTER TABLE finance.supplier_branches ALTER COLUMN supplier_branch_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME finance.supplier_branches_supplier_branch_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);
