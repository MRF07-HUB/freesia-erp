CREATE TABLE inventory.stock_reconciliations (
    reconciliation_id integer NOT NULL,
    reconciliation_reference character varying(50) NOT NULL,
    stocktake_id integer NOT NULL,
    reconciliation_date date NOT NULL,
    total_items_reviewed integer DEFAULT 0 NOT NULL,
    items_with_variance integer DEFAULT 0 NOT NULL,
    reconciliation_status character varying(20) DEFAULT 'Pending'::character varying NOT NULL,
    prepared_by integer NOT NULL,
    reviewed_by integer,
    approved_by integer,
    review_notes text,
    approval_date timestamp with time zone,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_reconciliation_counts CHECK (
        total_items_reviewed >= 0
        AND items_with_variance >= 0
        AND items_with_variance <= total_items_reviewed
    ),
    CONSTRAINT chk_reconciliation_status CHECK (
        reconciliation_status = ANY (
            ARRAY['Pending', 'Under Review', 'Approved', 'Rejected', 'Cancelled']
        )
    )
);

ALTER TABLE inventory.stock_reconciliations OWNER TO postgres;

ALTER TABLE inventory.stock_reconciliations
    ALTER COLUMN reconciliation_id ADD GENERATED ALWAYS AS IDENTITY (
        SEQUENCE NAME inventory.stock_reconciliations_reconciliation_id_seq
        START WITH 1
        INCREMENT BY 1
        NO MINVALUE
        NO MAXVALUE
        CACHE 1
    );