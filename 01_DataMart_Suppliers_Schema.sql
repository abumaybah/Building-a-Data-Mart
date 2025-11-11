-- =====================================================
-- Script: 01_DataMart_Suppliers_Schema.sql
-- Purpose: Create Suppliers Data Mart Schema
-- Author: [Your Name]
-- Date: 2025-11-04
-- Description: Creates dimension and fact tables for
--              the Suppliers data mart to assess supplier
--              performance, cost analysis, and procurement
--              efficiency
-- =====================================================

-- =====================================================
-- STEP 1.1: VERIFY STAGING TABLES
-- =====================================================

-- Check if staging tables exist and contain data
DO $$
BEGIN
    IF NOT EXISTS (SELECT FROM pg_tables WHERE schemaname = 'public' AND tablename = 'staging_suppliers') THEN
        RAISE NOTICE 'Warning: staging_suppliers table does not exist. Please create it first.';
    END IF;

    IF NOT EXISTS (SELECT FROM pg_tables WHERE schemaname = 'public' AND tablename = 'staging_products') THEN
        RAISE NOTICE 'Warning: staging_products table does not exist. Please create it first.';
    END IF;

    IF NOT EXISTS (SELECT FROM pg_tables WHERE schemaname = 'public' AND tablename = 'staging_order_details') THEN
        RAISE NOTICE 'Warning: staging_order_details table does not exist. Please create it first.';
    END IF;
END $$;

-- Display staging table record counts for verification
SELECT
    'staging_suppliers' AS table_name,
    COUNT(*) AS record_count
FROM staging_suppliers
UNION ALL
SELECT
    'staging_products' AS table_name,
    COUNT(*) AS record_count
FROM staging_products
UNION ALL
SELECT
    'staging_order_details' AS table_name,
    COUNT(*) AS record_count
FROM staging_order_details;

-- =====================================================
-- STEP 1.2: CREATE DIMENSION TABLE - DimSupplier
-- =====================================================

-- Drop existing table if it exists (for clean re-run)
DROP TABLE IF EXISTS FactSupplierPurchases CASCADE;
DROP TABLE IF EXISTS DimSupplier_DataMart CASCADE;

-- Create DimSupplier for the Suppliers data mart
-- Note: Using a separate table to avoid conflicts with DWH
CREATE TABLE DimSupplier_DataMart (
    SupplierID INTEGER PRIMARY KEY,
    CompanyName VARCHAR(40) NOT NULL,
    ContactName VARCHAR(30),
    ContactTitle VARCHAR(30),
    Address VARCHAR(60),
    City VARCHAR(15),
    Region VARCHAR(15),
    PostalCode VARCHAR(10),
    Country VARCHAR(15),
    Phone VARCHAR(24),
    Fax VARCHAR(24),
    HomePage TEXT
);

-- Create indexes for better query performance
CREATE INDEX idx_dimsupplier_dm_country ON DimSupplier_DataMart(Country);
CREATE INDEX idx_dimsupplier_dm_city ON DimSupplier_DataMart(City);
CREATE INDEX idx_dimsupplier_dm_companyname ON DimSupplier_DataMart(CompanyName);

COMMENT ON TABLE DimSupplier_DataMart IS 'Supplier dimension table for Suppliers data mart';

-- =====================================================
-- STEP 1.3: CREATE FACT TABLE - FactSupplierPurchases
-- =====================================================

-- Create FactSupplierPurchases for procurement analysis
CREATE TABLE FactSupplierPurchases (
    PurchaseID SERIAL PRIMARY KEY,
    SupplierID INTEGER NOT NULL,
    TotalPurchaseAmount DECIMAL(12,2) NOT NULL,
    PurchaseDate DATE NOT NULL,
    NumberOfProducts INTEGER NOT NULL,
    TotalQuantity INTEGER NOT NULL,
    AverageUnitPrice DECIMAL(10,2),

    -- Foreign key constraint
    CONSTRAINT fk_supplierpurchases_supplier
        FOREIGN KEY (SupplierID)
        REFERENCES DimSupplier_DataMart(SupplierID)
);

-- Create indexes for query optimization
CREATE INDEX idx_factsupplierpurchases_supplierid ON FactSupplierPurchases(SupplierID);
CREATE INDEX idx_factsupplierpurchases_purchasedate ON FactSupplierPurchases(PurchaseDate);
CREATE INDEX idx_factsupplierpurchases_amount ON FactSupplierPurchases(TotalPurchaseAmount);

-- Composite index for common query patterns
CREATE INDEX idx_factsupplierpurchases_supplier_date
    ON FactSupplierPurchases(SupplierID, PurchaseDate);

COMMENT ON TABLE FactSupplierPurchases IS 'Fact table containing aggregated supplier purchase data for procurement analysis';
COMMENT ON COLUMN FactSupplierPurchases.TotalPurchaseAmount IS 'Total amount spent on purchases from this supplier';
COMMENT ON COLUMN FactSupplierPurchases.NumberOfProducts IS 'Number of distinct products purchased';
COMMENT ON COLUMN FactSupplierPurchases.TotalQuantity IS 'Total quantity of items purchased';

-- =====================================================
-- SCHEMA VERIFICATION
-- =====================================================

-- Verify tables were created successfully
SELECT
    'Schema Creation Summary' AS summary,
    (SELECT COUNT(*) FROM information_schema.tables
     WHERE table_name = 'dimsupplier_datamart') AS supplier_dimension_created,
    (SELECT COUNT(*) FROM information_schema.tables
     WHERE table_name = 'factsupplierpurchases') AS supplier_fact_created;