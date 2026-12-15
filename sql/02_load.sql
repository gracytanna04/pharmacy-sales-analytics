-- 02_load.sql | Load the CSVs. Run from the repository root with --local-infile=1 (see README).
-- TRIM(TRAILING '\r') handles files saved on Windows. Unused source columns go into @variables.
USE pharmacy_sales;

LOAD DATA LOCAL INFILE 'data/DimVendor.csv' INTO TABLE dim_vendor
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' LINES TERMINATED BY '\n' IGNORE 1 LINES
(vendor_id, vendor_name, city, lead_time_days, rating, fill_rate_pct, vendor_type, @gst_number, @contact, @status)
SET status = TRIM(TRAILING '\r' FROM @status);

LOAD DATA LOCAL INFILE 'data/DimStore.csv' INTO TABLE dim_store
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' LINES TERMINATED BY '\n' IGNORE 1 LINES
(store_id, store_name, city, region, @manager, store_type, open_year, area_sqft, cluster, @status)
SET status = TRIM(TRAILING '\r' FROM @status);

-- Products and sales go through staging tables, because the fact table needs values looked up from products.
CREATE TEMPORARY TABLE stg_product (
    product_id INT, product_name VARCHAR(120), brand VARCHAR(40), dosage_form VARCHAR(20), category VARCHAR(30),
    mrp DECIMAL(10,2), purchase_rate DECIMAL(10,2), gst TINYINT, schedule_type VARCHAR(5), pack_size VARCHAR(20), vendor_id INT
);
LOAD DATA LOCAL INFILE 'data/DimProduct.csv' INTO TABLE stg_product
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' LINES TERMINATED BY '\n' IGNORE 1 LINES
(product_id, product_name, brand, dosage_form, category, mrp, purchase_rate, gst, schedule_type, pack_size, @vendor)
SET vendor_id = TRIM(TRAILING '\r' FROM @vendor);

INSERT INTO dim_product
SELECT product_id, product_name, brand, dosage_form, category, schedule_type, pack_size, mrp, purchase_rate
FROM stg_product;

CREATE TEMPORARY TABLE stg_sales (
    invoice_no INT, invoice_date DATE, store_id INT, product_id INT, customer_id INT, doctor_id INT,
    qty_sold SMALLINT, mrp DECIMAL(10,2), sales_rate DECIMAL(10,2), discount_amount DECIMAL(10,2), gst_percent TINYINT
);
LOAD DATA LOCAL INFILE 'data/FactSales_Realistic_2FY.csv' INTO TABLE stg_sales
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' LINES TERMINATED BY '\n' IGNORE 1 LINES
(invoice_no, invoice_date, store_id, product_id, customer_id, doctor_id, qty_sold, mrp, sales_rate, discount_amount, @gst)
SET gst_percent = TRIM(TRAILING '\r' FROM @gst);

-- One row for every day of both fiscal years, including days with no sales.
INSERT INTO dim_date
WITH RECURSIVE days AS (
    SELECT DATE('2022-04-01') AS d
    UNION ALL
    SELECT d + INTERVAL 1 DAY FROM days WHERE d < '2024-03-31'
)
SELECT d,
       DATE_FORMAT(d, '%Y-%m-01'),
       MONTHNAME(d),
       YEAR(d),
       CONCAT(YEAR(d - INTERVAL 3 MONTH), '-', RIGHT(YEAR(d - INTERVAL 3 MONTH) + 1, 2)),
       MONTH(d - INTERVAL 3 MONTH)
FROM days;

INSERT INTO fact_sales
    (invoice_no, date_key, store_id, product_id, vendor_id, customer_id, doctor_id,
     qty_sold, mrp, sales_rate, purchase_rate, discount_amount, gst_percent)
SELECT s.invoice_no, s.invoice_date, s.store_id, s.product_id, p.vendor_id, s.customer_id, s.doctor_id,
       s.qty_sold, s.mrp, s.sales_rate, p.purchase_rate, s.discount_amount, s.gst_percent
FROM stg_sales s
JOIN stg_product p USING (product_id);
