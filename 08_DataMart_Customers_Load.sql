-- =====================================================
-- Script: 08_DataMart_Customers_Load.sql
-- Purpose: Load data into Customers Data Mart
-- Author: [Your Name]
-- Date: 2025-11-04
-- Description: Populates dimension and fact tables for
--              the Customers data mart from staging tables
-- =====================================================

-- =====================================================
-- STEP 3.4: LOAD DIMENSION TABLE - DimCustomer_DataMart
-- =====================================================

-- Clear existing data
TRUNCATE TABLE FactCustomerTransactions CASCADE;
TRUNCATE TABLE DimCustomer_DataMart CASCADE;

-- Load customer dimension with enriched data
WITH customer_orders AS (
    SELECT
        CustomerID,
        MIN(OrderDate) AS FirstOrderDate,
        MAX(OrderDate) AS LastOrderDate,
        COUNT(*) AS TotalOrders,
        SUM(od.Quantity * od.UnitPrice * (1 - od.Discount)) AS TotalSpent
    FROM staging_orders o
    JOIN staging_order_details od ON o.OrderID = od.OrderID
    WHERE o.OrderDate IS NOT NULL
    GROUP BY CustomerID
)
INSERT INTO DimCustomer_DataMart (
    CustomerID,
    CompanyName,
    ContactName,
    ContactTitle,
    Address,
    City,
    Region,
    PostalCode,
    Country,
    Phone,
    CustomerSegment,
    FirstOrderDate,
    LastOrderDate
)
SELECT
    c.CustomerID,
    c.CompanyName,
    c.ContactName,
    c.ContactTitle,
    c.Address,
    c.City,
    c.Region,
    c.PostalCode,
    c.Country,
    c.Phone,
    CASE
        WHEN co.TotalOrders >= 10 AND co.TotalSpent >= 10000 THEN 'VIP'
        WHEN co.TotalOrders >= 5 OR co.TotalSpent >= 5000 THEN 'Regular'
        WHEN co.TotalOrders >= 1 THEN 'Occasional'
        ELSE 'Inactive'
    END AS CustomerSegment,
    co.FirstOrderDate,
    co.LastOrderDate
FROM staging_customers c
LEFT JOIN customer_orders co ON c.CustomerID = co.CustomerID;

-- Verify dimension load
SELECT
    'DimCustomer_DataMart' AS dimension_table,
    COUNT(*) AS total_customers,
    COUNT(CASE WHEN CustomerSegment = 'VIP' THEN 1 END) AS vip_customers,
    COUNT(CASE WHEN CustomerSegment = 'Regular' THEN 1 END) AS regular_customers,
    COUNT(CASE WHEN CustomerSegment = 'Occasional' THEN 1 END) AS occasional_customers,
    COUNT(CASE WHEN CustomerSegment = 'Inactive' THEN 1 END) AS inactive_customers,
    COUNT(DISTINCT Country) AS unique_countries
FROM DimCustomer_DataMart;

-- =====================================================
-- STEP 3.4: POPULATE FACT TABLE - FactCustomerTransactions
-- =====================================================

-- Create temporary table to calculate days since last order
WITH order_details AS (
    SELECT
        o.OrderID,
        o.CustomerID,
        o.OrderDate,
        o.Freight AS ShippingCost,
        COUNT(od.ProductID) AS NumberOfItems,
        SUM(od.Quantity * od.UnitPrice * (1 - od.Discount)) AS TotalOrderValue,
        SUM(od.Quantity * od.UnitPrice * od.Discount) AS TotalDiscount
    FROM staging_orders o
    JOIN staging_order_details od ON o.OrderID = od.OrderID
    WHERE o.OrderDate IS NOT NULL
    GROUP BY o.OrderID, o.CustomerID, o.OrderDate, o.Freight
),
customer_order_sequence AS (
    SELECT
        OrderID,
        CustomerID,
        OrderDate,
        ShippingCost,
        NumberOfItems,
        TotalOrderValue,
        TotalDiscount,
        LAG(OrderDate) OVER (PARTITION BY CustomerID ORDER BY OrderDate) AS PreviousOrderDate,
        ROW_NUMBER() OVER (PARTITION BY CustomerID ORDER BY OrderDate) AS OrderSequence
    FROM order_details
)
INSERT INTO FactCustomerTransactions (
    CustomerID,
    OrderDate,
    OrderID,
    NumberOfItems,
    TotalOrderValue,
    TotalDiscount,
    ShippingCost,
    DaysSinceLastOrder,
    IsFirstOrder
)
SELECT
    CustomerID,
    OrderDate,
    OrderID,
    NumberOfItems,
    TotalOrderValue,
    TotalDiscount,
    ShippingCost,
    CASE
        WHEN PreviousOrderDate IS NOT NULL
        THEN (OrderDate - PreviousOrderDate)
        ELSE NULL
    END AS DaysSinceLastOrder,
    CASE WHEN OrderSequence = 1 THEN TRUE ELSE FALSE END AS IsFirstOrder
FROM customer_order_sequence;

-- Verify fact table load
SELECT
    'FactCustomerTransactions' AS fact_table,
    COUNT(*) AS total_transactions,
    COUNT(DISTINCT CustomerID) AS unique_customers,
    COUNT(CASE WHEN IsFirstOrder = TRUE THEN 1 END) AS first_orders,
    MIN(OrderDate) AS earliest_transaction,
    MAX(OrderDate) AS latest_transaction,
    ROUND(SUM(TotalOrderValue)::NUMERIC, 2) AS total_transaction_value,
    ROUND(AVG(TotalOrderValue)::NUMERIC, 2) AS avg_transaction_value,
    ROUND(AVG(DaysSinceLastOrder)::NUMERIC, 1) AS avg_days_between_orders
FROM FactCustomerTransactions;

-- =====================================================
-- DATA QUALITY CHECKS
-- =====================================================

-- Check for orphaned records
SELECT
    'Transactions with Invalid CustomerID' AS check_description,
    COUNT(*) AS issue_count
FROM FactCustomerTransactions fct
LEFT JOIN DimCustomer_DataMart c ON fct.CustomerID = c.CustomerID
WHERE c.CustomerID IS NULL;

-- Check for customers without transactions
SELECT
    'Customers without Transactions' AS check_description,
    COUNT(*) AS issue_count
FROM DimCustomer_DataMart c
LEFT JOIN FactCustomerTransactions fct ON c.CustomerID = fct.CustomerID
WHERE fct.TransactionID IS NULL;

-- Verify transaction values
WITH staging_totals AS (
    SELECT
        COUNT(DISTINCT o.OrderID) AS order_count,
        SUM(od.Quantity * od.UnitPrice * (1 - od.Discount)) AS total_value
    FROM staging_orders o
    JOIN staging_order_details od ON o.OrderID = od.OrderID
    WHERE o.OrderDate IS NOT NULL
),
datamart_totals AS (
    SELECT
        COUNT(DISTINCT OrderID) AS order_count,
        SUM(TotalOrderValue) AS total_value
    FROM FactCustomerTransactions
)
SELECT
    'Transaction Value Integrity Check' AS check_type,
    st.order_count AS staging_orders,
    dt.order_count AS datamart_orders,
    ROUND(st.total_value::NUMERIC, 2) AS staging_total,
    ROUND(dt.total_value::NUMERIC, 2) AS datamart_total,
    CASE
        WHEN st.order_count = dt.order_count
         AND ABS(st.total_value - dt.total_value) < 0.01 THEN 'PASS'
        ELSE 'FAIL - Values do not match'
    END AS integrity_status
FROM staging_totals st, datamart_totals dt;

-- =====================================================
-- SAMPLE DATA PREVIEW
-- =====================================================

-- Display top customers by transaction value
SELECT
    c.CompanyName,
    c.CustomerSegment,
    c.Country,
    c.City,
    COUNT(fct.TransactionID) AS TotalTransactions,
    ROUND(SUM(fct.TotalOrderValue)::NUMERIC, 2) AS TotalSpent,
    ROUND(AVG(fct.TotalOrderValue)::NUMERIC, 2) AS AvgOrderValue,
    ROUND(AVG(fct.DaysSinceLastOrder)::NUMERIC, 1) AS AvgDaysBetweenOrders,
    c.FirstOrderDate,
    c.LastOrderDate
FROM DimCustomer_DataMart c
JOIN FactCustomerTransactions fct ON c.CustomerID = fct.CustomerID
GROUP BY
    c.CustomerID,
    c.CompanyName,
    c.CustomerSegment,
    c.Country,
    c.City,
    c.FirstOrderDate,
    c.LastOrderDate
ORDER BY TotalSpent DESC
LIMIT 10;

-- =====================================================
-- LOAD SUMMARY
-- =====================================================

SELECT
    'CUSTOMERS DATA MART LOAD SUMMARY' AS summary_title,
    (SELECT COUNT(*) FROM DimCustomer_DataMart) AS customers_loaded,
    (SELECT COUNT(*) FROM FactCustomerTransactions) AS transactions_loaded,
    (SELECT COUNT(DISTINCT CustomerID) FROM FactCustomerTransactions) AS active_customers,
    (SELECT ROUND(SUM(TotalOrderValue)::NUMERIC, 2) FROM FactCustomerTransactions) AS total_transaction_value,
    (SELECT ROUND(AVG(TotalOrderValue)::NUMERIC, 2) FROM FactCustomerTransactions) AS avg_order_value,
    (SELECT MIN(OrderDate) FROM FactCustomerTransactions) AS data_start_date,
    (SELECT MAX(OrderDate) FROM FactCustomerTransactions) AS data_end_date;