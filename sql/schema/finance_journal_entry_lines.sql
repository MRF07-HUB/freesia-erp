
CREATE TABLE finance.journal_entry_lines (
    journal_line_id integer NOT NULL,
    journal_entry_id integer NOT NULL,
    account_id integer NOT NULL,
    line_description text,
    debit_amount numeric(14,2) DEFAULT 0 NOT NULL,
    credit_amount numeric(14,2) DEFAULT 0 NOT NULL,
    currency_id integer NOT NULL,
    exchange_rate numeric(18,6) DEFAULT 1 NOT NULL,
    base_currency_debit numeric(14,2) DEFAULT 0 NOT NULL,
    base_currency_credit numeric(14,2) DEFAULT 0 NOT NULL,
    line_number integer NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_journal_line_base_amounts CHECK ((((base_currency_debit > (0)::numeric) AND (base_currency_credit = (0)::numeric)) OR ((base_currency_credit > (0)::numeric) AND (base_currency_debit = (0)::numeric)))),
    CONSTRAINT chk_journal_line_debit_credit CHECK ((((debit_amount > (0)::numeric) AND (credit_amount = (0)::numeric)) OR ((credit_amount > (0)::numeric) AND (debit_amount = (0)::numeric)))),
    CONSTRAINT chk_journal_line_exchange_rate CHECK ((exchange_rate > (0)::numeric)),
    CONSTRAINT chk_journal_line_number CHECK ((line_number > 0))
);

ALTER TABLE finance.journal_entry_lines OWNER TO postgres;

ALTER TABLE finance.journal_entry_lines ALTER COLUMN journal_line_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME finance.journal_entry_lines_journal_line_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);
