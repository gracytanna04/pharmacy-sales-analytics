-- 05_analysis.sql | Business questions behind the dashboards.
USE pharmacy_sales;

-- Q1. How did the business do year on year?
SELECT * FROM vw_kpi_by_year;

-- Q2. Which regions drove the change, and was it fewer invoices or smaller ones?
WITH r AS (
    SELECT region,
           SUM(IF(fiscal_year = '2022-23', net_revenue, 0)) AS fy23,
           SUM(IF(fiscal_year = '2023-24', net_revenue, 0)) AS fy24,
           SUM(fiscal_year = '2022-23') AS inv23,
           SUM(fiscal_year = '2023-24') AS inv24
    FROM vw_sales GROUP BY region
)
SELECT region, fy23, fy24,
       ROUND(fy24 - fy23)                                          AS change_inr,
       ROUND(100 * (fy24 / fy23 - 1), 1)                           AS yoy_pct,
       ROUND(100 * (fy24 - fy23) / SUM(fy24 - fy23) OVER (), 1)    AS pct_of_total_change,
       ROUND(100 * (inv24 / inv23 - 1), 1)                         AS invoices_yoy_pct,
       ROUND(100 * ((fy24 / inv24) / (fy23 / inv23) - 1), 1)       AS avg_invoice_yoy_pct
FROM r ORDER BY change_inr;

-- Q3. Same question by product category.
WITH c AS (
    SELECT category,
           SUM(IF(fiscal_year = '2022-23', net_revenue, 0)) AS fy23,
           SUM(IF(fiscal_year = '2023-24', net_revenue, 0)) AS fy24
    FROM vw_sales GROUP BY category
)
SELECT category, fy23, fy24,
       ROUND(fy24 - fy23)                                          AS change_inr,
       ROUND(100 * (fy24 / fy23 - 1), 1)                           AS yoy_pct,
       ROUND(100 * (fy24 - fy23) / SUM(fy24 - fy23) OVER (), 1)    AS pct_of_total_change
FROM c ORDER BY change_inr;

-- Q4. When do sales peak? Same month, two years side by side.
SELECT fiscal_month, MONTHNAME(MIN(invoice_date)) AS month,
       ROUND(SUM(IF(fiscal_year = '2022-23', net_revenue, 0))) AS fy23,
       ROUND(SUM(IF(fiscal_year = '2023-24', net_revenue, 0))) AS fy24
FROM vw_sales GROUP BY fiscal_month ORDER BY fiscal_month;

-- Q5. Top 10 products by revenue, with the supplier's reliability beside them: restocking candidates.
SELECT RANK() OVER (ORDER BY SUM(net_revenue) DESC) AS rnk,
       product_id, product_name, category, SUM(qty_sold) AS units, SUM(net_revenue) AS revenue,
       MAX(fill_rate_pct) AS vendor_fill_rate, MAX(lead_time_days) AS vendor_lead_days
FROM vw_sales GROUP BY product_id, product_name, category ORDER BY rnk LIMIT 10;

-- Q6. Did sales fall more where suppliers are less reliable?
-- This shows an association only. There is no stock data here, so it cannot prove stock-outs.
SELECT IF(fill_rate_pct < 85, 'fill rate under 85%', 'fill rate 85% or more') AS vendor_group,
       ROUND(SUM(IF(fiscal_year = '2022-23', net_revenue, 0))) AS fy23,
       ROUND(SUM(IF(fiscal_year = '2023-24', net_revenue, 0))) AS fy24,
       ROUND(100 * (SUM(IF(fiscal_year = '2023-24', net_revenue, 0)) / SUM(IF(fiscal_year = '2022-23', net_revenue, 0)) - 1), 1) AS yoy_pct
FROM vw_sales GROUP BY vendor_group;
