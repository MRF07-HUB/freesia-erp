CREATE TABLE inventory.stock_movement_approvals (
    movement_approval_id integer NOT NULL,
    stock_movement_id integer NOT NULL,
    approval_status character varying(20) DEFAULT 'Pending'::character varying NOT NULL,
    submitted_by integer NOT NULL,
    reviewed_by integer,
    submission_date timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    decision_date timestamp with time zone,
    approval_comments text,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_movement_approval_status CHECK (
        approval_status = ANY (
            ARRAY[
                'Pending',
                'Approved',
                'Rejected',
                'Returned for Revision',
                'Cancelled'
            ]
        )
    )
);

ALTER TABLE inventory.stock_movement_approvals OWNER TO postgres;

ALTER TABLE inventory.stock_movement_approvals
    ALTER COLUMN movement_approval_id ADD GENERATED ALWAYS AS IDENTITY (
        SEQUENCE NAME inventory.stock_movement_approvals_movement_approval_id_seq
        START WITH 1
        INCREMENT BY 1
        NO MINVALUE
        NO MAXVALUE
        CACHE 1
    );