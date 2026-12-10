CREATE TABLE production.recipe_ingredients (
    recipe_ingredient_id integer NOT NULL,
    recipe_id integer NOT NULL,
    item_id integer NOT NULL,
    quantity_required numeric(12,3) NOT NULL,
    unit_id integer NOT NULL,
    CONSTRAINT recipe_ingredients_quantity_required_check CHECK ((quantity_required > (0)::numeric))
);

ALTER TABLE production.recipe_ingredients OWNER TO postgres;

ALTER TABLE production.recipe_ingredients ALTER COLUMN recipe_ingredient_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME production.recipe_ingredients_recipe_ingredient_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);