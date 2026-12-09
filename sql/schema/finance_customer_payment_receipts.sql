CREATE TABLE finance.customer_payment_receipts (
    receipt_id integer NOT NULL,
    receipt_reference character varying(50) NOT NULL,
    payment_id integer NOT NULL,
    customer_id integer NOT NULL,
    receipt_amount numeric(14,2) NOT NULL,
    currency_code character varying(3) NOT NULL,
    receipt_date timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    issued_by integer NOT NULL,
    delivery_channel character varying(20) DEFAULT 'WhatsApp'::character varying NOT NULL,
    delivery_status character varying(20) DEFAULT 'Pending'::character varying NOT NULL,
    delivery_date timestamp with time zone,
    CONSTRAINT chk_receipt_amount CHECK ((receipt_amount > (0)::numeric)),
    CONSTRAINT chk_receipt_channel CHECK (((delivery_channel)::text = ANY ((ARRAY['WhatsApp'::character varying, 'Email'::character varying, 'Printed'::character varying])::text[]))),
    CONSTRAINT chk_receipt_delivery_status CHECK (((delivery_status)::text = ANY ((ARRAY['Pending'::character varying, 'Sent'::character varying, 'Delivered'::character varying, 'Failed'::character varying])::text[])))
);

ALTER TABLE finance.customer_payment_receipts OWNER TO postgres;

ALTER TABLE finance.customer_payment_receipts ALTER COLUMN receipt_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME finance.customer_payment_receipts_receipt_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);