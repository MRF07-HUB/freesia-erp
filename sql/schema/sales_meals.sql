CREATE TABLE sales.meals (
    meal_id integer NOT NULL,
    meal_name character varying(150) NOT NULL,
    meal_category character varying(50) NOT NULL,
    description text,
    is_customizable boolean DEFAULT true NOT NULL,
    is_active boolean DEFAULT true NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_meal_category CHECK ((length(TRIM(BOTH FROM meal_category)) > 0)),
    CONSTRAINT chk_meal_name CHECK ((length(TRIM(BOTH FROM meal_name)) > 0))
);

ALTER TABLE sales.meals OWNER TO postgres;

ALTER TABLE sales.meals ALTER COLUMN meal_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME sales.meals_meal_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);