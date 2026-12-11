CREATE TABLE sales.order_price_adjustments (
    adjustment_id integer NOT NULL,
    order_id integer NOT NULL,
    adjustment_type character varying(30) NOT NULL,
    adjustment_description text NOT NULL,
    adjustment_amount numeric(12,2) NOT NULL,
    approved_by integer NOT NULL,
    adjustment_date timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_adjustment_amount CHECK ((adjustment_amount >= (0)::numeric)),
    CONSTRAINT chk_adjustment_description CHECK ((length(TRIM(BOTH FROM adjustment_description)) > 0)),
    CONSTRAINT chk_adjustment_type CHECK (((adjustment_type)::text = ANY ((ARRAY['Additional Charge'::character varying, 'Discount'::character varying, 'Correction'::character varying])::text[])))
);

ALTER TABLE sales.order_price_adjustments OWNER TO postgres;

ALTER TABLE sales.order_price_adjustments ALTER COLUMN adjustment_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME sales.order_price_adjustments_adjustment_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);