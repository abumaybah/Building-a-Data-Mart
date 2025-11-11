-- =====================================================
-- Script: 07_DataMart_Customers_Schema.sql
-- Purpose: Create Customers Data Mart Schema
-- Author: [Your Name]
-- Date: 2025-11-04
-- Description: Creates dimension and fact tables for
--              the Customers data mart to analyze customer
--              behavior, segmentation, and lifetime value
-- =====================================================

-- =====================================================
-- STEP 3.1: VERIFY STAGING TABLES
-- =====================================================

DO $$
BEGIN
    IF NOT EXISTS (SELECT FROM pg_tables WHERE schemaname = 'public' AND tablename = 'staging_customers') THEN
        RAISE NOTICE 'Warning: staging_customers table does not exist.';
    END IF;

    IF NOT EXISTS (SELECT FROM pg_tables WHERE schemaname = 'public' AND tablename = 'staging_orders') THEN
        RAISE NOTICE 'Warning: staging_orders table does not exist.';
    END IF;

    IF NOT EXISTS (SELECT FROM pg_tables WHERE schemaname = 'public' AND tablename = 'staging_order_details') THEN
        RAISE NOTICE 'Warning: staging_order_details table does not exist.';
    END IF;
END $$;

-- =====================================================
-- STEP 3.2: CREATE DIMENSION TABLES
-- =====================================================

-- Drop existing tables if they exist
DROP TABLE IF EXISTS FactCustomerTransactions CASCADE;
DROP TABLE IF EXISTS DimCustomer_DataMart CASCADE;

-- Create DimCustomer for the Customers data mart
CREATE TABLE DimCustomer_DataMart (
    CustomerID VARCHAR(5) PRIMARY KEY,
    CompanyName VARCHAR(40) NOT NULL,
    ContactName VARCHAR(30),
    ContactTitle VARCHAR(30),
    Address VARCHAR(60),
    City VARCHAR(15),
    Region VARCHAR(15),
    PostalCode VARCHAR(10),
    Country VARCHAR(15),
    Phone VARCHAR(24),
    CustomerSegment VARCHAR(20),
    FirstOrderDate DATE,
    LastOrderDate DATE
);

-- Create indexes for performance
CREATE INDEX idx_dimcustomer_dm_country ON DimCustomer_DataMart(Country);
CREATE INDEX idx_dimcustomer_dm_city ON DimCustomer_DataMart(City);
CREATE INDEX idx_dimcustomer_dm_region ON DimCustomer_DataMart(Region);
CREATE INDEX idx_dimcustomer_dm_segment ON DimCustomer_DataMart(CustomerSegment);
CREATE INDEX idx_dimcustomer_dm_companyname ON DimCustomer_DataMart(CompanyName);

COMMENT ON TABLE DimCustomer_DataMart IS 'Customer dimension for Customers data mart with segmentation';
COMMENT ON COLUMN DimCustomer_DataMart.CustomerSegment IS 'Customer segmentation: VIP, Regular, Occasional, or Inactive';

-- =====================================================
-- STEP 3.3: CREATE FACT TABLE - FactCustomerTransactions
-- =====================================================

-- Create fact table for customer transaction analysis
CREATE TABLE FactCustomerTransactions (
    TransactionID SERIAL PRIMARY KEY,
    CustomerID VARCHAR(5) NOT NULL,
    OrderDate DATE NOT NULL,
    OrderID INTEGER NOT NULL,
    NumberOfItems INTEGER NOT NULL,
    TotalOrderValue DECIMAL(12,2) NOT NULL,
    TotalDiscount DECIMAL(12,2) NOT NULL DEFAULT 0,
    ShippingCost DECIMAL(10,2),
    DaysSinceLastOrder INTEGER,
    IsFirstOrder BOOLEAN DEFAULT FALSE,

    -- Foreign key constraint
    CONSTRAINT fk_customertrans_customer
        FOREIGN KEY (CustomerID)
        REFERENCES DimCustomer_DataMart(CustomerID)
);

-- Create indexes for query optimization
CREATE INDEX idx_factcustomertrans_customerid ON FactCustomerTransactions(CustomerID);
CREATE INDEX idx_factcustomertrans_orderdate ON FactCustomerTransactions(OrderDate);
CREATE INDEX idx_factcustomertrans_ordervalue ON FactCustomerTransactions(TotalOrderValue);
CREATE INDEX idx_factcustomertrans_orderid ON FactCustomerTransactions(OrderID);

-- Composite indexes for common query patterns
CREATE INDEX idx_factcustomertrans_customer_date
    ON FactCustomerTransactions(CustomerID, OrderDate);

COMMENT ON TABLE FactCustomerTransactions IS 'Fact table containing customer transaction data for behavior and value analysis';
COMMENT ON COLUMN FactCustomerTransactions.TotalOrderValue IS 'Total order value after discounts';
COMMENT ON COLUMN FactCustomerTransactions.DaysSinceLastOrder IS 'Number of days since customers previous order';

-- =====================================================
-- SCHEMA VERIFICATION
-- =====================================================

SELECT
    'Customers Data Mart Schema Creation' AS summary,
    (SELECT COUNT(*) FROM information_schema.tables
     WHERE table_name = 'dimcustomer_datamart') AS customer_dim_created,
    (SELECT COUNT(*) FROM information_schema.tables
     WHERE table_name = 'factcustomertransactions') AS customer_fact_created;