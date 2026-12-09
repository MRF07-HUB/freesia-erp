
CREATE TABLE finance.supplier_corrective_actions (
    corrective_action_id integer NOT NULL,
    supplier_id integer NOT NULL,
    related_grn_id integer,
    related_inspection_id integer,
    issue_reference character varying(50) NOT NULL,
    issue_description text NOT NULL,
    corrective_action_required text NOT NULL,
    responsible_employee_id integer NOT NULL,
    target_completion_date date,
    action_status character varying(20) DEFAULT 'Open'::character varying NOT NULL,
    resolution_details text,
    resolved_by integer,
    resolution_date timestamp with time zone,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_supplier_action_status CHECK (((action_status)::text = ANY ((ARRAY['Open'::character varying, 'In Progress'::character varying, 'Resolved'::character varying, 'Closed'::character varying])::text[]))),
    CONSTRAINT chk_supplier_corrective_action CHECK ((length(TRIM(BOTH FROM corrective_action_required)) > 0)),
    CONSTRAINT chk_supplier_issue_description CHECK ((length(TRIM(BOTH FROM issue_description)) > 0))
);

ALTER TABLE finance.supplier_corrective_actions OWNER TO postgres;

ALTER TABLE finance.supplier_corrective_actions ALTER COLUMN corrective_action_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME finance.supplier_corrective_actions_corrective_action_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);
