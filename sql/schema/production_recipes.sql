CREATE TABLE production.recipes (
    recipe_id integer NOT NULL,
    meal_id integer,
    recipe_name character varying(150) NOT NULL,
    recipe_version integer DEFAULT 1 NOT NULL,
    preparation_instructions text,
    is_approved boolean DEFAULT false NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);

ALTER TABLE production.recipes OWNER TO postgres;

ALTER TABLE production.recipes ALTER COLUMN recipe_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME production.recipes_recipe_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);