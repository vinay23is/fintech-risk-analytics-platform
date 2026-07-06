# Fintech Risk Analytics Platform

An end-to-end analytics engineering project that simulates a production-grade fraud and risk platform for a fintech company, built on Snowflake, dbt, and Python, with Power BI dashboards and a GitHub Actions CI/CD pipeline on top.

This is not a hosted web app — it's an analytics engineering portfolio project. There's no live URL to click; instead, everything is runnable locally against a free DuckDB warehouse (no Snowflake account needed) or against real Snowflake if you have one. See **Running Locally** below.

## What problem does this solve?

Fraud and risk are some of the highest-stakes data problems in fintech: every percentage point of missed fraud costs real money in chargebacks, and every false positive blocks a legitimate customer. I built this to practice — and demonstrate — the full analytics engineering lifecycle a risk team actually needs: raw transaction data flowing through a layered dbt project into trustworthy, tested business metrics, with an A/B testing framework to evaluate competing fraud rules before they ship, and dashboards that consume a single, well-tested source of truth instead of everyone writing their own ad-hoc SQL.

## Tech Stack

- **Data Warehouse:** Snowflake (production path) / DuckDB (local dev + CI, no cloud account required)
- **Transformation:** dbt (staging → intermediate → marts layering, dbt tests, dbt_utils package)
- **Data Generation:** Python (Faker, pandas, numpy) — generates a synthetic 50,000-row transaction dataset
- **BI:** Power BI (`.pbix` files in `Power_BI/`)
- **CI/CD:** GitHub Actions (installs dbt deps, seeds data, compiles, runs, and tests on every PR; runs against prod on merge to `main`)

## Architecture

```
S3 (raw JSON/CSV)
      │
      ▼
Snowflake RAW schema — transactions_staging (wide denormalized table)
      │
      ▼
dbt Staging (views) — stg_transactions, stg_customers, stg_merchants, stg_disputes
      │
      ▼
dbt Intermediate (views) — int_transaction_velocity, int_customer_risk,
                            int_merchant_risk, int_fraud_signals
      │
      ▼
dbt Marts (tables) — mart_risk_summary, mart_customer_segments,
                      mart_fraud_trends, mart_business_metrics, mart_ab_test_results
      │
      ▼
Power BI Dashboards
```

Each layer has one job: staging only renames/type-casts (no business logic), intermediate computes reusable analytical entities (risk scores, velocity windows), and marts are wide, self-documenting tables built specifically for BI consumption — so no one downstream has to write a join. Customer and merchant dimensions are derived from a single denormalized source table using `FIRST_VALUE` window functions rather than requiring separate dimension feeds, since the synthetic source data doesn't have them.

## Key Features

- **Layered dbt DAG** (staging → intermediate → marts) with every model's grain and purpose documented
- **Composite risk scoring** — customer risk score (0–100, Low/Medium/High band) and merchant risk score, each blended from multiple signals (fraud history, anomaly scores, dispute rates, account status)
- **Rolling transaction velocity** — 24h/7d/30d spend and count per customer computed via window functions, feeding directly into risk scoring
- **A/B testing layer** (`mart_ab_test_results`) that replays two competing fraud rules (simple amount threshold vs. amount+velocity combined) against the full transaction population and reports fraud-caught %, false-positive rate, and customer friction rate for each
- **dbt data quality tests** at every layer: uniqueness/not-null on all primary keys, accepted-value checks on status/enum columns, referential integrity on disputes, and range checks on transaction amounts
- **CI pipeline** that runs `dbt compile` + `dbt test` on every PR and materializes to production on merge to `main`
- **Power BI dashboards** (5 pages: executive overview, customer risk segments, merchant risk, transaction health, A/B comparison) built directly on the mart layer

## Interesting Engineering Decisions

- **DuckDB as a local/CI warehouse stand-in for Snowflake** — the same dbt project runs against DuckDB locally and in GitHub Actions, and against Snowflake in "production," so the project is fully runnable and testable by anyone without a paid warehouse account.
- **A/B testing as a dbt model, not a separate service** — `mart_ab_test_results` retroactively simulates both fraud rules over historical data in pure SQL. It's simulation-only (rules are evaluated independently, not sequentially, and no causal lift is claimed) — a deliberate scope boundary rather than an oversight.
- **Metrics defined once, in the mart layer** — every business metric (fraud rate, approval rate, expected loss, chargeback rate) has exactly one dbt model that owns its definition, so Power BI and any future consumer read the same number instead of recomputing it differently.
- **Self-reinforcing risk feedback loop is a known/documented limitation** — flagged transactions raise a customer's anomaly score, which raises their risk score, which makes future transactions more likely to be flagged. This is called out explicitly rather than treated as a bug, because it mirrors a real dynamic that a production risk system has to actively guard against.

## Running Locally

**1. Clone and generate synthetic data**
```bash
git clone https://github.com/vinay23is/fintech-risk-analytics-platform.git
cd fintech-risk-analytics-platform
pip install faker pandas numpy
python scripts/generate_data.py
```

**2. Run the full dbt project locally against DuckDB (no warehouse account needed)**
```bash
cd dbt
pip install dbt-core dbt-duckdb
dbt deps
dbt seed
dbt run
dbt test
dbt docs generate && dbt docs serve   # browse the lineage graph
```

**3. Optional — point it at real Snowflake**
```bash
# Edit scripts/setup_snowflake.sql with your S3 bucket / AWS role ARN, then:
snowsql -f scripts/setup_snowflake.sql
cp dbt/profiles_template.yml ~/.dbt/profiles.yml   # fill in your credentials
cd dbt
pip install dbt-core dbt-snowflake
dbt deps && dbt run && dbt test
```

**4. Power BI dashboards**

Open the `.pbix` files in `Power_BI/` in Power BI Desktop and point the Snowflake connector at the mart-layer tables (see `dashboards/README.md` for the exact table mapping per dashboard page).

Full architecture notes live in [docs/architecture.md](docs/architecture.md).
