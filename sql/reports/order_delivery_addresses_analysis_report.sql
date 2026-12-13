-- FREESIA ERP
-- Report 42: Order Delivery Addresses Analysis
-- Reviews delivery address completeness and contact information.

SELECT
    order_delivery_address_id,
    order_id,
    address_label,
    contact_person,
    contact_phone,
    address_line,
    city,
    state,
    country,
    delivery_instructions,
    captured_at,

    CASE
        WHEN contact_person IS NOT NULL
         AND TRIM(contact_person) <> ''
         AND contact_phone IS NOT NULL
         AND TRIM(contact_phone) <> ''
            THEN 'CONTACT DETAILS COMPLETE'
        ELSE 'CONTACT DETAILS INCOMPLETE'
    END AS contact_status,

    CASE
        WHEN address_line IS NOT NULL
         AND TRIM(address_line) <> ''
         AND city IS NOT NULL
         AND TRIM(city) <> ''
         AND state IS NOT NULL
         AND TRIM(state) <> ''
         AND country IS NOT NULL
         AND TRIM(country) <> ''
            THEN 'ADDRESS COMPLETE'
        ELSE 'ADDRESS INCOMPLETE'
    END AS address_status,

    CASE
        WHEN delivery_instructions IS NOT NULL
         AND TRIM(delivery_instructions) <> ''
            THEN 'INSTRUCTIONS PROVIDED'
        ELSE 'NO SPECIAL INSTRUCTIONS'
    END AS instruction_status,

    COUNT(*) OVER (
        PARTITION BY order_id
    ) AS addresses_for_order

FROM sales.order_delivery_addresses

ORDER BY
    captured_at DESC NULLS LAST,
    order_delivery_address_id DESC;
