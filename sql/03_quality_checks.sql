-- 03_quality_checks.sql | Anything above 0 under "issues" needs an explanation (see "Data quality" in the README).
USE pharmacy_sales;

SELECT 'rows loaded' AS info,
       (SELECT COUNT(*) FROM fact_sales)  AS fact_sales,
       (SELECT COUNT(*) FROM dim_product) AS dim_product,
       (SELECT COUNT(*) FROM dim_store)   AS dim_store,
       (SELECT COUNT(*) FROM dim_vendor)  AS dim_vendor,
       (SELECT COUNT(*) FROM dim_date)    AS dim_date;

SELECT 'net revenue is negative' AS check_name, COUNT(*) AS issues FROM fact_sales WHERE net_revenue < 0
UNION ALL
SELECT 'selling price above MRP', COUNT(*) FROM fact_sales WHERE sales_rate > mrp
UNION ALL
SELECT 'invoice MRP differs from product MRP', COUNT(*) FROM fact_sales f JOIN dim_product p USING (product_id) WHERE f.mrp <> p.mrp
UNION ALL
SELECT 'purchase rate above MRP', COUNT(*) FROM dim_product WHERE purchase_rate > mrp
UNION ALL
SELECT 'blank product, store or vendor name',
       (SELECT COUNT(*) FROM dim_product WHERE product_name = '')
     + (SELECT COUNT(*) FROM dim_store   WHERE store_name = '')
     + (SELECT COUNT(*) FROM dim_vendor  WHERE vendor_name = '')
UNION ALL
SELECT 'sale dated before the store opened', COUNT(*) FROM fact_sales f JOIN dim_store s USING (store_id) WHERE YEAR(f.date_key) < s.open_year;

-- Not an error by itself, but worth a question: how much revenue comes from stores and vendors marked Inactive?
SELECT ROUND(100 * SUM(IF(s.status = 'Inactive', f.net_revenue, 0)) / SUM(f.net_revenue), 1) AS pct_revenue_inactive_stores,
       ROUND(100 * SUM(IF(v.status = 'Inactive', f.net_revenue, 0)) / SUM(f.net_revenue), 1) AS pct_revenue_inactive_vendors
FROM fact_sales f JOIN dim_store s USING (store_id) JOIN dim_vendor v USING (vendor_id);
