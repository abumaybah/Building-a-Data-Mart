# Building Data Marts - Northwind Database

## Project Overview

This project implements comprehensive Data Marts for specific business areas, providing focused analytical capabilities for decision-making. Each data mart is optimized for its domain: Suppliers, Products, Customers, and Sales.

## Author Information

**Replace with your details:**

-   Author: [Your Name]
-   Date: November 04, 2025
-   Course: Building Data Marts

## Project Structure

This implementation consists of 10 SQL scripts:

### Suppliers Data Mart (Scripts 1-3)

1. **01_DataMart_Suppliers_Schema.sql** - Creates dimension and fact tables
2. **02_DataMart_Suppliers_Load.sql** - Loads supplier procurement data
3. **03_DataMart_Suppliers_Queries.sql** - BI queries for supplier analysis

### Products Data Mart (Scripts 4-6)

4. **04_DataMart_Products_Schema.sql** - Creates dimension and fact tables
5. **05_DataMart_Products_Load.sql** - Loads product performance data
6. **06_DataMart_Products_Queries.sql** - BI queries for product analysis

### Customers Data Mart (Scripts 7-9)

7. **07_DataMart_Customers_Schema.sql** - Creates dimension and fact tables
8. **08_DataMart_Customers_Load.sql** - Loads customer transaction data
9. **09_DataMart_Customers_Queries.sql** - BI queries for customer analysis

### Sales Data Mart (Script 10)

10. **10_DataMart_Sales_Queries.sql** - BI queries using existing DWH schema

## Prerequisites

-   PostgreSQL database (version 12 or higher)
-   Completed Data Warehouse from previous lesson
-   All staging tables from DWH lesson must exist
-   Database user with CREATE, INSERT, SELECT permissions

## Data Mart Architectures

### 1. Suppliers Data Mart

**Objective:** Assess supplier performance, cost analysis, and procurement efficiency

**Schema:**

-   **DimSupplier_DataMart** - Supplier information with contact details
-   **FactSupplierPurchases** - Aggregated procurement transactions
    -   Metrics: Total purchase amount, number of products, quantities, average prices

**Key Reports:**

-   Supplier Performance Report
-   Supplier Spending Analysis
-   Product Cost Breakdown by Supplier
-   Supplier Reliability Evaluation
-   Top Products per Supplier
-   Supplier Concentration Analysis
-   Quarterly Performance Comparison

### 2. Products Data Mart

**Objective:** Analyze product performance, inventory, and profitability

**Schema:**

-   **DimCategory_DataMart** - Product category information
-   **DimProduct_DataMart** - Product details with inventory levels
-   **FactProductPerformance** - Daily product sales and profitability
    -   Metrics: Quantity sold, revenue, cost, gross profit, number of orders

**Key Reports:**

-   Product Performance Overview
-   Category Performance Analysis
-   Monthly Product Sales Trends
-   Top and Bottom Performing Products
-   Product Inventory Status Analysis
-   Product Profitability Analysis
-   Sales Velocity and Growth

### 3. Customers Data Mart

**Objective:** Analyze customer behavior, segmentation, and lifetime value

**Schema:**

-   **DimCustomer_DataMart** - Customer information with segmentation
    -   Segments: VIP, Regular, Occasional, Inactive
-   **FactCustomerTransactions** - Order-level customer transactions
    -   Metrics: Order value, discount, shipping cost, days since last order

**Key Reports:**

-   Customer Lifetime Value Analysis
-   Customer Segmentation Analysis
-   Customer Retention and Churn Analysis
-   Geographic Customer Distribution
-   Customer Purchase Patterns
-   First-Time vs Repeat Customer Analysis
-   Customer Cohort Analysis
-   High-Value Customer Identification

### 4. Sales Data Mart

**Objective:** Focus on sales transactions for trend analysis and performance

**Schema:**

-   Reuses existing DWH star schema
-   **FactSales** with all dimension tables from DWH

**Key Reports:**

-   Aggregate Sales by Month and Category
-   Top-Selling Products per Quarter
-   Sales Performance by Employee
-   Customer Sales Overview
-   Monthly Sales Growth Rate
-   Sales by Region and Country
-   Product Category Performance Comparison
-   Seasonal Sales Analysis
-   Discount Impact Analysis
-   Year-over-Year Comparison

## Installation Steps

### Step 1: Verify Prerequisites

Ensure the Data Warehouse from the previous lesson is complete:

```sql
-- Check if staging tables exist
SELECT table_name
FROM information_schema.tables
WHERE table_schema = 'public'
  AND table_name LIKE 'staging_%';

-- Check if DWH tables exist
SELECT table_name
FROM information_schema.tables
WHERE table_schema = 'public'
  AND table_name IN ('FactSales', 'DimDate', 'DimCustomer', 'DimProduct');
```

### Step 2: Execute Scripts in Order

Execute each data mart's scripts in sequence:

```bash
# Suppliers Data Mart
psql -U your_username -d your_database -f 01_DataMart_Suppliers_Schema.sql
psql -U your_username -d your_database -f 02_DataMart_Suppliers_Load.sql
psql -U your_username -d your_database -f 03_DataMart_Suppliers_Queries.sql

# Products Data Mart
psql -U your_username -d your_database -f 04_DataMart_Products_Schema.sql
psql -U your_username -d your_database -f 05_DataMart_Products_Load.sql
psql -U your_username -d your_database -f 06_DataMart_Products_Queries.sql

# Customers Data Mart
psql -U your_username -d your_database -f 07_DataMart_Customers_Schema.sql
psql -U your_username -d your_database -f 08_DataMart_Customers_Load.sql
psql -U your_username -d your_database -f 09_DataMart_Customers_Queries.sql

# Sales Data Mart
psql -U your_username -d your_database -f 10_DataMart_Sales_Queries.sql
```

### Step 3: Verify Each Data Mart

After loading each data mart, verify the data:

```sql
-- Suppliers Data Mart
SELECT COUNT(*) FROM DimSupplier_DataMart;
SELECT COUNT(*) FROM FactSupplierPurchases;

-- Products Data Mart
SELECT COUNT(*) FROM DimProduct_DataMart;
SELECT COUNT(*) FROM FactProductPerformance;

-- Customers Data Mart
SELECT COUNT(*) FROM DimCustomer_DataMart;
SELECT COUNT(*) FROM FactCustomerTransactions;
```

## Key Features

### 1. Suppliers Data Mart Features

✅ Procurement value tracking by supplier
✅ Product cost analysis
✅ Supplier reliability metrics
✅ Concentration risk analysis
✅ Quarterly performance trends

### 2. Products Data Mart Features

✅ Product profitability analysis
✅ Inventory status monitoring
✅ Category performance comparison
✅ Sales velocity tracking
✅ Month-over-month growth analysis

### 3. Customers Data Mart Features

✅ Automatic customer segmentation (VIP/Regular/Occasional/Inactive)
✅ Lifetime value calculation
✅ Churn risk identification
✅ Cohort analysis
✅ First vs repeat customer comparison
✅ Geographic distribution analysis

### 4. Sales Data Mart Features

✅ Multi-dimensional sales analysis
✅ Employee performance tracking
✅ Seasonal pattern identification
✅ Discount impact analysis
✅ Year-over-year comparisons

## Business Value by Data Mart

### Suppliers Data Mart

**Decision Support:**

-   Identify reliable suppliers
-   Negotiate better terms with high-volume suppliers
-   Diversify supplier base to reduce risk
-   Optimize procurement costs

### Products Data Mart

**Decision Support:**

-   Identify products needing reorder
-   Discontinue low-performing products
-   Focus on high-margin items
-   Optimize inventory levels
-   Plan product promotions

### Customers Data Mart

**Decision Support:**

-   Target VIP customers with special offers
-   Re-engage at-risk customers
-   Optimize customer acquisition costs
-   Personalize marketing campaigns
-   Predict customer churn

### Sales Data Mart

**Decision Support:**

-   Set realistic sales targets
-   Allocate resources by region
-   Optimize discount strategies
-   Identify top performers
-   Plan for seasonal demand

## Data Quality and Integrity

Each data mart includes:

-   **Data validation checks** after loading
-   **Referential integrity** verification
-   **Totals reconciliation** with staging tables
-   **Orphan record detection**
-   **Sample data preview** for verification

## Performance Optimization

All data marts include:

-   Primary keys on all tables
-   Foreign key constraints
-   Strategic indexes on frequently queried columns
-   Composite indexes for multi-column queries
-   Table statistics maintenance

## Common Issues and Solutions

### Issue 1: Staging Tables Not Found

**Error:** "relation 'staging_xxx' does not exist"
**Solution:** Complete the DWH lesson first and ensure all staging tables are created and populated.

### Issue 2: Foreign Key Violations

**Error:** "violates foreign key constraint"
**Solution:** Load dimension tables before fact tables. Follow the script order exactly.

### Issue 3: Data Mismatch

**Error:** Totals don't match between staging and data mart
**Solution:** Check for NULL values in join keys. Review the data quality check queries for specific issues.

### Issue 4: Slow Query Performance

**Solution:**

-   Run `ANALYZE` on all tables after loading
-   Verify indexes were created successfully
-   Use `EXPLAIN ANALYZE` to identify bottlenecks

## Customization Guide

### Adjusting Customer Segmentation

Modify the segmentation logic in `08_DataMart_Customers_Load.sql`:

```sql
CASE
    WHEN co.TotalOrders >= 10 AND co.TotalSpent >= 10000 THEN 'VIP'
    WHEN co.TotalOrders >= 5 OR co.TotalSpent >= 5000 THEN 'Regular'
    -- Adjust thresholds as needed
    WHEN co.TotalOrders >= 1 THEN 'Occasional'
    ELSE 'Inactive'
END AS CustomerSegment
```

### Changing Cost Assumptions

Modify the cost calculation in `05_DataMart_Products_Load.sql`:

```sql
-- Change 0.6 (60% cost) to your actual cost ratio
SUM(od.Quantity * od.UnitPrice * 0.6) AS TotalCost
```

### Adding New Metrics

To add custom calculations:

1. Add column to fact table in schema script
2. Calculate value in load script
3. Update query scripts to use new metric

## Validation Queries

Run these to verify successful implementation:

```sql
-- Overall summary of all data marts
SELECT
    'Suppliers' AS data_mart,
    (SELECT COUNT(*) FROM DimSupplier_DataMart) AS dim_records,
    (SELECT COUNT(*) FROM FactSupplierPurchases) AS fact_records
UNION ALL
SELECT
    'Products' AS data_mart,
    (SELECT COUNT(*) FROM DimProduct_DataMart) AS dim_records,
    (SELECT COUNT(*) FROM FactProductPerformance) AS fact_records
UNION ALL
SELECT
    'Customers' AS data_mart,
    (SELECT COUNT(*) FROM DimCustomer_DataMart) AS dim_records,
    (SELECT COUNT(*) FROM FactCustomerTransactions) AS fact_records;

-- Check data freshness
SELECT
    'Suppliers' AS data_mart,
    MAX(PurchaseDate) AS latest_date
FROM FactSupplierPurchases
UNION ALL
SELECT
    'Products' AS data_mart,
    MAX(OrderDate) AS latest_date
FROM FactProductPerformance
UNION ALL
SELECT
    'Customers' AS data_mart,
    MAX(OrderDate) AS latest_date
FROM FactCustomerTransactions;
```

## Maintenance Tasks

### Regular Maintenance

1. **Update statistics:** `ANALYZE table_name;`
2. **Vacuum tables:** `VACUUM ANALYZE table_name;`
3. **Monitor table sizes:** Check disk space usage
4. **Review slow queries:** Use pg_stat_statements
5. **Archive old data:** If implementing data retention policy

### Incremental Loads

For production environments, modify load scripts to:

-   Load only new/changed records
-   Use watermark tables to track last load
-   Implement slowly changing dimensions (SCD Type 2) for history

## Expected Results

### Suppliers Data Mart

-   ~29 suppliers
-   ~800+ purchase records
-   Procurement value: ~$1.3M
-   7 comprehensive BI queries

### Products Data Mart

-   8 product categories
-   77 products
-   ~2,000+ daily performance records
-   Revenue and profit metrics
-   7 comprehensive BI queries

### Customers Data Mart

-   ~91 customers
-   ~830+ transactions
-   Customer segmentation complete
-   Lifetime value calculated
-   8 comprehensive BI queries

### Sales Data Mart

-   Reuses existing FactSales (~2,155 records)
-   All dimensions from DWH
-   10 comprehensive BI queries

## Additional Resources

-   Data Mart Design Patterns
-   Star Schema Best Practices
-   Customer Segmentation Techniques
-   PostgreSQL Performance Tuning
-   BI Query Optimization
