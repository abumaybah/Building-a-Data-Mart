-- =====================================================
-- Script: 03_DataMart_Suppliers_Queries.sql
-- Purpose: Business Intelligence Queries for Suppliers
-- Author: [Your Name]
-- Date: 2025-11-04
-- Description: Complex BI queries for supplier performance,
--              cost analysis, and procurement efficiency
-- =====================================================

-- =====================================================
-- QUERY 1: Supplier Performance Report
-- =====================================================
-- Purpose: Assess supplier performance by analyzing order
-- volumes, total expenditures, and average purchase sizes

SELECT
    s.CompanyName,
    s.Country,
    s.City,
    s.ContactName,
    COUNT(fsp.PurchaseID) AS TotalOrders,
    SUM(fsp.NumberOfProducts) AS TotalProductTypes,
    SUM(fsp.TotalQuantity) AS TotalItemsPurchased,
    ROUND(SUM(fsp.TotalPurchaseAmount)::NUMERIC, 2) AS TotalPurchaseValue,
    ROUND(AVG(fsp.TotalPurchaseAmount)::NUMERIC, 2) AS AveragePurchaseValue,
    ROUND(AVG(fsp.NumberOfProducts)::NUMERIC, 2) AS AverageProductsPerOrder,
    ROUND(AVG(fsp.AverageUnitPrice)::NUMERIC, 2) AS AverageUnitPrice
FROM FactSupplierPurchases fsp
JOIN DimSupplier_DataMart s ON fsp.SupplierID = s.SupplierID
GROUP BY
    s.SupplierID,
    s.CompanyName,
    s.Country,
    s.City,
    s.ContactName
ORDER BY
    TotalOrders DESC,
    TotalPurchaseValue DESC;

-- =====================================================
-- QUERY 2: Supplier Spending Analysis
-- =====================================================
-- Purpose: Analyze total spending per supplier over time
-- to identify cost reduction and negotiation opportunities

SELECT
    s.CompanyName,
    s.Country,
    EXTRACT(YEAR FROM fsp.PurchaseDate) AS Year,
    EXTRACT(MONTH FROM fsp.PurchaseDate) AS Month,
    TO_CHAR(fsp.PurchaseDate, 'Month') AS MonthName,
    COUNT(fsp.PurchaseID) AS NumberOfPurchases,
    SUM(fsp.TotalQuantity) AS TotalQuantity,
    ROUND(SUM(fsp.TotalPurchaseAmount)::NUMERIC, 2) AS TotalSpend,
    ROUND(AVG(fsp.TotalPurchaseAmount)::NUMERIC, 2) AS AveragePurchaseSize
FROM FactSupplierPurchases fsp
JOIN DimSupplier_DataMart s ON fsp.SupplierID = s.SupplierID
GROUP BY
    s.CompanyName,
    s.Country,
    Year,
    Month,
    MonthName
ORDER BY
    Year DESC,
    Month DESC,
    TotalSpend DESC;

-- =====================================================
-- QUERY 3: Product Cost Breakdown by Supplier
-- =====================================================
-- Purpose: Break down costs associated with products
-- purchased from each supplier for cost control

SELECT
    s.CompanyName AS Supplier,
    s.Country AS SupplierCountry,
    p.ProductName,
    cat.CategoryName,
    COUNT(DISTINCT od.OrderID) AS NumberOfOrders,
    ROUND(AVG(od.UnitPrice)::NUMERIC, 2) AS AverageUnitPrice,
    SUM(od.Quantity) AS TotalQuantityPurchased,
    ROUND(SUM(od.UnitPrice * od.Quantity * (1 - od.Discount))::NUMERIC, 2) AS TotalSpend,
    ROUND(AVG(od.Discount)::NUMERIC, 4) AS AverageDiscount
FROM staging_order_details od
JOIN staging_products p ON od.ProductID = p.ProductID
JOIN DimSupplier_DataMart s ON p.SupplierID = s.SupplierID
LEFT JOIN staging_categories cat ON p.CategoryID = cat.CategoryID
GROUP BY
    s.CompanyName,
    s.Country,
    p.ProductName,
    cat.CategoryName
ORDER BY
    s.CompanyName,
    TotalSpend DESC;

-- =====================================================
-- QUERY 4: Supplier Reliability Evaluation
-- =====================================================
-- Purpose: Calculate total transactions and aggregate
-- purchase amounts as a proxy for supplier reliability

SELECT
    s.CompanyName,
    s.Country,
    s.ContactName,
    s.Phone,
    COUNT(fsp.PurchaseID) AS TotalTransactions,
    COUNT(DISTINCT EXTRACT(YEAR FROM fsp.PurchaseDate) || '-' ||
          EXTRACT(MONTH FROM fsp.PurchaseDate)) AS MonthsActive,
    MIN(fsp.PurchaseDate) AS FirstPurchaseDate,
    MAX(fsp.PurchaseDate) AS LastPurchaseDate,
    ROUND(SUM(fsp.TotalPurchaseAmount)::NUMERIC, 2) AS TotalSpent,
    ROUND(AVG(fsp.TotalPurchaseAmount)::NUMERIC, 2) AS AveragePurchaseAmount,
    SUM(fsp.TotalQuantity) AS TotalItemsPurchased,
    -- Reliability score based on consistency and volume
    ROUND(
        (COUNT(fsp.PurchaseID)::NUMERIC * 0.5 +
         SUM(fsp.TotalPurchaseAmount) / 1000 * 0.5),
        2
    ) AS ReliabilityScore
FROM FactSupplierPurchases fsp
JOIN DimSupplier_DataMart s ON fsp.SupplierID = s.SupplierID
GROUP BY
    s.SupplierID,
    s.CompanyName,
    s.Country,
    s.ContactName,
    s.Phone
ORDER BY
    TotalTransactions DESC,
    TotalSpent DESC;

-- =====================================================
-- QUERY 5: Top Products by Total Purchases per Supplier
-- =====================================================
-- Purpose: Identify top products by purchases for each
-- supplier to highlight procurement focus areas

WITH ranked_products AS (
    SELECT
        s.CompanyName,
        s.Country,
        p.ProductName,
        cat.CategoryName,
        SUM(od.Quantity) AS TotalQuantity,
        ROUND(SUM(od.UnitPrice * od.Quantity * (1 - od.Discount))::NUMERIC, 2) AS TotalSpend,
        ROW_NUMBER() OVER (PARTITION BY s.SupplierID ORDER BY
            SUM(od.UnitPrice * od.Quantity * (1 - od.Discount)) DESC) AS ProductRank
    FROM staging_order_details od
    JOIN staging_products p ON od.ProductID = p.ProductID
    JOIN DimSupplier_DataMart s ON p.SupplierID = s.SupplierID
    LEFT JOIN staging_categories cat ON p.CategoryID = cat.CategoryID
    GROUP BY
        s.SupplierID,
        s.CompanyName,
        s.Country,
        p.ProductName,
        cat.CategoryName
)
SELECT
    CompanyName AS Supplier,
    Country AS SupplierCountry,
    ProductRank AS Rank,
    ProductName,
    CategoryName,
    TotalQuantity,
    TotalSpend
FROM ranked_products
WHERE ProductRank <= 5
ORDER BY
    CompanyName,
    ProductRank;

-- =====================================================
-- QUERY 6: Supplier Concentration Analysis
-- =====================================================
-- Purpose: Analyze procurement concentration to identify
-- dependency risks

WITH supplier_totals AS (
    SELECT
        s.CompanyName,
        SUM(fsp.TotalPurchaseAmount) AS SupplierTotal
    FROM FactSupplierPurchases fsp
    JOIN DimSupplier_DataMart s ON fsp.SupplierID = s.SupplierID
    GROUP BY s.CompanyName
),
grand_total AS (
    SELECT SUM(TotalPurchaseAmount) AS GrandTotal
    FROM FactSupplierPurchases
)
SELECT
    st.CompanyName,
    ROUND(st.SupplierTotal::NUMERIC, 2) AS TotalSpend,
    ROUND((st.SupplierTotal / gt.GrandTotal * 100)::NUMERIC, 2) AS PercentageOfTotal,
    ROUND(
        SUM(st.SupplierTotal) OVER (ORDER BY st.SupplierTotal DESC) / gt.GrandTotal * 100,
        2
    ) AS CumulativePercentage,
    CASE
        WHEN ROUND((st.SupplierTotal / gt.GrandTotal * 100)::NUMERIC, 2) > 20 THEN 'High Dependency'
        WHEN ROUND((st.SupplierTotal / gt.GrandTotal * 100)::NUMERIC, 2) > 10 THEN 'Medium Dependency'
        ELSE 'Low Dependency'
    END AS DependencyLevel
FROM supplier_totals st, grand_total gt
ORDER BY st.SupplierTotal DESC;

-- =====================================================
-- QUERY 7: Quarterly Supplier Performance Comparison
-- =====================================================
-- Purpose: Compare supplier performance across quarters

SELECT
    s.CompanyName,
    EXTRACT(YEAR FROM fsp.PurchaseDate) AS Year,
    EXTRACT(QUARTER FROM fsp.PurchaseDate) AS Quarter,
    COUNT(fsp.PurchaseID) AS Transactions,
    SUM(fsp.TotalQuantity) AS TotalQuantity,
    ROUND(SUM(fsp.TotalPurchaseAmount)::NUMERIC, 2) AS QuarterlySpend,
    ROUND(AVG(fsp.TotalPurchaseAmount)::NUMERIC, 2) AS AvgTransactionValue,
    -- Quarter over quarter growth
    ROUND(
        (SUM(fsp.TotalPurchaseAmount) -
         LAG(SUM(fsp.TotalPurchaseAmount)) OVER (
             PARTITION BY s.SupplierID
             ORDER BY EXTRACT(YEAR FROM fsp.PurchaseDate),
                      EXTRACT(QUARTER FROM fsp.PurchaseDate)
         )) / NULLIF(
             LAG(SUM(fsp.TotalPurchaseAmount)) OVER (
                 PARTITION BY s.SupplierID
                 ORDER BY EXTRACT(YEAR FROM fsp.PurchaseDate),
                          EXTRACT(QUARTER FROM fsp.PurchaseDate)
             ), 0
         ) * 100,
        2
    ) AS QuarterOverQuarterGrowthPct
FROM FactSupplierPurchases fsp
JOIN DimSupplier_DataMart s ON fsp.SupplierID = s.SupplierID
GROUP BY
    s.SupplierID,
    s.CompanyName,
    Year,
    Quarter
ORDER BY
    s.CompanyName,
    Year,
    Quarter;