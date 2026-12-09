CREATE TABLE finance.supplier_performance_reviews (
    performance_review_id integer NOT NULL,
    supplier_id integer NOT NULL,
    review_period_start date NOT NULL,
    review_period_end date NOT NULL,
    price_score numeric(5,2) NOT NULL,
    quality_score numeric(5,2) NOT NULL,
    reliability_score numeric(5,2) NOT NULL,
    delivery_score numeric(5,2) NOT NULL,
    overall_score numeric(5,2) GENERATED ALWAYS AS (((((price_score + quality_score) + reliability_score) + delivery_score) / (4)::numeric)) STORED,
    reviewed_by integer NOT NULL,
    review_date timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    review_comments text,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_supplier_review_period CHECK ((review_period_end >= review_period_start)),
    CONSTRAINT chk_supplier_review_scores CHECK ((((price_score >= (0)::numeric) AND (price_score <= (100)::numeric)) AND ((quality_score >= (0)::numeric) AND (quality_score <= (100)::numeric)) AND ((reliability_score >= (0)::numeric) AND (reliability_score <= (100)::numeric)) AND ((delivery_score >= (0)::numeric) AND (delivery_score <= (100)::numeric))))
);

ALTER TABLE finance.supplier_performance_reviews OWNER TO postgres;

ALTER TABLE finance.supplier_performance_reviews ALTER COLUMN performance_review_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME finance.supplier_performance_reviews_performance_review_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);