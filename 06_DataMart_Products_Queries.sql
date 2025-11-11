-- =====================================================
-- Script: 06_DataMart_Products_Queries.sql
-- Purpose: Business Intelligence Queries for Products
-- Author: [Your Name]
-- Date: 2025-11-04
-- Description: Complex BI queries for product performance,
--              inventory analysis, and profitability
-- =====================================================

-- =====================================================
-- QUERY 1: Product Performance Overview
-- =====================================================
-- Purpose: Comprehensive product performance analysis

SELECT
    p.ProductID,
    p.ProductName,
    c.CategoryName,
    p.QuantityPerUnit,
    p.UnitPrice AS CurrentUnitPrice,
    p.UnitsInStock,
    p.Discontinued,
    COUNT(DISTINCT fpp.PerformanceID) AS TotalSalesDays,
    SUM(fpp.QuantitySold) AS TotalQuantitySold,
    SUM(fpp.NumberOfOrders) AS TotalOrders,
    ROUND(SUM(fpp.TotalRevenue)::NUMERIC, 2) AS TotalRevenue,
    ROUND(SUM(fpp.GrossProfit)::NUMERIC, 2) AS TotalGrossProfit,
    ROUND(AVG(fpp.TotalRevenue)::NUMERIC, 2) AS AvgDailyRevenue,
    ROUND((SUM(fpp.GrossProfit) / NULLIF(SUM(fpp.TotalRevenue), 0) * 100)::NUMERIC, 2) AS GrossProfitMarginPct
FROM DimProduct_DataMart p
JOIN DimCategory_DataMart c ON p.CategoryID = c.CategoryID
LEFT JOIN FactProductPerformance fpp ON p.ProductID = fpp.ProductID
GROUP BY
    p.ProductID,
    p.ProductName,
    c.CategoryName,
    p.QuantityPerUnit,
    p.UnitPrice,
    p.UnitsInStock,
    p.Discontinued
ORDER BY TotalRevenue DESC;

-- =====================================================
-- QUERY 2: Category Performance Analysis
-- =====================================================
-- Purpose: Analyze sales and profitability by category

SELECT
    c.CategoryID,
    c.CategoryName,
    c.Description,
    COUNT(DISTINCT p.ProductID) AS NumberOfProducts,
    COUNT(DISTINCT CASE WHEN p.Discontinued = FALSE THEN p.ProductID END) AS ActiveProducts,
    SUM(fpp.QuantitySold) AS TotalUnitsSold,
    SUM(fpp.NumberOfOrders) AS TotalOrders,
    ROUND(SUM(fpp.TotalRevenue)::NUMERIC, 2) AS TotalRevenue,
    ROUND(SUM(fpp.GrossProfit)::NUMERIC, 2) AS TotalGrossProfit,
    ROUND(AVG(fpp.TotalRevenue)::NUMERIC, 2) AS AvgRevenuePerTransaction,
    ROUND((SUM(fpp.GrossProfit) / NULLIF(SUM(fpp.TotalRevenue), 0) * 100)::NUMERIC, 2) AS ProfitMarginPct,
    RANK() OVER (ORDER BY SUM(fpp.TotalRevenue) DESC) AS RevenueRank
FROM DimCategory_DataMart c
JOIN DimProduct_DataMart p ON c.CategoryID = p.CategoryID
LEFT JOIN FactProductPerformance fpp ON p.ProductID = fpp.ProductID
GROUP BY
    c.CategoryID,
    c.CategoryName,
    c.Description
ORDER BY TotalRevenue DESC;

-- =====================================================
-- QUERY 3: Monthly Product Sales Trends
-- =====================================================
-- Purpose: Track product sales trends over time

SELECT
    p.ProductName,
    c.CategoryName,
    EXTRACT(YEAR FROM fpp.OrderDate) AS Year,
    EXTRACT(MONTH FROM fpp.OrderDate) AS Month,
    TO_CHAR(fpp.OrderDate, 'Month') AS MonthName,
    SUM(fpp.QuantitySold) AS UnitsSold,
    SUM(fpp.NumberOfOrders) AS Orders,
    ROUND(SUM(fpp.TotalRevenue)::NUMERIC, 2) AS Revenue,
    ROUND(SUM(fpp.GrossProfit)::NUMERIC, 2) AS GrossProfit,
    ROUND(AVG(fpp.Discount)::NUMERIC, 4) AS AvgDiscount
FROM FactProductPerformance fpp
JOIN DimProduct_DataMart p ON fpp.ProductID = p.ProductID
JOIN DimCategory_DataMart c ON fpp.CategoryID = c.CategoryID
GROUP BY
    p.ProductID,
    p.ProductName,
    c.CategoryName,
    Year,
    Month,
    MonthName
ORDER BY
    p.ProductName,
    Year,
    Month;

-- =====================================================
-- QUERY 4: Top and Bottom Performing Products
-- =====================================================
-- Purpose: Identify best and worst performing products

WITH product_performance AS (
    SELECT
        p.ProductID,
        p.ProductName,
        c.CategoryName,
        SUM(fpp.TotalRevenue) AS TotalRevenue,
        SUM(fpp.QuantitySold) AS TotalQuantitySold,
        RANK() OVER (ORDER BY SUM(fpp.TotalRevenue) DESC) AS RevenueRank
    FROM FactProductPerformance fpp
    JOIN DimProduct_DataMart p ON fpp.ProductID = p.ProductID
    JOIN DimCategory_DataMart c ON fpp.CategoryID = c.CategoryID
    GROUP BY
        p.ProductID,
        p.ProductName,
        c.CategoryName
),
ranked_products AS (
    SELECT
        *,
        (SELECT COUNT(*) FROM product_performance) AS TotalProducts
    FROM product_performance
)
SELECT
    ProductName,
    CategoryName,
    ROUND(TotalRevenue::NUMERIC, 2) AS TotalRevenue,
    TotalQuantitySold,
    RevenueRank,
    CASE
        WHEN RevenueRank <= 10 THEN 'Top 10 Performer'
        WHEN RevenueRank > TotalProducts - 10 THEN 'Bottom 10 Performer'
        ELSE 'Mid-Range Performer'
    END AS PerformanceCategory
FROM ranked_products
WHERE RevenueRank <= 10
   OR RevenueRank > TotalProducts - 10
ORDER BY RevenueRank;

-- =====================================================
-- QUERY 5: Product Inventory Status Analysis
-- =====================================================
-- Purpose: Analyze inventory levels and identify reorder needs

SELECT
    p.ProductID,
    p.ProductName,
    c.CategoryName,
    p.UnitsInStock,
    p.UnitsOnOrder,
    p.ReorderLevel,
    p.Discontinued,
    COALESCE(SUM(fpp.QuantitySold), 0) AS TotalSold,
    ROUND(COALESCE(AVG(fpp.QuantitySold), 0)::NUMERIC, 2) AS AvgDailySales,
    CASE
        WHEN p.Discontinued = TRUE THEN 'Discontinued'
        WHEN p.UnitsInStock = 0 THEN 'Out of Stock'
        WHEN p.UnitsInStock <= p.ReorderLevel THEN 'Reorder Required'
        WHEN p.UnitsInStock > p.ReorderLevel * 3 THEN 'Overstocked'
        ELSE 'Normal Stock'
    END AS StockStatus,
    CASE
        WHEN AVG(fpp.QuantitySold) > 0 THEN
            ROUND((p.UnitsInStock / NULLIF(AVG(fpp.QuantitySold), 0))::NUMERIC, 1)
        ELSE NULL
    END AS DaysOfStockRemaining
FROM DimProduct_DataMart p
JOIN DimCategory_DataMart c ON p.CategoryID = c.CategoryID
LEFT JOIN FactProductPerformance fpp ON p.ProductID = fpp.ProductID
GROUP BY
    p.ProductID,
    p.ProductName,
    c.CategoryName,
    p.UnitsInStock,
    p.UnitsOnOrder,
    p.ReorderLevel,
    p.Discontinued
ORDER BY
    CASE
        WHEN p.UnitsInStock <= p.ReorderLevel AND p.Discontinued = FALSE THEN 1
        WHEN p.UnitsInStock = 0 AND p.Discontinued = FALSE THEN 2
        ELSE 3
    END,
    TotalSold DESC;

-- =====================================================
-- QUERY 6: Product Profitability Analysis
-- =====================================================
-- Purpose: Detailed profitability metrics by product

WITH product_metrics AS (
    SELECT
        p.ProductID,
        p.ProductName,
        c.CategoryName,
        p.UnitPrice,
        SUM(fpp.QuantitySold) AS TotalQuantitySold,
        SUM(fpp.TotalRevenue) AS TotalRevenue,
        SUM(fpp.TotalCost) AS TotalCost,
        SUM(fpp.GrossProfit) AS GrossProfit,
        AVG(fpp.Discount) AS AvgDiscount
    FROM FactProductPerformance fpp
    JOIN DimProduct_DataMart p ON fpp.ProductID = p.ProductID
    JOIN DimCategory_DataMart c ON fpp.CategoryID = c.CategoryID
    GROUP BY
        p.ProductID,
        p.ProductName,
        c.CategoryName,
        p.UnitPrice
)
SELECT
    ProductName,
    CategoryName,
    ROUND(UnitPrice::NUMERIC, 2) AS UnitPrice,
    TotalQuantitySold,
    ROUND(TotalRevenue::NUMERIC, 2) AS TotalRevenue,
    ROUND(TotalCost::NUMERIC, 2) AS TotalCost,
    ROUND(GrossProfit::NUMERIC, 2) AS GrossProfit,
    ROUND((GrossProfit / NULLIF(TotalRevenue, 0) * 100)::NUMERIC, 2) AS GrossProfitMarginPct,
    ROUND((TotalRevenue / NULLIF(TotalQuantitySold, 0))::NUMERIC, 2) AS AvgRevenuePerUnit,
    ROUND(AvgDiscount::NUMERIC, 4) AS AvgDiscountRate,
    CASE
        WHEN (GrossProfit / NULLIF(TotalRevenue, 0) * 100) >= 50 THEN 'High Margin'
        WHEN (GrossProfit / NULLIF(TotalRevenue, 0) * 100) >= 30 THEN 'Medium Margin'
        ELSE 'Low Margin'
    END AS ProfitabilityCategory
FROM product_metrics
ORDER BY GrossProfit DESC;

-- =====================================================
-- QUERY 7: Product Sales Velocity and Growth
-- =====================================================
-- Purpose: Analyze sales velocity and growth trends

WITH monthly_sales AS (
    SELECT
        p.ProductID,
        p.ProductName,
        c.CategoryName,
        EXTRACT(YEAR FROM fpp.OrderDate) AS Year,
        EXTRACT(MONTH FROM fpp.OrderDate) AS Month,
        SUM(fpp.QuantitySold) AS MonthlySales,
        SUM(fpp.TotalRevenue) AS MonthlyRevenue
    FROM FactProductPerformance fpp
    JOIN DimProduct_DataMart p ON fpp.ProductID = p.ProductID
    JOIN DimCategory_DataMart c ON fpp.CategoryID = c.CategoryID
    GROUP BY
        p.ProductID,
        p.ProductName,
        c.CategoryName,
        Year,
        Month
)
SELECT
    ProductName,
    CategoryName,
    Year,
    Month,
    MonthlySales,
    ROUND(MonthlyRevenue::NUMERIC, 2) AS MonthlyRevenue,
    LAG(MonthlySales) OVER (PARTITION BY ProductID ORDER BY Year, Month) AS PreviousMonthSales,
    ROUND(
        ((MonthlySales - LAG(MonthlySales) OVER (PARTITION BY ProductID ORDER BY Year, Month))::NUMERIC /
        NULLIF(LAG(MonthlySales) OVER (PARTITION BY ProductID ORDER BY Year, Month), 0) * 100),
        2
    ) AS MonthOverMonthGrowthPct,
    AVG(MonthlySales) OVER (PARTITION BY ProductID ORDER BY Year, Month ROWS BETWEEN 2 PRECEDING AND CURRENT ROW) AS ThreeMonthMovingAvg
FROM monthly_sales
ORDER BY
    ProductName,
    Year,
    Month;