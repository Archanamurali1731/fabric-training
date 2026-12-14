-- UC016: SQL analytics endpoint views and cross-lakehouse query
-- Lakehouse: LH_Sandbox (WS-Learn-Dev)

-- R1: View 1 - orders enriched with items and delivery metrics
CREATE VIEW dbo.vw_orders_enriched AS
SELECT o.order_id, o.customer_id, o.order_status,
       TRY_CAST(o.order_purchase_timestamp      AS datetime2(0)) AS purchase_ts,
       TRY_CAST(o.order_delivered_customer_date AS datetime2(0)) AS delivered_ts,
       TRY_CAST(o.order_estimated_delivery_date AS datetime2(0)) AS estimated_ts,
       DATEDIFF(day, TRY_CAST(o.order_purchase_timestamp AS datetime2(0)),
                     TRY_CAST(o.order_delivered_customer_date AS datetime2(0))) AS delivery_days,
       CASE WHEN TRY_CAST(o.order_delivered_customer_date AS datetime2(0))
               > TRY_CAST(o.order_estimated_delivery_date AS datetime2(0)) THEN 1 ELSE 0 END AS late_flag,
       i.item_count, i.items_value, i.freight_value
FROM dbo.orders AS o
LEFT JOIN (
    SELECT order_id, COUNT(*) AS item_count,
           SUM(CAST(price AS decimal(18,2))) AS items_value,
           SUM(CAST(freight_value AS decimal(18,2))) AS freight_value
    FROM dbo.order_items GROUP BY order_id
) AS i ON o.order_id = i.order_id;
GO

-- R1: View 2 - monthly sales
CREATE VIEW dbo.vw_monthly_sales AS
SELECT DATEFROMPARTS(YEAR(purchase_ts), MONTH(purchase_ts), 1) AS month_start,
       COUNT(*)                      AS orders,
       SUM(items_value)              AS revenue,
       AVG(CAST(late_flag AS float)) AS late_pct
FROM dbo.vw_orders_enriched
GROUP BY DATEFROMPARTS(YEAR(purchase_ts), MONTH(purchase_ts), 1);
GO

-- R2: Cross-lakehouse join (three-part names)
SELECT o.month_start, o.revenue AS olist_revenue, c.contoso_lines
FROM LH_Sandbox.dbo.vw_monthly_sales AS o
LEFT JOIN (
    SELECT DATEFROMPARTS(YEAR(OrderDate), MONTH(OrderDate), 1) AS month_start,
           COUNT(*) AS contoso_lines
    FROM LH_Contoso.sales.fact_sales
    GROUP BY DATEFROMPARTS(YEAR(OrderDate), MONTH(OrderDate), 1)
) AS c ON o.month_start = c.month_start
ORDER BY o.month_start;
GO

-- R3: Endpoint is read-only. This fails with:
-- Msg 46519 "DML Operations are not supported with external tables."
DELETE FROM dbo.orders WHERE order_id = 'x';
