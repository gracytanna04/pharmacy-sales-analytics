-- 04_views.sql | Views for reporting. Connect Tableau to vw_sales.
USE pharmacy_sales;

-- One wide row per invoice, so Tableau needs no joins.
CREATE OR REPLACE VIEW vw_sales AS
SELECT f.invoice_no, f.date_key AS invoice_date, d.month_start, d.fiscal_year, d.fiscal_month,
       s.store_id, s.store_name, s.city AS store_city, s.region, s.store_type, s.cluster, s.status AS store_status,
       p.product_id, p.product_name, p.brand, p.category, p.dosage_form, p.schedule_type,
       v.vendor_id, v.vendor_name, v.vendor_type, v.lead_time_days, v.fill_rate_pct, v.rating AS vendor_rating, v.status AS vendor_status,
       f.customer_id, f.doctor_id,
       f.qty_sold, f.gross_sales, f.discount_amount, f.net_revenue, f.gross_profit
FROM fact_sales f
JOIN dim_date d    USING (date_key)
JOIN dim_store s   USING (store_id)
JOIN dim_product p USING (product_id)
JOIN dim_vendor v  USING (vendor_id);

-- Headline KPIs by fiscal year, each with its year-on-year change.
CREATE OR REPLACE VIEW vw_kpi_by_year AS
WITH k AS (
    SELECT fiscal_year,
           COUNT(*)                        AS invoices,
           SUM(qty_sold)                   AS units,
           SUM(gross_sales)                AS gross_sales,
           SUM(net_revenue)                AS net_revenue,
           SUM(gross_profit)               AS gross_profit,
           SUM(net_revenue) / COUNT(*)     AS avg_invoice_value
    FROM vw_sales GROUP BY fiscal_year
)
SELECT fiscal_year, invoices, units, gross_sales, net_revenue, gross_profit,
       ROUND(avg_invoice_value, 2)                                                                        AS avg_invoice_value,
       ROUND(100 * gross_profit / net_revenue, 1)                                                         AS margin_pct,
       ROUND(100 * (invoices          / LAG(invoices)          OVER (ORDER BY fiscal_year) - 1), 1)       AS invoices_yoy_pct,
       ROUND(100 * (units             / LAG(units)             OVER (ORDER BY fiscal_year) - 1), 1)       AS units_yoy_pct,
       ROUND(100 * (gross_sales       / LAG(gross_sales)       OVER (ORDER BY fiscal_year) - 1), 1)       AS gross_sales_yoy_pct,
       ROUND(100 * (net_revenue       / LAG(net_revenue)       OVER (ORDER BY fiscal_year) - 1), 1)       AS net_revenue_yoy_pct,
       ROUND(100 * (avg_invoice_value / LAG(avg_invoice_value) OVER (ORDER BY fiscal_year) - 1), 1)       AS avg_invoice_yoy_pct
FROM k;
