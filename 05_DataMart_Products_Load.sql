-- =====================================================
-- Script: 05_DataMart_Products_Load.sql
-- Purpose: Load data into Products Data Mart
-- Author: [Your Name]
-- Date: 2025-11-04
-- Description: Populates dimension and fact tables for
--              the Products data mart from staging tables
-- =====================================================

-- =====================================================
-- STEP 2.4: LOAD DIMENSION TABLES
-- =====================================================

-- Clear existing data
TRUNCATE TABLE FactProductPerformance CASCADE;
TRUNCATE TABLE DimProduct_DataMart CASCADE;
TRUNCATE TABLE DimCategory_DataMart CASCADE;

-- Load category dimension
INSERT INTO DimCategory_DataMart (
    CategoryID,
    CategoryName,
    Description
)
SELECT
    CategoryID,
    CategoryName,
    Description
FROM staging_categories;

-- Verify category load
SELECT
    'DimCategory_DataMart' AS dimension_table,
    COUNT(*) AS record_count
FROM DimCategory_DataMart;

-- Load product dimension
INSERT INTO DimProduct_DataMart (
    ProductID,
    ProductName,
    CategoryID,
    SupplierID,
    QuantityPerUnit,
    UnitPrice,
    UnitsInStock,
    UnitsOnOrder,
    ReorderLevel,
    Discontinued
)
SELECT
    ProductID,
    ProductName,
    CategoryID,
    SupplierID,
    QuantityPerUnit,
    UnitPrice,
    UnitsInStock,
    UnitsOnOrder,
    ReorderLevel,
    Discontinued
FROM staging_products;

-- Verify product load
SELECT
    'DimProduct_DataMart' AS dimension_table,
    COUNT(*) AS total_products,
    COUNT(CASE WHEN Discontinued = FALSE THEN 1 END) AS active_products,
    COUNT(CASE WHEN Discontinued = TRUE THEN 1 END) AS discontinued_products,
    COUNT(DISTINCT CategoryID) AS unique_categories
FROM DimProduct_DataMart;

-- =====================================================
-- STEP 2.4: POPULATE FACT TABLE - FactProductPerformance
-- =====================================================

-- Load product performance data from staging tables
-- Aggregated by product and order date for analysis
INSERT INTO FactProductPerformance (
    ProductID,
    CategoryID,
    OrderDate,
    QuantitySold,
    UnitPrice,
    Discount,
    TotalRevenue,
    TotalCost,
    GrossProfit,
    NumberOfOrders
)
SELECT
    p.ProductID,
    p.CategoryID,
    o.OrderDate,
    SUM(od.Quantity) AS QuantitySold,
    AVG(od.UnitPrice) AS UnitPrice,
    AVG(od.Discount) AS Discount,
    SUM(od.Quantity * od.UnitPrice * (1 - od.Discount)) AS TotalRevenue,
    -- Estimate cost as 60% of unit price (simplified assumption)
    SUM(od.Quantity * od.UnitPrice * 0.6) AS TotalCost,
    -- Calculate gross profit
    SUM(od.Quantity * od.UnitPrice * (1 - od.Discount)) -
    SUM(od.Quantity * od.UnitPrice * 0.6) AS GrossProfit,
    COUNT(DISTINCT od.OrderID) AS NumberOfOrders
FROM staging_order_details od
JOIN staging_orders o ON od.OrderID = o.OrderID
JOIN staging_products p ON od.ProductID = p.ProductID
WHERE o.OrderDate IS NOT NULL
  AND p.CategoryID IS NOT NULL
GROUP BY
    p.ProductID,
    p.CategoryID,
    o.OrderDate;

-- Verify fact table load
SELECT
    'FactProductPerformance' AS fact_table,
    COUNT(*) AS total_records,
    COUNT(DISTINCT ProductID) AS unique_products,
    COUNT(DISTINCT CategoryID) AS unique_categories,
    MIN(OrderDate) AS earliest_sale,
    MAX(OrderDate) AS latest_sale,
    ROUND(SUM(TotalRevenue)::NUMERIC, 2) AS total_revenue,
    ROUND(SUM(GrossProfit)::NUMERIC, 2) AS total_gross_profit,
    ROUND(AVG(TotalRevenue)::NUMERIC, 2) AS avg_daily_product_revenue
FROM FactProductPerformance;

-- =====================================================
-- DATA QUALITY CHECKS
-- =====================================================

-- Check for orphaned records
SELECT
    'Performance records with invalid ProductID' AS check_description,
    COUNT(*) AS issue_count
FROM FactProductPerformance fpp
LEFT JOIN DimProduct_DataMart p ON fpp.ProductID = p.ProductID
WHERE p.ProductID IS NULL;

SELECT
    'Performance records with invalid CategoryID' AS check_description,
    COUNT(*) AS issue_count
FROM FactProductPerformance fpp
LEFT JOIN DimCategory_DataMart c ON fpp.CategoryID = c.CategoryID
WHERE c.CategoryID IS NULL;

-- Check for products without sales
SELECT
    'Products without any sales' AS check_description,
    COUNT(*) AS issue_count
FROM DimProduct_DataMart p
LEFT JOIN FactProductPerformance fpp ON p.ProductID = fpp.ProductID
WHERE fpp.PerformanceID IS NULL;

-- Verify revenue calculations
WITH staging_totals AS (
    SELECT
        SUM(od.Quantity * od.UnitPrice * (1 - od.Discount)) AS total_revenue
    FROM staging_order_details od
    JOIN staging_orders o ON od.OrderID = o.OrderID
    WHERE o.OrderDate IS NOT NULL
),
datamart_totals AS (
    SELECT
        SUM(TotalRevenue) AS total_revenue
    FROM FactProductPerformance
)
SELECT
    'Revenue Integrity Check' AS check_type,
    ROUND(st.total_revenue::NUMERIC, 2) AS staging_revenue,
    ROUND(dt.total_revenue::NUMERIC, 2) AS datamart_revenue,
    CASE
        WHEN ABS(st.total_revenue - dt.total_revenue) < 0.01 THEN 'PASS'
        ELSE 'FAIL - Revenues do not match'
    END AS integrity_status
FROM staging_totals st, datamart_totals dt;

-- =====================================================
-- SAMPLE DATA PREVIEW
-- =====================================================

-- Display top performing products
SELECT
    p.ProductName,
    c.CategoryName,
    COUNT(fpp.PerformanceID) AS SalesDays,
    SUM(fpp.QuantitySold) AS TotalQuantitySold,
    ROUND(SUM(fpp.TotalRevenue)::NUMERIC, 2) AS TotalRevenue,
    ROUND(SUM(fpp.GrossProfit)::NUMERIC, 2) AS TotalGrossProfit,
    ROUND(AVG(fpp.TotalRevenue)::NUMERIC, 2) AS AvgDailyRevenue
FROM FactProductPerformance fpp
JOIN DimProduct_DataMart p ON fpp.ProductID = p.ProductID
JOIN DimCategory_DataMart c ON fpp.CategoryID = c.CategoryID
GROUP BY
    p.ProductID,
    p.ProductName,
    c.CategoryName
ORDER BY TotalRevenue DESC
LIMIT 10;

-- =====================================================
-- LOAD SUMMARY
-- =====================================================

SELECT
    'PRODUCTS DATA MART LOAD SUMMARY' AS summary_title,
    (SELECT COUNT(*) FROM DimCategory_DataMart) AS categories_loaded,
    (SELECT COUNT(*) FROM DimProduct_DataMart) AS products_loaded,
    (SELECT COUNT(*) FROM FactProductPerformance) AS performance_records_loaded,
    (SELECT COUNT(DISTINCT ProductID) FROM FactProductPerformance) AS products_with_sales,
    (SELECT ROUND(SUM(TotalRevenue)::NUMERIC, 2) FROM FactProductPerformance) AS total_revenue,
    (SELECT ROUND(SUM(GrossProfit)::NUMERIC, 2) FROM FactProductPerformance) AS total_gross_profit,
    (SELECT MIN(OrderDate) FROM FactProductPerformance) AS data_start_date,
    (SELECT MAX(OrderDate) FROM FactProductPerformance) AS data_end_date;