CREATE TABLE inventory.stock_transfer_history (
    transfer_history_id integer NOT NULL,
    stock_transfer_id integer NOT NULL,
    previous_status character varying(20),
    new_status character varying(20) NOT NULL,
    changed_by integer NOT NULL,
    change_reason text,
    changed_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_transfer_history_status CHECK (
        ((new_status)::text = ANY (
            (ARRAY[
                'Pending'::character varying,
                'Approved'::character varying,
                'In Transit'::character varying,
                'Received'::character varying,
                'Rejected'::character varying,
                'Cancelled'::character varying
            ])::text[]
        ))
    )
);

ALTER TABLE inventory.stock_transfer_history OWNER TO postgres;

ALTER TABLE inventory.stock_transfer_history
    ALTER COLUMN transfer_history_id ADD GENERATED ALWAYS AS IDENTITY (
        SEQUENCE NAME inventory.stock_transfer_history_transfer_history_id_seq
        START WITH 1
        INCREMENT BY 1
        NO MINVALUE
        NO MAXVALUE
        CACHE 1
    );