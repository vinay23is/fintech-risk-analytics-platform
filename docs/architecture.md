# Architecture — Fintech Risk Analytics Platform

## Overview

This platform follows the standard analytics engineering medallion pattern, adapted for fintech risk:

```
Raw Source → Staging → Intermediate → Marts → Dashboards
```

Each layer has a single responsibility. No business logic leaks into staging. No raw source references exist in marts.

---

## Layer Responsibilities

### Staging (`dbt/models/staging/`)

**Purpose:** Rename, type-cast, and clean the raw source. Nothing more.

- All column names converted from PascalCase to snake_case
- Data types explicitly cast (float, int, timestamp, string)
- No business logic, no filtering, no aggregation
- Customer and merchant dimensions extracted from the denormalized source via `FIRST_VALUE` window functions
- Disputes derived from flagged/reviewed transactions (no separate source table exists)

**Materialization:** Views (always reflects current source data, no storage cost)

---

### Intermediate (`dbt/models/intermediate/`)

**Purpose:** Compute reusable analytical entities that multiple marts consume.

| Model | What it computes |
|---|---|
| `int_transaction_velocity` | Rolling 24h / 7d / 30d transaction counts and spend per customer using `RANGE BETWEEN INTERVAL` window functions |
| `int_customer_risk` | Composite risk score (0–100) from fraud history, anomaly scores, account status, and profile completeness |
| `int_merchant_risk` | Per-merchant fraud rate, dispute rate, and weighted risk score |
| `int_fraud_signals` | All risk signals joined at the transaction level; is the primary fact table for all marts |

**Materialization:** Views (intermediate nodes are computation, not storage)

---

### Marts (`dbt/models/marts/`)

**Purpose:** Business-oriented outputs. One mart per analytical use case.

Each mart is a clean, wide table optimized for direct BI consumption. Column names are self-documenting. No joins required downstream.

**Materialization:** Tables (marts are queried repeatedly by dashboards; materialized for query performance)

---

## Data Flow Diagram

```
Source: TRANSACTIONS_STAGING (Snowflake RAW schema)
  │
  ├──► stg_transactions
  ├──► stg_customers  ─────────────────────────────────────────► int_customer_risk
  ├──► stg_merchants                                                    │
  └──► stg_disputes ──────────────────────────────────────────► int_merchant_risk
         │                                                              │
         └──► stg_transactions ──────────► int_transaction_velocity    │
                                                       │               │
                                                       └───────────────┼──► int_fraud_signals
                                                                       │           │
                                                             ┌─────────┴──────┐    │
                                                             ▼                ▼    ▼
                                                     mart_customer_segments   mart_risk_summary
                                                                              mart_fraud_trends
                                                                              mart_business_metrics
                                                                              mart_ab_test_results
```

---

## Snowflake Database Layout

```
DEV_FINTECH_RISK (database)
  ├── RAW             ← source tables, external stage
  ├── STAGING         ← dbt staging views
  ├── INTERMEDIATE    ← dbt intermediate views
  └── MARTS           ← dbt mart tables

PROD_FINTECH_RISK (database)
  └── (same schema structure)
```

Dev and prod are separate Snowflake databases. The dbt profile targets `DEV_FINTECH_RISK` for development and `PROD_FINTECH_RISK` for production deployment.

---

## Risk Score Design

### Customer Risk Score (0–100)

```
risk_score = min(100,
    previous_fraud_attempts × 15
  + confirmed_fraud_count × 20
  + avg_anomaly_score × 30
  + (25 if account_status = 'Suspended')
  + (10 if profile_completeness < 0.5)
)
```

Bands: `≥ 60` → High, `≥ 30` → Medium, `< 30` → Low

### Merchant Risk Score (0–100)

```
merchant_risk_score = min(100,
    fraud_rate × 50
  + avg_anomaly_score × 30
  + dispute_rate × 20
)
```

Tiers: `≥ 60` → High Risk, `≥ 30` → Medium Risk, `< 30` → Low Risk

### Transaction Risk Tier

Driven by the worst signal across dimensions:
- High Risk if: `anomaly_score > 0.8` OR `customer_risk_band = 'High'` OR `merchant_risk_tier = 'High Risk'`
- Medium Risk if: `anomaly_score > 0.5` OR medium customer/merchant risk
- Low Risk otherwise

---

## Expected Loss

```
expected_loss = transaction_amount × anomaly_score
```

This uses the anomaly score as a proxy for fraud probability. It is an approximation — in a production system this would use a calibrated ML model probability.
