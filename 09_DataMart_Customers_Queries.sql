-- =====================================================
-- Script: 09_DataMart_Customers_Queries.sql
-- Purpose: Business Intelligence Queries for Customers
-- Author: [Your Name]
-- Date: 2025-11-04
-- Description: Complex BI queries for customer behavior,
--              segmentation, lifetime value, and retention
-- =====================================================

-- =====================================================
-- QUERY 1: Customer Lifetime Value Analysis
-- =====================================================
-- Purpose: Calculate comprehensive customer lifetime value

SELECT
    c.CustomerID,
    c.CompanyName,
    c.CustomerSegment,
    c.Country,
    c.City,
    COUNT(fct.TransactionID) AS TotalOrders,
    SUM(fct.NumberOfItems) AS TotalItemsPurchased,
    ROUND(SUM(fct.TotalOrderValue)::NUMERIC, 2) AS LifetimeValue,
    ROUND(AVG(fct.TotalOrderValue)::NUMERIC, 2) AS AvgOrderValue,
    ROUND(SUM(fct.TotalDiscount)::NUMERIC, 2) AS TotalDiscountsReceived,
    ROUND(AVG(fct.DaysSinceLastOrder)::NUMERIC, 1) AS AvgDaysBetweenOrders,
    c.FirstOrderDate,
    c.LastOrderDate,
    (c.LastOrderDate - c.FirstOrderDate) AS CustomerLifespanDays,
    ROUND(
        SUM(fct.TotalOrderValue) / NULLIF((c.LastOrderDate - c.FirstOrderDate + 1), 0),
        2
    ) AS AvgDailyValue,
    RANK() OVER (ORDER BY SUM(fct.TotalOrderValue) DESC) AS ValueRank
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
ORDER BY LifetimeValue DESC;

-- =====================================================
-- QUERY 2: Customer Segmentation Analysis
-- =====================================================
-- Purpose: Analyze customer behavior by segment

SELECT
    c.CustomerSegment,
    COUNT(DISTINCT c.CustomerID) AS NumberOfCustomers,
    COUNT(fct.TransactionID) AS TotalTransactions,
    ROUND(SUM(fct.TotalOrderValue)::NUMERIC, 2) AS TotalRevenue,
    ROUND(AVG(fct.TotalOrderValue)::NUMERIC, 2) AS AvgOrderValue,
    ROUND(AVG(COUNT(fct.TransactionID)) OVER (PARTITION BY c.CustomerSegment), 2) AS AvgOrdersPerCustomer,
    ROUND(
        SUM(fct.TotalOrderValue) / NULLIF(COUNT(DISTINCT c.CustomerID), 0),
        2
    ) AS AvgCustomerLifetimeValue,
    ROUND(AVG(fct.DaysSinceLastOrder)::NUMERIC, 1) AS AvgDaysBetweenOrders,
    ROUND(AVG(fct.NumberOfItems)::NUMERIC, 2) AS AvgItemsPerOrder
FROM DimCustomer_DataMart c
LEFT JOIN FactCustomerTransactions fct ON c.CustomerID = fct.CustomerID
GROUP BY c.CustomerSegment
ORDER BY TotalRevenue DESC;

-- =====================================================
-- QUERY 3: Customer Retention and Churn Analysis
-- =====================================================
-- Purpose: Identify customer retention patterns and at-risk customers

WITH customer_activity AS (
    SELECT
        c.CustomerID,
        c.CompanyName,
        c.CustomerSegment,
        c.Country,
        c.LastOrderDate,
        COUNT(fct.TransactionID) AS TotalOrders,
        SUM(fct.TotalOrderValue) AS LifetimeValue,
        AVG(fct.DaysSinceLastOrder) AS AvgDaysBetweenOrders,
        MAX(fct.OrderDate) AS MostRecentOrderDate,
        (CURRENT_DATE - MAX(fct.OrderDate)) AS DaysSinceLastPurchase
    FROM DimCustomer_DataMart c
    JOIN FactCustomerTransactions fct ON c.CustomerID = fct.CustomerID
    GROUP BY
        c.CustomerID,
        c.CompanyName,
        c.CustomerSegment,
        c.Country,
        c.LastOrderDate
)
SELECT
    CustomerID,
    CompanyName,
    CustomerSegment,
    Country,
    TotalOrders,
    ROUND(LifetimeValue::NUMERIC, 2) AS LifetimeValue,
    ROUND(AvgDaysBetweenOrders::NUMERIC, 1) AS AvgDaysBetweenOrders,
    MostRecentOrderDate,
    DaysSinceLastPurchase,
    CASE
        WHEN DaysSinceLastPurchase > AvgDaysBetweenOrders * 3 THEN 'High Churn Risk'
        WHEN DaysSinceLastPurchase > AvgDaysBetweenOrders * 2 THEN 'Medium Churn Risk'
        WHEN DaysSinceLastPurchase > AvgDaysBetweenOrders * 1.5 THEN 'Low Churn Risk'
        ELSE 'Active'
    END AS ChurnRiskLevel,
    CASE
        WHEN TotalOrders >= 5
         AND DaysSinceLastPurchase <= AvgDaysBetweenOrders * 1.5 THEN TRUE
        ELSE FALSE
    END AS IsLoyalCustomer
FROM customer_activity
ORDER BY
    CASE
        WHEN DaysSinceLastPurchase > AvgDaysBetweenOrders * 3 THEN 1
        WHEN DaysSinceLastPurchase > AvgDaysBetweenOrders * 2 THEN 2
        ELSE 3
    END,
    LifetimeValue DESC;

-- =====================================================
-- QUERY 4: Geographic Customer Distribution
-- =====================================================
-- Purpose: Analyze customer distribution and value by geography

SELECT
    c.Country,
    c.City,
    COUNT(DISTINCT c.CustomerID) AS NumberOfCustomers,
    COUNT(fct.TransactionID) AS TotalTransactions,
    ROUND(SUM(fct.TotalOrderValue)::NUMERIC, 2) AS TotalRevenue,
    ROUND(AVG(fct.TotalOrderValue)::NUMERIC, 2) AS AvgOrderValue,
    ROUND(
        SUM(fct.TotalOrderValue) / NULLIF(COUNT(DISTINCT c.CustomerID), 0),
        2
    ) AS AvgRevenuePerCustomer,
    COUNT(CASE WHEN c.CustomerSegment = 'VIP' THEN 1 END) AS VIPCustomers,
    COUNT(CASE WHEN c.CustomerSegment = 'Regular' THEN 1 END) AS RegularCustomers
FROM DimCustomer_DataMart c
LEFT JOIN FactCustomerTransactions fct ON c.CustomerID = fct.CustomerID
GROUP BY
    c.Country,
    c.City
ORDER BY TotalRevenue DESC;

-- =====================================================
-- QUERY 5: Customer Purchase Patterns
-- =====================================================
-- Purpose: Analyze purchase patterns and frequency

WITH monthly_purchases AS (
    SELECT
        c.CustomerID,
        c.CompanyName,
        c.CustomerSegment,
        EXTRACT(YEAR FROM fct.OrderDate) AS Year,
        EXTRACT(MONTH FROM fct.OrderDate) AS Month,
        COUNT(fct.TransactionID) AS MonthlyOrders,
        SUM(fct.TotalOrderValue) AS MonthlySpend
    FROM DimCustomer_DataMart c
    JOIN FactCustomerTransactions fct ON c.CustomerID = fct.CustomerID
    GROUP BY
        c.CustomerID,
        c.CompanyName,
        c.CustomerSegment,
        Year,
        Month
)
SELECT
    CustomerID,
    CompanyName,
    CustomerSegment,
    COUNT(DISTINCT (Year || '-' || Month)) AS ActiveMonths,
    SUM(MonthlyOrders) AS TotalOrders,
    ROUND(AVG(MonthlyOrders)::NUMERIC, 2) AS AvgOrdersPerMonth,
    ROUND(SUM(MonthlySpend)::NUMERIC, 2) AS TotalSpend,
    ROUND(AVG(MonthlySpend)::NUMERIC, 2) AS AvgMonthlySpend,
    ROUND(STDDEV(MonthlySpend)::NUMERIC, 2) AS SpendVolatility
FROM monthly_purchases
GROUP BY
    CustomerID,
    CompanyName,
    CustomerSegment
HAVING COUNT(DISTINCT (Year || '-' || Month)) >= 3
ORDER BY TotalSpend DESC;

-- =====================================================
-- QUERY 6: First-Time vs Repeat Customer Analysis
-- =====================================================
-- Purpose: Compare first-time and repeat customer behavior

SELECT
    CASE WHEN fct.IsFirstOrder = TRUE THEN 'First Order' ELSE 'Repeat Order' END AS OrderType,
    COUNT(fct.TransactionID) AS NumberOfOrders,
    COUNT(DISTINCT fct.CustomerID) AS UniqueCustomers,
    ROUND(SUM(fct.TotalOrderValue)::NUMERIC, 2) AS TotalRevenue,
    ROUND(AVG(fct.TotalOrderValue)::NUMERIC, 2) AS AvgOrderValue,
    ROUND(AVG(fct.NumberOfItems)::NUMERIC, 2) AS AvgItemsPerOrder,
    ROUND(AVG(fct.TotalDiscount)::NUMERIC, 2) AS AvgDiscount,
    ROUND(
        SUM(fct.TotalOrderValue) / NULLIF(SUM(SUM(fct.TotalOrderValue)) OVER (), 0) * 100,
        2
    ) AS RevenuePercentage
FROM FactCustomerTransactions fct
GROUP BY fct.IsFirstOrder
ORDER BY OrderType;

-- =====================================================
-- QUERY 7: Customer Cohort Analysis
-- =====================================================
-- Purpose: Analyze customer cohorts based on first purchase date

WITH customer_cohorts AS (
    SELECT
        c.CustomerID,
        c.CompanyName,
        DATE_TRUNC('month', c.FirstOrderDate) AS CohortMonth,
        fct.OrderDate,
        fct.TotalOrderValue,
        EXTRACT(YEAR FROM AGE(fct.OrderDate, c.FirstOrderDate)) * 12 +
        EXTRACT(MONTH FROM AGE(fct.OrderDate, c.FirstOrderDate)) AS MonthsSinceFirstOrder
    FROM DimCustomer_DataMart c
    JOIN FactCustomerTransactions fct ON c.CustomerID = fct.CustomerID
)
SELECT
    TO_CHAR(CohortMonth, 'YYYY-MM') AS CohortMonth,
    COUNT(DISTINCT CustomerID) AS CohortSize,
    COUNT(DISTINCT CASE WHEN MonthsSinceFirstOrder = 0 THEN CustomerID END) AS Month0,
    COUNT(DISTINCT CASE WHEN MonthsSinceFirstOrder = 1 THEN CustomerID END) AS Month1,
    COUNT(DISTINCT CASE WHEN MonthsSinceFirstOrder = 2 THEN CustomerID END) AS Month2,
    COUNT(DISTINCT CASE WHEN MonthsSinceFirstOrder = 3 THEN CustomerID END) AS Month3,
    ROUND(SUM(TotalOrderValue)::NUMERIC, 2) AS TotalCohortRevenue,
    ROUND(AVG(TotalOrderValue)::NUMERIC, 2) AS AvgOrderValue
FROM customer_cohorts
GROUP BY CohortMonth
ORDER BY CohortMonth;

-- =====================================================
-- QUERY 8: High-Value Customer Identification
-- =====================================================
-- Purpose: Identify and profile high-value customers with growth potential

WITH customer_metrics AS (
    SELECT
        c.CustomerID,
        c.CompanyName,
        c.CustomerSegment,
        c.Country,
        COUNT(fct.TransactionID) AS TotalOrders,
        SUM(fct.TotalOrderValue) AS LifetimeValue,
        AVG(fct.TotalOrderValue) AS AvgOrderValue,
        MAX(fct.OrderDate) AS LastOrderDate,
        (CURRENT_DATE - MAX(fct.OrderDate)) AS DaysSinceLastOrder,
        SUM(fct.TotalOrderValue) / NULLIF((MAX(fct.OrderDate) - MIN(fct.OrderDate) + 1), 0) AS DailyValue
    FROM DimCustomer_DataMart c
    JOIN FactCustomerTransactions fct ON c.CustomerID = fct.CustomerID
    GROUP BY
        c.CustomerID,
        c.CompanyName,
        c.CustomerSegment,
        c.Country
)
SELECT
    CompanyName,
    CustomerSegment,
    Country,
    TotalOrders,
    ROUND(LifetimeValue::NUMERIC, 2) AS LifetimeValue,
    ROUND(AvgOrderValue::NUMERIC, 2) AS AvgOrderValue,
    ROUND(DailyValue::NUMERIC, 2) AS DailySpendingRate,
    LastOrderDate,
    DaysSinceLastOrder,
    CASE
        WHEN LifetimeValue >= 50000 AND TotalOrders >= 20 THEN 'Platinum'
        WHEN LifetimeValue >= 25000 AND TotalOrders >= 10 THEN 'Gold'
        WHEN LifetimeValue >= 10000 AND TotalOrders >= 5 THEN 'Silver'
        ELSE 'Bronze'
    END AS ValueTier,
    CASE
        WHEN DaysSinceLastOrder <= 30 THEN 'Recently Active'
        WHEN DaysSinceLastOrder <= 90 THEN 'Moderately Active'
        ELSE 'At Risk'
    END AS ActivityStatus
FROM customer_metrics
WHERE LifetimeValue >= 5000
ORDER BY LifetimeValue DESC;