CREATE TABLE finance.financial_periods (
    financial_period_id integer NOT NULL,
    period_name character varying(100) NOT NULL,
    period_type character varying(20) NOT NULL,
    start_date date NOT NULL,
    end_date date NOT NULL,
    period_status character varying(20) DEFAULT 'Open'::character varying NOT NULL,
    created_by integer NOT NULL,
    closed_by integer,
    closed_at timestamp with time zone,
    reopened_by integer,
    reopened_at timestamp with time zone,
    reopening_reason text,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_financial_period_dates CHECK ((end_date >= start_date)),
    CONSTRAINT chk_financial_period_name CHECK ((length(TRIM(BOTH FROM period_name)) > 0)),
    CONSTRAINT chk_financial_period_status CHECK (((period_status)::text = ANY ((ARRAY['Open'::character varying, 'Closed'::character varying, 'Reopened'::character varying])::text[]))),
    CONSTRAINT chk_financial_period_type CHECK (((period_type)::text = ANY ((ARRAY['Daily'::character varying, 'Weekly'::character varying, 'Monthly'::character varying, 'Quarterly'::character varying, 'Yearly'::character varying, 'Custom'::character varying])::text[])))
);

ALTER TABLE finance.financial_periods OWNER TO postgres;

ALTER TABLE finance.financial_periods ALTER COLUMN financial_period_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME finance.financial_periods_financial_period_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);