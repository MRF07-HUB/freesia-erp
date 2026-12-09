CREATE TABLE finance.financial_period_control_templates (
    template_id integer NOT NULL,
    control_reference character varying(50) NOT NULL,
    control_name character varying(150) NOT NULL,
    control_description text NOT NULL,
    control_category character varying(50) NOT NULL,
    is_mandatory boolean DEFAULT true NOT NULL,
    is_active boolean DEFAULT true NOT NULL,
    display_order integer NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_period_control_category CHECK (((control_category)::text = ANY ((ARRAY['Bank Reconciliation'::character varying, 'Accounts Payable'::character varying, 'Accounts Receivable'::character varying, 'Inventory'::character varying, 'Sales'::character varying, 'Expenses'::character varying, 'Production'::character varying, 'Financial Reporting'::character varying, 'Management Review'::character varying])::text[])))
);

ALTER TABLE finance.financial_period_control_templates OWNER TO postgres;

CREATE SEQUENCE finance.financial_period_control_templates_template_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;