-- Snowflake setup script for the Fintech Risk Analytics Platform.
-- Run once to provision warehouses, databases, schemas, roles, and the source table.
-- Replace <YOUR_S3_BUCKET> and <YOUR_AWS_ROLE_ARN> with your actual values.

-- ── Warehouses ────────────────────────────────────────────────────────────────
CREATE WAREHOUSE IF NOT EXISTS FINTECH_RISK_WH
    WAREHOUSE_SIZE = 'X-SMALL'
    AUTO_SUSPEND   = 120
    AUTO_RESUME    = TRUE
    COMMENT        = 'Analytics warehouse for Fintech Risk platform';

-- ── Databases ─────────────────────────────────────────────────────────────────
CREATE DATABASE IF NOT EXISTS DEV_FINTECH_RISK;
CREATE DATABASE IF NOT EXISTS PROD_FINTECH_RISK;

-- ── Schemas ───────────────────────────────────────────────────────────────────
CREATE SCHEMA IF NOT EXISTS DEV_FINTECH_RISK.RAW;
CREATE SCHEMA IF NOT EXISTS DEV_FINTECH_RISK.STAGING;
CREATE SCHEMA IF NOT EXISTS DEV_FINTECH_RISK.INTERMEDIATE;
CREATE SCHEMA IF NOT EXISTS DEV_FINTECH_RISK.MARTS;

CREATE SCHEMA IF NOT EXISTS PROD_FINTECH_RISK.RAW;
CREATE SCHEMA IF NOT EXISTS PROD_FINTECH_RISK.STAGING;
CREATE SCHEMA IF NOT EXISTS PROD_FINTECH_RISK.INTERMEDIATE;
CREATE SCHEMA IF NOT EXISTS PROD_FINTECH_RISK.MARTS;

-- ── External Stage (S3) ───────────────────────────────────────────────────────
USE DATABASE DEV_FINTECH_RISK;
USE SCHEMA RAW;

CREATE STAGE IF NOT EXISTS s3_transactions_stage
    URL            = 's3://<YOUR_S3_BUCKET>/transactions/'
    CREDENTIALS    = (AWS_ROLE = '<YOUR_AWS_ROLE_ARN>')
    FILE_FORMAT    = (TYPE = 'JSON' STRIP_OUTER_ARRAY = TRUE);

-- ── Source Table ──────────────────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS DEV_FINTECH_RISK.RAW.TRANSACTIONS_STAGING (
    TransactionID             STRING,
    UserID                    STRING,
    MerchantID                STRING,
    DeviceID                  STRING,
    TransactionDate           TIMESTAMP_NTZ,
    TransactionTime           STRING,
    TransactionAmount         FLOAT,
    TransactionType           STRING,
    TransactionStatus         STRING,
    Currency                  STRING,
    PaymentMethod             STRING,
    DeviceType                STRING,
    IP_Address                STRING,
    LocationCoordinates       STRING,
    SuspiciousFlag            BOOLEAN,
    IsFraud                   BOOLEAN,
    ReviewStatus              STRING,
    AnomalyScore              FLOAT,
    TransactionTime_Raw       STRING,
    Age                       INT,
    Gender                    STRING,
    AccountCreationDate       DATE,
    Location                  STRING,
    AccountStatus             STRING,
    UserProfileCompleteness   FLOAT,
    PreviousFraudAttempts     INT
);

-- ── Load from Stage ───────────────────────────────────────────────────────────
-- Run after uploading CSV/JSON to S3.
-- For CSV uploads from generate_data.py, use COPY INTO with a CSV file format.
-- Example (CSV):
-- COPY INTO DEV_FINTECH_RISK.RAW.TRANSACTIONS_STAGING
-- FROM @s3_transactions_stage
-- FILE_FORMAT = (TYPE = 'CSV' FIELD_OPTIONALLY_ENCLOSED_BY = '"' SKIP_HEADER = 1)
-- ON_ERROR = 'CONTINUE';

-- ── Repeat for PROD ───────────────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS PROD_FINTECH_RISK.RAW.TRANSACTIONS_STAGING
    LIKE DEV_FINTECH_RISK.RAW.TRANSACTIONS_STAGING;
