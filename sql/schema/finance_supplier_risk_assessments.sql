CREATE TABLE finance.supplier_risk_assessments (
    risk_assessment_id integer NOT NULL,
    supplier_id integer NOT NULL,
    assessment_reference character varying(50) NOT NULL,
    risk_category character varying(30) NOT NULL,
    risk_description text NOT NULL,
    likelihood_score integer NOT NULL,
    impact_score integer NOT NULL,
    risk_score integer GENERATED ALWAYS AS ((likelihood_score * impact_score)) STORED,
    risk_level character varying(20) NOT NULL,
    mitigation_action text,
    assessment_status character varying(20) DEFAULT 'Open'::character varying NOT NULL,
    assessed_by integer NOT NULL,
    assessment_date timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    review_date date,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_supplier_risk_category CHECK (((risk_category)::text = ANY ((ARRAY['Delivery'::character varying, 'Quality'::character varying, 'Financial'::character varying, 'Compliance'::character varying, 'Pricing'::character varying, 'Operational'::character varying, 'Other'::character varying])::text[]))),
    CONSTRAINT chk_supplier_risk_description CHECK ((length(TRIM(BOTH FROM risk_description)) > 0)),
    CONSTRAINT chk_supplier_risk_impact CHECK (((impact_score >= 1) AND (impact_score <= 5))),
    CONSTRAINT chk_supplier_risk_level CHECK (((risk_level)::text = ANY ((ARRAY['Low'::character varying, 'Medium'::character varying, 'High'::character varying, 'Critical'::character varying])::text[]))),
    CONSTRAINT chk_supplier_risk_likelihood CHECK (((likelihood_score >= 1) AND (likelihood_score <= 5))),
    CONSTRAINT chk_supplier_risk_status CHECK (((assessment_status)::text = ANY ((ARRAY['Open'::character varying, 'Under Review'::character varying, 'Mitigated'::character varying, 'Closed'::character varying])::text[])))
);

ALTER TABLE finance.supplier_risk_assessments OWNER TO postgres;

ALTER TABLE finance.supplier_risk_assessments ALTER COLUMN risk_assessment_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME finance.supplier_risk_assessments_risk_assessment_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);