-- =====================================================
-- Script: 04_DataMart_Products_Schema.sql
-- Purpose: Create Products Data Mart Schema
-- Author: [Your Name]
-- Date: 2025-11-04
-- Description: Creates dimension and fact tables for
--              the Products data mart to analyze product
--              performance, inventory, and profitability
-- =====================================================

-- =====================================================
-- STEP 2.1: VERIFY STAGING TABLES
-- =====================================================

-- Check if required staging tables exist
DO $$
BEGIN
    IF NOT EXISTS (SELECT FROM pg_tables WHERE schemaname = 'public' AND tablename = 'staging_products') THEN
        RAISE NOTICE 'Warning: staging_products table does not exist.';
    END IF;

    IF NOT EXISTS (SELECT FROM pg_tables WHERE schemaname = 'public' AND tablename = 'staging_order_details') THEN
        RAISE NOTICE 'Warning: staging_order_details table does not exist.';
    END IF;

    IF NOT EXISTS (SELECT FROM pg_tables WHERE schemaname = 'public' AND tablename = 'staging_categories') THEN
        RAISE NOTICE 'Warning: staging_categories table does not exist.';
    END IF;
END $$;

-- =====================================================
-- STEP 2.2: CREATE DIMENSION TABLES
-- =====================================================

-- Drop existing tables if they exist
DROP TABLE IF EXISTS FactProductPerformance CASCADE;
DROP TABLE IF EXISTS DimProduct_DataMart CASCADE;
DROP TABLE IF EXISTS DimCategory_DataMart CASCADE;

-- Create DimCategory for the Products data mart
CREATE TABLE DimCategory_DataMart (
    CategoryID INTEGER PRIMARY KEY,
    CategoryName VARCHAR(15) NOT NULL,
    Description TEXT
);

-- Create DimProduct for the Products data mart
CREATE TABLE DimProduct_DataMart (
    ProductID INTEGER PRIMARY KEY,
    ProductName VARCHAR(40) NOT NULL,
    CategoryID INTEGER,
    SupplierID INTEGER,
    QuantityPerUnit VARCHAR(20),
    UnitPrice DECIMAL(10,2),
    UnitsInStock SMALLINT,
    UnitsOnOrder SMALLINT,
    ReorderLevel SMALLINT,
    Discontinued BOOLEAN NOT NULL DEFAULT FALSE,

    CONSTRAINT fk_product_dm_category
        FOREIGN KEY (CategoryID)
        REFERENCES DimCategory_DataMart(CategoryID)
);

-- Create indexes for performance
CREATE INDEX idx_dimproduct_dm_categoryid ON DimProduct_DataMart(CategoryID);
CREATE INDEX idx_dimproduct_dm_supplierid ON DimProduct_DataMart(SupplierID);
CREATE INDEX idx_dimproduct_dm_discontinued ON DimProduct_DataMart(Discontinued);
CREATE INDEX idx_dimproduct_dm_productname ON DimProduct_DataMart(ProductName);

CREATE INDEX idx_dimcategory_dm_categoryname ON DimCategory_DataMart(CategoryName);

COMMENT ON TABLE DimCategory_DataMart IS 'Category dimension for Products data mart';
COMMENT ON TABLE DimProduct_DataMart IS 'Product dimension for Products data mart';

-- =====================================================
-- STEP 2.3: CREATE FACT TABLE - FactProductPerformance
-- =====================================================

-- Create fact table for product sales and performance metrics
CREATE TABLE FactProductPerformance (
    PerformanceID SERIAL PRIMARY KEY,
    ProductID INTEGER NOT NULL,
    CategoryID INTEGER NOT NULL,
    OrderDate DATE NOT NULL,
    QuantitySold INTEGER NOT NULL,
    UnitPrice DECIMAL(10,2) NOT NULL,
    Discount REAL NOT NULL DEFAULT 0,
    TotalRevenue DECIMAL(12,2) NOT NULL,
    TotalCost DECIMAL(12,2),
    GrossProfit DECIMAL(12,2),
    NumberOfOrders INTEGER NOT NULL DEFAULT 1,

    -- Foreign key constraints
    CONSTRAINT fk_productperf_product
        FOREIGN KEY (ProductID)
        REFERENCES DimProduct_DataMart(ProductID),
    CONSTRAINT fk_productperf_category
        FOREIGN KEY (CategoryID)
        REFERENCES DimCategory_DataMart(CategoryID)
);

-- Create indexes for query optimization
CREATE INDEX idx_factproductperf_productid ON FactProductPerformance(ProductID);
CREATE INDEX idx_factproductperf_categoryid ON FactProductPerformance(CategoryID);
CREATE INDEX idx_factproductperf_orderdate ON FactProductPerformance(OrderDate);
CREATE INDEX idx_factproductperf_revenue ON FactProductPerformance(TotalRevenue);

-- Composite indexes for common query patterns
CREATE INDEX idx_factproductperf_product_date
    ON FactProductPerformance(ProductID, OrderDate);
CREATE INDEX idx_factproductperf_category_date
    ON FactProductPerformance(CategoryID, OrderDate);

COMMENT ON TABLE FactProductPerformance IS 'Fact table containing product sales performance and profitability metrics';
COMMENT ON COLUMN FactProductPerformance.TotalRevenue IS 'Revenue after discounts: (Quantity * UnitPrice * (1 - Discount))';
COMMENT ON COLUMN FactProductPerformance.GrossProfit IS 'Gross profit calculated as TotalRevenue - TotalCost';

-- =====================================================
-- SCHEMA VERIFICATION
-- =====================================================

SELECT
    'Products Data Mart Schema Creation' AS summary,
    (SELECT COUNT(*) FROM information_schema.tables
     WHERE table_name = 'dimcategory_datamart') AS category_dim_created,
    (SELECT COUNT(*) FROM information_schema.tables
     WHERE table_name = 'dimproduct_datamart') AS product_dim_created,
    (SELECT COUNT(*) FROM information_schema.tables
     WHERE table_name = 'factproductperformance') AS product_fact_created;