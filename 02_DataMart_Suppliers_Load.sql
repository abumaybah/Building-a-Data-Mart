-- =====================================================
-- Script: 02_DataMart_Suppliers_Load.sql
-- Purpose: Load data into Suppliers Data Mart
-- Author: [Your Name]
-- Date: 2025-11-04
-- Description: Populates dimension and fact tables for
--              the Suppliers data mart from staging tables
-- =====================================================

-- =====================================================
-- STEP 1.4: LOAD DIMENSION TABLE - DimSupplier_DataMart
-- =====================================================

-- Clear existing data (if reloading)
TRUNCATE TABLE FactSupplierPurchases CASCADE;
TRUNCATE TABLE DimSupplier_DataMart CASCADE;

-- Load supplier dimension data from staging
INSERT INTO DimSupplier_DataMart (
    SupplierID,
    CompanyName,
    ContactName,
    ContactTitle,
    Address,
    City,
    Region,
    PostalCode,
    Country,
    Phone,
    Fax,
    HomePage
)
SELECT
    SupplierID,
    CompanyName,
    ContactName,
    ContactTitle,
    Address,
    City,
    Region,
    PostalCode,
    Country,
    Phone,
    Fax,
    HomePage
FROM staging_suppliers;

-- Verify dimension load
SELECT
    'DimSupplier_DataMart' AS dimension_table,
    COUNT(*) AS record_count,
    COUNT(DISTINCT Country) AS unique_countries,
    COUNT(DISTINCT City) AS unique_cities
FROM DimSupplier_DataMart;

-- =====================================================
-- STEP 1.4: POPULATE FACT TABLE - FactSupplierPurchases
-- =====================================================

-- Aggregate purchase data by supplier from staging tables
-- This represents the relationship between suppliers and purchases
INSERT INTO FactSupplierPurchases (
    SupplierID,
    TotalPurchaseAmount,
    PurchaseDate,
    NumberOfProducts,
    TotalQuantity,
    AverageUnitPrice
)
SELECT
    p.SupplierID,
    SUM(od.UnitPrice * od.Quantity * (1 - od.Discount)) AS TotalPurchaseAmount,
    o.OrderDate AS PurchaseDate,
    COUNT(DISTINCT od.ProductID) AS NumberOfProducts,
    SUM(od.Quantity) AS TotalQuantity,
    AVG(od.UnitPrice) AS AverageUnitPrice
FROM staging_order_details od
JOIN staging_products p ON od.ProductID = p.ProductID
JOIN staging_orders o ON od.OrderID = o.OrderID
WHERE p.SupplierID IS NOT NULL
  AND o.OrderDate IS NOT NULL
GROUP BY p.SupplierID, o.OrderDate;

-- Verify fact table load
SELECT
    'FactSupplierPurchases' AS fact_table,
    COUNT(*) AS total_records,
    COUNT(DISTINCT SupplierID) AS unique_suppliers,
    MIN(PurchaseDate) AS earliest_purchase,
    MAX(PurchaseDate) AS latest_purchase,
    ROUND(SUM(TotalPurchaseAmount)::NUMERIC, 2) AS total_procurement_value,
    ROUND(AVG(TotalPurchaseAmount)::NUMERIC, 2) AS avg_purchase_amount
FROM FactSupplierPurchases;

-- =====================================================
-- DATA QUALITY CHECKS
-- =====================================================

-- Check for orphaned records in fact table
SELECT
    'Purchases with Invalid SupplierID' AS check_description,
    COUNT(*) AS issue_count
FROM FactSupplierPurchases fsp
LEFT JOIN DimSupplier_DataMart s ON fsp.SupplierID = s.SupplierID
WHERE s.SupplierID IS NULL;

-- Check for suppliers without purchases
SELECT
    'Suppliers without Purchases' AS check_description,
    COUNT(*) AS issue_count
FROM DimSupplier_DataMart s
LEFT JOIN FactSupplierPurchases fsp ON s.SupplierID = fsp.SupplierID
WHERE fsp.PurchaseID IS NULL;

-- Verify data integrity: compare totals
WITH staging_totals AS (
    SELECT
        COUNT(DISTINCT p.SupplierID) AS supplier_count,
        SUM(od.UnitPrice * od.Quantity * (1 - od.Discount)) AS total_amount
    FROM staging_order_details od
    JOIN staging_products p ON od.ProductID = p.ProductID
    JOIN staging_orders o ON od.OrderID = o.OrderID
    WHERE p.SupplierID IS NOT NULL
      AND o.OrderDate IS NOT NULL
),
datamart_totals AS (
    SELECT
        COUNT(DISTINCT SupplierID) AS supplier_count,
        SUM(TotalPurchaseAmount) AS total_amount
    FROM FactSupplierPurchases
)
SELECT
    'Data Integrity Check' AS check_type,
    st.supplier_count AS staging_suppliers,
    dt.supplier_count AS datamart_suppliers,
    ROUND(st.total_amount::NUMERIC, 2) AS staging_total,
    ROUND(dt.total_amount::NUMERIC, 2) AS datamart_total,
    CASE
        WHEN ABS(st.total_amount - dt.total_amount) < 0.01 THEN 'PASS'
        ELSE 'FAIL - Amounts do not match'
    END AS integrity_status
FROM staging_totals st, datamart_totals dt;

-- =====================================================
-- SAMPLE DATA PREVIEW
-- =====================================================

-- Display sample records from the loaded data mart
SELECT
    fsp.PurchaseID,
    s.CompanyName AS Supplier,
    s.Country,
    fsp.PurchaseDate,
    fsp.NumberOfProducts,
    fsp.TotalQuantity,
    ROUND(fsp.AverageUnitPrice::NUMERIC, 2) AS AvgUnitPrice,
    ROUND(fsp.TotalPurchaseAmount::NUMERIC, 2) AS TotalAmount
FROM FactSupplierPurchases fsp
JOIN DimSupplier_DataMart s ON fsp.SupplierID = s.SupplierID
ORDER BY fsp.TotalPurchaseAmount DESC
LIMIT 10;

-- =====================================================
-- LOAD SUMMARY
-- =====================================================

SELECT
    'SUPPLIERS DATA MART LOAD SUMMARY' AS summary_title,
    (SELECT COUNT(*) FROM DimSupplier_DataMart) AS suppliers_loaded,
    (SELECT COUNT(*) FROM FactSupplierPurchases) AS purchase_records_loaded,
    (SELECT COUNT(DISTINCT SupplierID) FROM FactSupplierPurchases) AS active_suppliers,
    (SELECT ROUND(SUM(TotalPurchaseAmount)::NUMERIC, 2) FROM FactSupplierPurchases) AS total_procurement_value,
    (SELECT MIN(PurchaseDate) FROM FactSupplierPurchases) AS data_start_date,
    (SELECT MAX(PurchaseDate) FROM FactSupplierPurchases) AS data_end_date;