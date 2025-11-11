-- =====================================================
-- Script: 10_DataMart_Sales_Queries.sql
-- Purpose: Business Intelligence Queries for Sales
-- Author: [Your Name]
-- Date: 2025-11-04
-- Description: Complex BI queries for sales analysis
--              using the existing FactSales from DWH
--              Note: This data mart reuses the existing
--              star schema created in the DWH lesson
-- =====================================================

-- =====================================================
-- QUERY 1: Aggregate Sales by Month and Category
-- =====================================================
-- Purpose: Analyze monthly sales trends by product category

SELECT
    d.Month,
    d.Year,
    d.MonthName,
    c.CategoryName,
    COUNT(fs.SalesID) AS NumberOfSales,
    SUM(fs.QuantitySold) AS TotalUnitsSold,
    ROUND(SUM(fs.TotalAmount)::NUMERIC, 2) AS TotalSales,
    ROUND(AVG(fs.TotalAmount)::NUMERIC, 2) AS AvgSaleAmount,
    ROUND(SUM(fs.TaxAmount)::NUMERIC, 2) AS TotalTaxCollected,
    ROUND(AVG(fs.Discount)::NUMERIC, 4) AS AvgDiscountRate
FROM FactSales fs
JOIN DimDate d ON fs.DateID = d.DateID
JOIN DimCategory c ON fs.CategoryID = c.CategoryID
GROUP BY
    d.Month,
    d.Year,
    d.MonthName,
    c.CategoryName
ORDER BY
    d.Year,
    d.Month,
    TotalSales DESC;

-- =====================================================
-- QUERY 2: Top-Selling Products per Quarter
-- =====================================================
-- Purpose: Identify best-selling products each quarter

WITH quarterly_product_sales AS (
    SELECT
        d.Quarter,
        d.Year,
        p.ProductName,
        c.CategoryName,
        SUM(fs.QuantitySold) AS TotalQuantitySold,
        SUM(fs.TotalAmount) AS TotalRevenue,
        COUNT(fs.SalesID) AS NumberOfSales,
        ROW_NUMBER() OVER (
            PARTITION BY d.Year, d.Quarter
            ORDER BY SUM(fs.QuantitySold) DESC
        ) AS QuarterlyRank
    FROM FactSales fs
    JOIN DimDate d ON fs.DateID = d.DateID
    JOIN DimProduct p ON fs.ProductID = p.ProductID
    JOIN DimCategory c ON p.CategoryID = c.CategoryID
    GROUP BY
        d.Quarter,
        d.Year,
        p.ProductName,
        c.CategoryName
)
SELECT
    Year,
    Quarter,
    QuarterlyRank AS Rank,
    ProductName,
    CategoryName,
    TotalQuantitySold,
    ROUND(TotalRevenue::NUMERIC, 2) AS TotalRevenue,
    NumberOfSales
FROM quarterly_product_sales
WHERE QuarterlyRank <= 5
ORDER BY
    Year,
    Quarter,
    QuarterlyRank;

-- =====================================================
-- QUERY 3: Sales Performance by Employee
-- =====================================================
-- Purpose: Evaluate employee sales performance

SELECT
    e.EmployeeID,
    e.FirstName,
    e.LastName,
    e.Title,
    e.City AS EmployeeCity,
    COUNT(fs.SalesID) AS NumberOfSales,
    SUM(fs.QuantitySold) AS TotalUnitsSold,
    ROUND(SUM(fs.TotalAmount)::NUMERIC, 2) AS TotalSales,
    ROUND(AVG(fs.TotalAmount)::NUMERIC, 2) AS AvgSaleAmount,
    COUNT(DISTINCT fs.CustomerID) AS UniqueCustomers,
    COUNT(DISTINCT fs.ProductID) AS UniqueProducts,
    ROUND(SUM(fs.TaxAmount)::NUMERIC, 2) AS TotalTaxGenerated,
    RANK() OVER (ORDER BY SUM(fs.TotalAmount) DESC) AS SalesRank
FROM FactSales fs
JOIN DimEmployee e ON fs.EmployeeID = e.EmployeeID
GROUP BY
    e.EmployeeID,
    e.FirstName,
    e.LastName,
    e.Title,
    e.City
ORDER BY TotalSales DESC;

-- =====================================================
-- QUERY 4: Customer Sales Overview
-- =====================================================
-- Purpose: Comprehensive customer purchasing analysis

SELECT
    cu.CustomerID,
    cu.CompanyName,
    cu.Country,
    cu.City,
    COUNT(DISTINCT fs.SalesID) AS TransactionsCount,
    COUNT(DISTINCT d.Date) AS PurchaseDays,
    SUM(fs.QuantitySold) AS TotalItemsPurchased,
    ROUND(SUM(fs.TotalAmount)::NUMERIC, 2) AS TotalSpent,
    ROUND(AVG(fs.TotalAmount)::NUMERIC, 2) AS AvgTransactionValue,
    ROUND(SUM(fs.TaxAmount)::NUMERIC, 2) AS TotalTaxPaid,
    COUNT(DISTINCT fs.ProductID) AS UniqueProductsPurchased,
    COUNT(DISTINCT fs.CategoryID) AS UniqueCategoriesPurchased,
    MIN(d.Date) AS FirstPurchaseDate,
    MAX(d.Date) AS LastPurchaseDate
FROM FactSales fs
JOIN DimCustomer cu ON fs.CustomerID = cu.CustomerID
JOIN DimDate d ON fs.DateID = d.DateID
GROUP BY
    cu.CustomerID,
    cu.CompanyName,
    cu.Country,
    cu.City
ORDER BY TotalSpent DESC;

-- =====================================================
-- QUERY 5: Monthly Sales Growth Rate
-- =====================================================
-- Purpose: Calculate month-over-month sales growth

WITH MonthlySales AS (
    SELECT
        d.Year,
        d.Month,
        d.MonthName,
        SUM(fs.TotalAmount) AS TotalSales,
        SUM(fs.QuantitySold) AS TotalQuantity,
        COUNT(fs.SalesID) AS NumberOfTransactions
    FROM FactSales fs
    JOIN DimDate d ON fs.DateID = d.DateID
    GROUP BY
        d.Year,
        d.Month,
        d.MonthName
),
MonthlyGrowth AS (
    SELECT
        Year,
        Month,
        MonthName,
        ROUND(TotalSales::NUMERIC, 2) AS TotalSales,
        TotalQuantity,
        NumberOfTransactions,
        LAG(TotalSales) OVER (ORDER BY Year, Month) AS PreviousMonthSales,
        ROUND(
            ((TotalSales - LAG(TotalSales) OVER (ORDER BY Year, Month)) /
            NULLIF(LAG(TotalSales) OVER (ORDER BY Year, Month), 0) * 100)::NUMERIC,
            2
        ) AS GrowthRate
    FROM MonthlySales
)
SELECT
    Year,
    Month,
    MonthName,
    TotalSales,
    TotalQuantity,
    NumberOfTransactions,
    ROUND(PreviousMonthSales::NUMERIC, 2) AS PreviousMonthSales,
    GrowthRate AS MonthOverMonthGrowthPct
FROM MonthlyGrowth
ORDER BY Year, Month;

-- =====================================================
-- QUERY 6: Sales by Region and Country
-- =====================================================
-- Purpose: Geographic sales distribution analysis

SELECT
    cu.Country,
    cu.Region,
    COUNT(DISTINCT cu.CustomerID) AS NumberOfCustomers,
    COUNT(fs.SalesID) AS TotalTransactions,
    SUM(fs.QuantitySold) AS TotalUnitsSold,
    ROUND(SUM(fs.TotalAmount)::NUMERIC, 2) AS TotalRevenue,
    ROUND(AVG(fs.TotalAmount)::NUMERIC, 2) AS AvgTransactionValue,
    ROUND(
        SUM(fs.TotalAmount) / NULLIF(COUNT(DISTINCT cu.CustomerID), 0),
        2
    ) AS RevenuePerCustomer,
    COUNT(DISTINCT fs.ProductID) AS UniqueProductsSold
FROM FactSales fs
JOIN DimCustomer cu ON fs.CustomerID = cu.CustomerID
GROUP BY
    cu.Country,
    cu.Region
ORDER BY TotalRevenue DESC;

-- =====================================================
-- QUERY 7: Product Category Performance Comparison
-- =====================================================
-- Purpose: Detailed category-level performance metrics

WITH category_metrics AS (
    SELECT
        c.CategoryID,
        c.CategoryName,
        COUNT(fs.SalesID) AS TotalSales,
        SUM(fs.QuantitySold) AS TotalQuantity,
        SUM(fs.TotalAmount) AS TotalRevenue,
        AVG(fs.TotalAmount) AS AvgSaleValue,
        SUM(fs.TaxAmount) AS TotalTax
    FROM FactSales fs
    JOIN DimCategory c ON fs.CategoryID = c.CategoryID
    GROUP BY
        c.CategoryID,
        c.CategoryName
),
total_revenue AS (
    SELECT SUM(TotalAmount) AS GrandTotal FROM FactSales
)
SELECT
    cm.CategoryName,
    cm.TotalSales,
    cm.TotalQuantity,
    ROUND(cm.TotalRevenue::NUMERIC, 2) AS TotalRevenue,
    ROUND(cm.AvgSaleValue::NUMERIC, 2) AS AvgSaleValue,
    ROUND(cm.TotalTax::NUMERIC, 2) AS TotalTax,
    ROUND((cm.TotalRevenue / tr.GrandTotal * 100)::NUMERIC, 2) AS MarketSharePct,
    RANK() OVER (ORDER BY cm.TotalRevenue DESC) AS RevenueRank,
    ROUND(
        SUM(cm.TotalRevenue) OVER (ORDER BY cm.TotalRevenue DESC) / tr.GrandTotal * 100,
        2
    ) AS CumulativeMarketSharePct
FROM category_metrics cm, total_revenue tr
ORDER BY RevenueRank;

-- =====================================================
-- QUERY 8: Seasonal Sales Analysis
-- =====================================================
-- Purpose: Identify seasonal patterns in sales

SELECT
    d.Quarter,
    d.Month,
    d.MonthName,
    COUNT(fs.SalesID) AS NumberOfSales,
    SUM(fs.QuantitySold) AS TotalQuantity,
    ROUND(SUM(fs.TotalAmount)::NUMERIC, 2) AS TotalRevenue,
    ROUND(AVG(fs.TotalAmount)::NUMERIC, 2) AS AvgTransactionValue,
    COUNT(DISTINCT fs.CustomerID) AS UniqueCustomers,
    ROUND(
        SUM(fs.TotalAmount) / NULLIF(COUNT(DISTINCT d.Date), 0),
        2
    ) AS AvgDailyRevenue
FROM FactSales fs
JOIN DimDate d ON fs.DateID = d.DateID
GROUP BY
    d.Quarter,
    d.Month,
    d.MonthName
ORDER BY
    d.Quarter,
    d.Month;

-- =====================================================
-- QUERY 9: Discount Impact Analysis
-- =====================================================
-- Purpose: Analyze the impact of discounts on sales

WITH discount_tiers AS (
    SELECT
        SalesID,
        TotalAmount,
        QuantitySold,
        Discount,
        CASE
            WHEN Discount = 0 THEN 'No Discount'
            WHEN Discount <= 0.05 THEN '1-5% Discount'
            WHEN Discount <= 0.10 THEN '6-10% Discount'
            WHEN Discount <= 0.15 THEN '11-15% Discount'
            ELSE 'Over 15% Discount'
        END AS DiscountTier
    FROM FactSales
)
SELECT
    DiscountTier,
    COUNT(*) AS NumberOfSales,
    SUM(QuantitySold) AS TotalQuantity,
    ROUND(SUM(TotalAmount)::NUMERIC, 2) AS TotalRevenue,
    ROUND(AVG(TotalAmount)::NUMERIC, 2) AS AvgSaleValue,
    ROUND(AVG(Discount)::NUMERIC, 4) AS AvgDiscountRate,
    ROUND(
        SUM(TotalAmount) / NULLIF(SUM(SUM(TotalAmount)) OVER (), 0) * 100,
        2
    ) AS RevenueContributionPct
FROM discount_tiers
GROUP BY DiscountTier
ORDER BY
    CASE DiscountTier
        WHEN 'No Discount' THEN 1
        WHEN '1-5% Discount' THEN 2
        WHEN '6-10% Discount' THEN 3
        WHEN '11-15% Discount' THEN 4
        ELSE 5
    END;

-- =====================================================
-- QUERY 10: Year-over-Year Comparison
-- =====================================================
-- Purpose: Compare sales performance across years

SELECT
    d.Year,
    d.Quarter,
    COUNT(fs.SalesID) AS TotalSales,
    SUM(fs.QuantitySold) AS TotalQuantity,
    ROUND(SUM(fs.TotalAmount)::NUMERIC, 2) AS TotalRevenue,
    ROUND(AVG(fs.TotalAmount)::NUMERIC, 2) AS AvgTransactionValue,
    LAG(SUM(fs.TotalAmount)) OVER (PARTITION BY d.Quarter ORDER BY d.Year) AS PreviousYearRevenue,
    ROUND(
        ((SUM(fs.TotalAmount) - LAG(SUM(fs.TotalAmount)) OVER (PARTITION BY d.Quarter ORDER BY d.Year)) /
        NULLIF(LAG(SUM(fs.TotalAmount)) OVER (PARTITION BY d.Quarter ORDER BY d.Year), 0) * 100)::NUMERIC,
        2
    ) AS YearOverYearGrowthPct
FROM FactSales fs
JOIN DimDate d ON fs.DateID = d.DateID
GROUP BY
    d.Year,
    d.Quarter
ORDER BY
    d.Year,
    d.Quarter;