CREATE TABLE finance.supplier_evaluations (
    evaluation_id integer NOT NULL,
    supplier_id integer NOT NULL,
    evaluation_date date DEFAULT CURRENT_DATE NOT NULL,
    price_score numeric(5,2) NOT NULL,
    quality_score numeric(5,2) NOT NULL,
    reliability_score numeric(5,2) NOT NULL,
    delivery_score numeric(5,2) NOT NULL,
    overall_score numeric(5,2) GENERATED ALWAYS AS (((((price_score + quality_score) + reliability_score) + delivery_score) / (4)::numeric)) STORED,
    evaluation_comments text,
    evaluated_by integer NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_supplier_evaluation_scores CHECK ((((price_score >= (0)::numeric) AND (price_score <= (100)::numeric)) AND ((quality_score >= (0)::numeric) AND (quality_score <= (100)::numeric)) AND ((reliability_score >= (0)::numeric) AND (reliability_score <= (100)::numeric)) AND ((delivery_score >= (0)::numeric) AND (delivery_score <= (100)::numeric))))
);

ALTER TABLE finance.supplier_evaluations OWNER TO postgres;

ALTER TABLE finance.supplier_evaluations ALTER COLUMN evaluation_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME finance.supplier_evaluations_evaluation_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);