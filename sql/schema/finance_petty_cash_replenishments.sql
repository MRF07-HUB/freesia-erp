
CREATE TABLE finance.petty_cash_replenishments (
    replenishment_id integer NOT NULL,
    replenishment_reference character varying(50) NOT NULL,
    petty_cash_fund_id integer NOT NULL,
    replenishment_amount numeric(14,2) NOT NULL,
    replenishment_date date NOT NULL,
    bank_account_id integer,
    bank_transaction_id integer,
    requested_by integer NOT NULL,
    approved_by integer,
    processed_by integer,
    replenishment_status character varying(20) DEFAULT 'Pending'::character varying NOT NULL,
    replenishment_notes text,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_petty_replenishment_amount CHECK ((replenishment_amount > (0)::numeric)),
    CONSTRAINT chk_petty_replenishment_status CHECK (((replenishment_status)::text = ANY ((ARRAY['Pending'::character varying, 'Approved'::character varying, 'Completed'::character varying, 'Rejected'::character varying])::text[])))
);

ALTER TABLE finance.petty_cash_replenishments OWNER TO postgres;

ALTER TABLE finance.petty_cash_replenishments ALTER COLUMN replenishment_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME finance.petty_cash_replenishments_replenishment_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);
