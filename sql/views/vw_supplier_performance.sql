CREATE VIEW finance.vw_supplier_performance AS
 SELECT supplier_name,
    count(*) AS purchase_order_count,
    sum(order_total) AS total_purchase_value,
    sum(total_ordered) AS total_ordered,
    sum(total_received) AS total_received,
    sum(total_accepted) AS total_accepted,
    sum(total_rejected) AS total_rejected,
    round(((sum(total_accepted) * 100.0) / NULLIF(sum(total_received), (0)::numeric)), 2) AS acceptance_rate,
        CASE
            WHEN (sum(total_received) = (0)::numeric) THEN 'NO DELIVERY HISTORY'::text
            WHEN (((sum(total_accepted) * 100.0) / NULLIF(sum(total_received), (0)::numeric)) >= (99)::numeric) THEN 'EXCELLENT'::text
            WHEN (((sum(total_accepted) * 100.0) / NULLIF(sum(total_received), (0)::numeric)) >= (97)::numeric) THEN 'GOOD'::text
            ELSE 'NEEDS IMPROVEMENT'::text
        END AS supplier_quality_rating
   FROM finance.vw_procurement_performance
  WHERE (delivery_status = 'FULLY RECEIVED'::text)
  GROUP BY supplier_name;