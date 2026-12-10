CREATE TABLE inventory.stock_issues (
    stock_issue_id integer NOT NULL,
    issue_reference character varying(50) NOT NULL,
    order_id integer NOT NULL,
    reservation_id integer,
    item_id integer NOT NULL,
    storage_location_id integer NOT NULL,
    issued_quantity numeric(15,3) NOT NULL,
    issued_by integer NOT NULL,
    received_by integer NOT NULL,
    issue_date timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    issue_status character varying(20) DEFAULT 'Issued'::character varying NOT NULL,
    remarks text,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_stock_issue_quantity CHECK (
        issued_quantity > 0
    ),
    CONSTRAINT chk_stock_issue_status CHECK (
        issue_status = ANY (
            ARRAY['Issued', 'Partially Returned', 'Returned', 'Cancelled']
        )
    )
);

ALTER TABLE inventory.stock_issues OWNER TO postgres;

ALTER TABLE inventory.stock_issues
    ALTER COLUMN stock_issue_id ADD GENERATED ALWAYS AS IDENTITY (
        SEQUENCE NAME inventory.stock_issues_stock_issue_id_seq
        START WITH 1
        INCREMENT BY 1
        NO MINVALUE
        NO MAXVALUE
        CACHE 1
    );