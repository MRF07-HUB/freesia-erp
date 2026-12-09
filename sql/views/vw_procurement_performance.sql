
CREATE VIEW finance.vw_procurement_performance AS
 WITH receipt_summary AS (
         SELECT gr.purchase_order_id,
            count(DISTINCT gr.goods_receipt_id) AS receipt_count,
            sum(gri.received_quantity) AS total_received,
            sum(gri.accepted_quantity) AS total_accepted,
            sum(gri.rejected_quantity) AS total_rejected
           FROM (inventory.goods_receipts gr
             JOIN inventory.goods_receipt_items gri ON ((gri.goods_receipt_id = gr.goods_receipt_id)))
          WHERE ((gr.posting_status)::text = 'Posted'::text)
          GROUP BY gr.purchase_order_id
        ), order_summary AS (
         SELECT purchase_order_items.purchase_order_id,
            count(*) AS item_count,
            sum(purchase_order_items.ordered_quantity) AS total_ordered
           FROM finance.purchase_order_items
          GROUP BY purchase_order_items.purchase_order_id
        )
 SELECT po.purchase_order_id,
    po.purchase_order_reference,
    s.supplier_name,
    po.purchase_order_status,
    po.order_date,
    po.expected_delivery_date,
    po.order_total,
    COALESCE(os.item_count, (0)::bigint) AS item_count,
    COALESCE(os.total_ordered, (0)::numeric) AS total_ordered,
    COALESCE(rs.receipt_count, (0)::bigint) AS receipt_count,
    COALESCE(rs.total_received, (0)::numeric) AS total_received,
    COALESCE(rs.total_accepted, (0)::numeric) AS total_accepted,
    COALESCE(rs.total_rejected, (0)::numeric) AS total_rejected,
        CASE
            WHEN (os.purchase_order_id IS NULL) THEN 'MISSING ORDER LINES'::text
            WHEN (COALESCE(rs.total_received, (0)::numeric) = (0)::numeric) THEN 'NOT RECEIVED'::text
            WHEN (rs.total_received < os.total_ordered) THEN 'PARTIALLY RECEIVED'::text
            ELSE 'FULLY RECEIVED'::text
        END AS delivery_status,
    po.supplier_id
   FROM (((finance.purchase_orders po
     JOIN finance.suppliers s ON ((s.supplier_id = po.supplier_id)))
     LEFT JOIN order_summary os ON ((os.purchase_order_id = po.purchase_order_id)))
     LEFT JOIN receipt_summary rs ON ((rs.purchase_order_id = po.purchase_order_id)));
