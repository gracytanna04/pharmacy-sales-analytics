-- 01_schema.sql | Star schema for pharmacy sales (MySQL 8.0+)
-- Grain of fact_sales: one row per invoice. Each invoice holds one product sold at one store on one day.

DROP DATABASE IF EXISTS pharmacy_sales;
CREATE DATABASE pharmacy_sales CHARACTER SET utf8mb4;
USE pharmacy_sales;

CREATE TABLE dim_date (
    date_key      DATE        PRIMARY KEY,
    month_start   DATE        NOT NULL,
    month_name    VARCHAR(9)  NOT NULL,
    calendar_year SMALLINT    NOT NULL,
    fiscal_year   CHAR(7)     NOT NULL COMMENT 'Indian fiscal year, April to March, e.g. 2023-24',
    fiscal_month  TINYINT     NOT NULL COMMENT '1 = April ... 12 = March',
    KEY ix_date_fy (fiscal_year)
);

CREATE TABLE dim_vendor (
    vendor_id      INT           PRIMARY KEY,
    vendor_name    VARCHAR(120)  NOT NULL,
    city           VARCHAR(60)   NOT NULL,
    vendor_type    VARCHAR(20)   NOT NULL,
    lead_time_days TINYINT       NOT NULL,
    rating         DECIMAL(2,1)  NOT NULL,
    fill_rate_pct  DECIMAL(5,2)  NOT NULL,
    status         VARCHAR(10)   NOT NULL,
    CONSTRAINT ck_vendor_fill   CHECK (fill_rate_pct BETWEEN 0 AND 100),
    CONSTRAINT ck_vendor_rating CHECK (rating BETWEEN 0 AND 5)
);

CREATE TABLE dim_product (
    product_id    INT            PRIMARY KEY,
    product_name  VARCHAR(120)   NOT NULL,
    brand         VARCHAR(40)    NOT NULL,
    dosage_form   VARCHAR(20)    NOT NULL,
    category      VARCHAR(30)    NOT NULL,
    schedule_type VARCHAR(5)     NOT NULL COMMENT 'RX = prescription, OTC = over the counter',
    pack_size     VARCHAR(20)    NOT NULL,
    mrp           DECIMAL(10,2)  NOT NULL,
    purchase_rate DECIMAL(10,2)  NOT NULL
);

CREATE TABLE dim_store (
    store_id   INT          PRIMARY KEY,
    store_name VARCHAR(120) NOT NULL,
    city       VARCHAR(60)  NOT NULL,
    region     VARCHAR(10)  NOT NULL,
    store_type VARCHAR(20)  NOT NULL,
    cluster    CHAR(1)      NOT NULL,
    open_year  SMALLINT     NOT NULL,
    area_sqft  INT          NOT NULL,
    status     VARCHAR(10)  NOT NULL
);

-- vendor_id is copied from the product at load time, so every dimension joins
-- straight to the fact table (a star) instead of chaining through dim_product (a snowflake).
-- purchase_rate is also copied, so profit needs no extra join.
CREATE TABLE fact_sales (
    invoice_no      INT            PRIMARY KEY,
    date_key        DATE           NOT NULL,
    store_id        INT            NOT NULL,
    product_id      INT            NOT NULL,
    vendor_id       INT            NOT NULL,
    customer_id     INT            NOT NULL COMMENT 'No customer table supplied; kept as an ID only',
    doctor_id       INT            NOT NULL COMMENT 'No doctor table supplied; kept as an ID only',
    qty_sold        SMALLINT       NOT NULL,
    mrp             DECIMAL(10,2)  NOT NULL,
    sales_rate      DECIMAL(10,2)  NOT NULL,
    purchase_rate   DECIMAL(10,2)  NOT NULL,
    discount_amount DECIMAL(10,2)  NOT NULL,
    gst_percent     TINYINT        NOT NULL,
    gross_sales     DECIMAL(12,2)  AS (qty_sold * sales_rate) STORED,
    net_revenue     DECIMAL(12,2)  AS (qty_sold * sales_rate - discount_amount) STORED,
    gross_profit    DECIMAL(12,2)  AS (qty_sold * (sales_rate - purchase_rate) - discount_amount) STORED,
    CONSTRAINT ck_qty      CHECK (qty_sold > 0),
    CONSTRAINT ck_discount CHECK (discount_amount >= 0),
    CONSTRAINT fk_date    FOREIGN KEY (date_key)   REFERENCES dim_date(date_key),
    CONSTRAINT fk_store   FOREIGN KEY (store_id)   REFERENCES dim_store(store_id),
    CONSTRAINT fk_product FOREIGN KEY (product_id) REFERENCES dim_product(product_id),
    CONSTRAINT fk_vendor  FOREIGN KEY (vendor_id)  REFERENCES dim_vendor(vendor_id)
);
