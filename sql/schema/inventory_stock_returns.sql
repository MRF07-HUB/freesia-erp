CREATE TABLE inventory.stock_returns (
    stock_return_id integer NOT NULL,
    return_reference character varying(50) NOT NULL,
    stock_issue_id integer NOT NULL,
    item_id integer NOT NULL,
    storage_location_id integer NOT NULL,
    returned_quantity numeric(15,3) NOT NULL,
    accepted_quantity numeric(15,3) DEFAULT 0 NOT NULL,
    rejected_quantity numeric(15,3) DEFAULT 0 NOT NULL,
    returned_by integer NOT NULL,
    received_by integer NOT NULL,
    return_date timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    return_status character varying(20) DEFAULT 'Pending'::character varying NOT NULL,
    inspection_notes text,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_stock_return_quantities CHECK (
        returned_quantity > 0
        AND accepted_quantity >= 0
        AND rejected_quantity >= 0
        AND (accepted_quantity + rejected_quantity) <= returned_quantity
    ),
    CONSTRAINT chk_stock_return_status CHECK (
        return_status = ANY (
            ARRAY[
                'Pending',
                'Accepted',
                'Partially Accepted',
                'Rejected',
                'Cancelled'
            ]
        )
    )
);

ALTER TABLE inventory.stock_returns OWNER TO postgres;

ALTER TABLE inventory.stock_returns
    ALTER COLUMN stock_return_id ADD GENERATED ALWAYS AS IDENTITY (
        SEQUENCE NAME inventory.stock_returns_stock_return_id_seq
        START WITH 1
        INCREMENT BY 1
        NO MINVALUE
        NO MAXVALUE
        CACHE 1
    );