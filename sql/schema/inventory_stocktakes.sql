CREATE TABLE inventory.stocktakes (
    stocktake_id integer NOT NULL,
    stocktake_reference character varying(50) NOT NULL,
    warehouse_id integer NOT NULL,
    stocktake_date date NOT NULL,
    stocktake_type character varying(20) DEFAULT 'Daily'::character varying NOT NULL,
    conducted_by integer NOT NULL,
    verified_by integer,
    stocktake_status character varying(20) DEFAULT 'In Progress'::character varying NOT NULL,
    remarks text,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_stocktake_status CHECK (
        ((stocktake_status)::text = ANY (
            (ARRAY[
                'In Progress'::character varying,
                'Completed'::character varying,
                'Under Review'::character varying,
                'Approved'::character varying,
                'Cancelled'::character varying
            ])::text[]
        ))
    ),
    CONSTRAINT chk_stocktake_type CHECK (
        ((stocktake_type)::text = ANY (
            (ARRAY[
                'Daily'::character varying,
                'Weekly'::character varying,
                'Monthly'::character varying,
                'Annual'::character varying,
                'Ad Hoc'::character varying
            ])::text[]
        ))
    )
);

ALTER TABLE inventory.stocktakes OWNER TO postgres;

ALTER TABLE inventory.stocktakes
    ALTER COLUMN stocktake_id ADD GENERATED ALWAYS AS IDENTITY (
        SEQUENCE NAME inventory.stocktakes_stocktake_id_seq
        START WITH 1
        INCREMENT BY 1
        NO MINVALUE
        NO MAXVALUE
        CACHE 1
    );