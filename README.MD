# Fintech Risk Analytics Platform

An end-to-end analytics engineering project simulating a production-grade fintech risk platform. Built on **Snowflake + dbt + Python**, with Power BI dashboards and a GitHub Actions CI/CD pipeline.

This project demonstrates the full analytics lifecycle: raw data ingestion, layered SQL transformation, business metric computation, A/B rule testing, data quality enforcement, and cross-functional reporting.

---

## Engineering Proof

| Area | Implementation |
|---|---|
| Reproducible local warehouse | DuckDB profile included for local dbt development and CI |
| Cloud warehouse path | Snowflake setup script and profile template included for production-style deployment |
| Lineage | dbt model graph documented in [docs/architecture.md](docs/architecture.md) and captured in `images/Lineage_Graph.png` |
| Data quality | Schema tests cover primary keys, required fields, accepted values, relationships, and amount ranges |
| Metrics contract | Business metrics are defined once in mart models and reused by dashboards |
| CI | GitHub Actions generates seed data, runs `dbt deps`, `dbt seed`, `dbt compile`, `dbt run`, and `dbt test` |
| BI outputs | Power BI dashboard files and screenshots are included for executive and customer-risk views |

---

## Why This Matters

Fraud and risk are the highest-stakes data problems in fintech. Every percentage-point improvement in fraud detection saves millions in chargebacks. Every false positive blocks a legitimate customer and erodes trust. Getting this right requires:

- Clean, well-tested data models that non-engineers can trust
- Business metrics defined once and reused across dashboards and analyses
- Rigorous A/B testing infrastructure for rule evaluation
- A developer workflow that catches regressions before they reach production

This project is built around those exact requirements.

---

## Architecture

```
S3 (raw JSON/CSV)
      │
      ▼
Snowflake RAW schema
  └── transactions_staging (wide denormalized table)
      │
      ▼
dbt Staging Layer (views)
  ├── stg_transactions      — typed, renamed transaction records
  ├── stg_customers         — customer dimension (FIRST_VALUE extraction)
  ├── stg_merchants         — merchant dimension (distinct from transactions)
  └── stg_disputes          — dispute events derived from flagged transactions
      │
      ▼
dbt Intermediate Layer (views)
  ├── int_transaction_velocity  — rolling 24h / 7d / 30d spend + count per customer
  ├── int_customer_risk         — composite customer risk score + band (Low/Medium/High)
  ├── int_merchant_risk         — per-merchant fraud rate, dispute rate, risk tier
  └── int_fraud_signals         — central fact joining all risk signals per transaction
      │
      ▼
dbt Marts Layer (tables)
  ├── mart_risk_summary         — daily platform KPIs
  ├── mart_customer_segments    — customer segmentation by risk + behavior
  ├── mart_fraud_trends         — weekly fraud trend time series
  ├── mart_business_metrics     — single-row executive summary of all metrics
  └── mart_ab_test_results      — Rule A vs Rule B fraud detection comparison
      │
      ▼
Power BI Dashboards
```

---

## Data Model

### Staging

| Model | Grain | Description |
|---|---|---|
| `stg_transactions` | 1 row per transaction | Cleaned, typed records from the raw source |
| `stg_customers` | 1 row per customer | Extracted from denormalized source via FIRST_VALUE |
| `stg_merchants` | 1 row per merchant | Derived from distinct MerchantIDs |
| `stg_disputes` | 1 row per dispute event | Flagged/reviewed/fraud-confirmed transactions |

### Intermediate

| Model | Grain | Description |
|---|---|---|
| `int_transaction_velocity` | 1 row per transaction | Rolling 24h/7d/30d transaction count + spend |
| `int_customer_risk` | 1 row per customer | Composite risk score (0–100) + Low/Medium/High band |
| `int_merchant_risk` | 1 row per merchant | Fraud rate, dispute rate, merchant risk score + tier |
| `int_fraud_signals` | 1 row per transaction | All risk signals assembled; source for all marts |

### Marts

| Model | Grain | Description |
|---|---|---|
| `mart_risk_summary` | 1 row per day | Daily fraud rate, approval rate, expected loss |
| `mart_customer_segments` | 1 row per customer | Risk-band segments + expected lifetime loss |
| `mart_fraud_trends` | 1 row per week | WoW fraud rate change, volume, risk tier breakdown |
| `mart_business_metrics` | 1 row (all-time) | Executive scorecard: all platform KPIs |
| `mart_ab_test_results` | 1 row per rule | Rule A vs B: fraud caught %, false positives, approval rate |

---

## dbt DAG

```
stg_transactions ──────────────────────────────────────────┐
stg_customers ──► int_customer_risk ──────────────────────►│
stg_merchants ──► int_merchant_risk ──────────────────────►│
stg_disputes  ──► int_merchant_risk                        │
stg_transactions ──► int_transaction_velocity ────────────►├──► int_fraud_signals
                                                            │         │
                                                            │    ┌────┴────────────────────────┐
                                                            │    ▼                             ▼
                                                            │  mart_risk_summary         mart_fraud_trends
                                                            │  mart_business_metrics     mart_ab_test_results
                                                            └► mart_customer_segments
```

---

## Business Metrics

All metrics are defined in dbt models and reusable across reports:

| Metric | Model | Definition |
|---|---|---|
| Fraud Rate | `mart_risk_summary` | confirmed_fraud_count / total_transactions |
| Approval Rate | `mart_risk_summary` | approved_count / total_transactions |
| Blocked Transaction Rate | `mart_risk_summary` | blocked_count / total_transactions |
| False Positive Rate | `mart_risk_summary` | suspicious & not fraud / total suspicious |
| Expected Loss | `int_fraud_signals` | transaction_amount × anomaly_score |
| Chargeback Rate | `mart_business_metrics` | total_disputes / total_merchant_transactions |
| Customer Risk Score | `int_customer_risk` | Weighted sum: fraud history + anomaly + account signals |
| Merchant Risk Score | `int_merchant_risk` | Weighted blend: fraud rate + anomaly + dispute rate |
| High-Risk Customer % | `mart_business_metrics` | high_risk_customers / total_customers |
| Average Transaction Value | `mart_business_metrics` | avg(transaction_amount) |

---

## A/B Testing

`mart_ab_test_results` compares two fraud detection rules retroactively on the full transaction population:

**Rule A — Simple amount threshold:**  
Flag if `transaction_amount > 5000`

**Rule B — Combined amount + velocity:**  
Flag if `transaction_amount > 3000` AND `txn_count_24h > 3`

**Outputs per rule:**

| Metric | Description |
|---|---|
| `fraud_caught_pct` | % of confirmed fraud transactions the rule would have flagged |
| `false_positive_rate` | % of rule flags that were not actually fraud |
| `simulated_approval_rate` | % of transactions that pass (not flagged by the rule) |
| `expected_loss_if_applied` | Residual expected loss from transactions the rule misses |
| `customer_friction_rate` | % of legitimate transactions blocked by the rule |

**Key assumptions:**
- "Flagged" is treated as a block/hold action
- Rules are evaluated independently (not sequentially)
- `txn_count_24h` reflects actual velocity at transaction time (computed via window function)
- Results are simulation-only; no inference about causal lift

---

## Data Quality

dbt tests are defined at every layer:

| Test Type | Models Covered | Examples |
|---|---|---|
| `unique` | All primary keys | `transaction_id`, `customer_id`, `merchant_id` |
| `not_null` | All PKs + critical FKs | `transaction_id`, `customer_id`, `transaction_amount` |
| `accepted_values` | Status + enum columns | `transaction_status`, `risk_band`, `dispute_type`, `rule_id` |
| `relationships` | Foreign keys in disputes | `dispute.customer_id → stg_customers.customer_id` |
| `dbt_utils.accepted_range` | Amounts | `transaction_amount > 0` |

Run all tests:
```bash
cd dbt && dbt test
```

---

## Dashboard Overview

Dashboards are built in Power BI using the mart-layer models as data sources.

### Page 1 — Executive Risk Overview
- Fraud rate trend (daily)
- Approval rate vs blocked rate
- Total expected loss
- Volume and chargeback KPI cards

### Page 2 — Customer Risk Segments
- Customer segment distribution (High / Active Medium Risk / High Value / Standard)
- Risk score histogram
- High-risk customer count by location
- Expected lifetime loss by segment

### Page 3 — Merchant Risk Analysis
- Merchant risk tier distribution (Low / Medium / High)
- Top merchants by fraud rate
- Dispute rate by merchant
- Total volume by merchant risk tier

### Page 4 — Transaction Health
- Weekly transaction volume trend
- Approval rate WoW change
- Risk tier breakdown (High / Medium / Low)
- Anomaly score distribution

### Page 5 — A/B Test Comparison (Rule A vs Rule B)
- Fraud caught % side-by-side
- False positive rate comparison
- Expected loss if applied
- Approval rate lift
- Customer friction rate

Power BI `.pbix` files are in the `Power_BI/` directory.

---

## CI Pipeline

GitHub Actions runs on every pull request and push:

| Step | Trigger | What it does |
|---|---|---|
| `dbt deps` | PRs + pushes | Installs dbt packages |
| `dbt compile` | PRs + pushes | Validates all SQL compiles without errors |
| `dbt test` | PRs + pushes | Runs all schema + data quality tests |
| `dbt run` (prod) | Merge to `main` | Materializes all models in production |
| `dbt test` (prod) | Merge to `main` | Re-validates production data after run |

**Required GitHub Secrets:**

| Secret | Description |
|---|---|
| `SNOWFLAKE_ACCOUNT` | Snowflake account identifier (e.g. `xy12345.us-east-1`) |
| `SNOWFLAKE_USER` | Snowflake username |
| `SNOWFLAKE_PASSWORD` | Snowflake password |

---

## How to Run Locally

### 1. Clone the repo

```bash
git clone https://github.com/<your-username>/fintech-risk-analytics-platform.git
cd fintech-risk-analytics-platform
```

### 2. Generate synthetic data

```bash
pip install faker pandas numpy
python scripts/generate_data.py
# Outputs: data/transactions_staging.csv, data/merchants.csv
```

### 3. Run dbt locally with DuckDB

The repo includes a local DuckDB profile, so the full dbt project can run without a paid warehouse:

```bash
cd dbt
pip install dbt-core dbt-duckdb
dbt deps
dbt seed
dbt compile
dbt run
dbt test
dbt docs generate && dbt docs serve
```

### 4. Optional: set up Snowflake

```bash
# Edit scripts/setup_snowflake.sql with your S3 bucket and AWS role ARN, then run:
snowsql -f scripts/setup_snowflake.sql
```

Load `data/transactions_staging.csv` into `DEV_FINTECH_RISK.RAW.TRANSACTIONS_STAGING`.

### 5. Configure dbt for Snowflake

```bash
cp dbt/profiles_template.yml ~/.dbt/profiles.yml
# Fill in your Snowflake credentials
```

### 6. Run dbt against Snowflake

```bash
cd dbt
pip install dbt-core dbt-snowflake
dbt deps
dbt compile       # validate SQL
dbt run           # materialize all models
dbt test          # run all data quality tests
dbt docs generate && dbt docs serve   # browse the lineage graph
```

---

## Key Insights

From the simulated 50,000-transaction dataset:

- **~3–8% of transactions are flagged as fraud** depending on customer risk profile, with suspended accounts reaching 18%+ fraud rates
- **Rule B catches more nuanced fraud** (velocity-based burst-spending) with lower false positives than Rule A's pure amount threshold, but introduces more customer friction for high-frequency legitimate users
- **Merchant risk is highly concentrated** — a small subset of merchants drives a disproportionate share of expected loss
- **Customer risk bands are self-reinforcing** — high-risk customers generate more flagged transactions, which increases their anomaly score, which elevates their risk score

---

## Project Structure

```
fintech-risk-analytics-platform/
├── dbt/
│   ├── models/
│   │   ├── staging/         ← stg_transactions, stg_customers, stg_merchants, stg_disputes
│   │   ├── intermediate/    ← int_transaction_velocity, int_customer_risk, int_merchant_risk, int_fraud_signals
│   │   └── marts/           ← mart_risk_summary, mart_customer_segments, mart_fraud_trends, mart_business_metrics, mart_ab_test_results
│   ├── macros/              ← risk_band, merchant_risk_tier helpers
│   ├── seeds/
│   ├── tests/
│   ├── packages.yml
│   └── dbt_project.yml
├── scripts/
│   ├── generate_data.py     ← generates 50k synthetic transactions + merchant data
│   └── setup_snowflake.sql  ← warehouse, database, schema, table provisioning
├── data/                    ← generated CSVs (gitignored)
├── dashboards/              ← dashboard documentation
├── docs/
│   ├── architecture.md
│   └── resume_bullets.md
├── Power_BI/                ← .pbix dashboard files
├── .github/workflows/
│   └── dbt_ci.yml
└── README.md
```

---

## Future Improvements

- **Real-time scoring**: Replace batch materialized tables with Snowflake Dynamic Tables for sub-minute latency on `int_fraud_signals`
- **ML integration**: Export `int_fraud_signals` features to a feature store for gradient boosting model training
- **Customer churn risk**: Add a `mart_churn_risk` model using last_transaction_at recency + risk band
- **Snowflake Data Sharing**: Expose mart-layer models to downstream BI teams via a share
- **dbt Semantic Layer**: Define metrics in `metrics:` blocks so any BI tool can query standardized KPIs
- **Alerts**: Snowflake Tasks + email alerts when daily fraud_rate exceeds threshold
