CREATE TABLE sales.delivery_expenses (
    delivery_expense_id integer NOT NULL,
    delivery_id integer NOT NULL,
    expense_description character varying(200) NOT NULL,
    expense_category character varying(40) NOT NULL,
    expense_amount numeric(12,2) NOT NULL,
    expense_date date DEFAULT CURRENT_DATE NOT NULL,
    recorded_by integer NOT NULL,
    expense_notes text,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_delivery_expense_amount CHECK ((expense_amount > (0)::numeric)),
    CONSTRAINT chk_delivery_expense_category CHECK (((expense_category)::text = ANY ((ARRAY['Cargo Charges'::character varying, 'Insulated Packaging'::character varying, 'Ice Packs'::character varying, 'Other'::character varying])::text[]))),
    CONSTRAINT chk_delivery_expense_description CHECK ((length(TRIM(BOTH FROM expense_description)) > 0))
);

ALTER TABLE sales.delivery_expenses OWNER TO postgres;

ALTER TABLE sales.delivery_expenses ALTER COLUMN delivery_expense_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME sales.delivery_expenses_delivery_expense_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);