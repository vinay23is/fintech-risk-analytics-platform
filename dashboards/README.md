# Dashboards

Power BI dashboards are in the `Power_BI/` directory (`.pbix` files from the original project).

## Data Sources

Connect Power BI to Snowflake using the following mart-layer views/tables:

| Dashboard Page | Primary dbt Model | Snowflake Table |
|---|---|---|
| Executive Risk Overview | `mart_risk_summary` | `PROD_FINTECH_RISK.MARTS.MART_RISK_SUMMARY` |
| Customer Risk Segments | `mart_customer_segments` | `PROD_FINTECH_RISK.MARTS.MART_CUSTOMER_SEGMENTS` |
| Merchant Risk Analysis | `int_merchant_risk` | `PROD_FINTECH_RISK.INTERMEDIATE.INT_MERCHANT_RISK` |
| Transaction Health | `mart_fraud_trends` | `PROD_FINTECH_RISK.MARTS.MART_FRAUD_TRENDS` |
| A/B Test Comparison | `mart_ab_test_results` | `PROD_FINTECH_RISK.MARTS.MART_AB_TEST_RESULTS` |
| Executive KPI Card | `mart_business_metrics` | `PROD_FINTECH_RISK.MARTS.MART_BUSINESS_METRICS` |

## Snowflake Connection Setup (Power BI)

1. **Get Data** → Snowflake
2. Server: `<your-account>.snowflakecomputing.com`
3. Warehouse: `FINTECH_RISK_WH`
4. Database: `PROD_FINTECH_RISK`
5. Authenticate with your Snowflake username/password

## Recommended Visuals per Page

### Page 1 — Executive Risk Overview
- KPI cards: fraud rate, approval rate, expected loss (MTD), total transactions
- Line chart: daily fraud rate over time (`mart_risk_summary.report_date` × `fraud_rate`)
- Clustered bar: approved vs blocked vs declined transaction counts

### Page 2 — Customer Risk Segments
- Donut chart: customer_segment distribution
- Scatter plot: risk_score × lifetime_spend (colored by risk_band)
- Bar chart: high-risk customer count by location
- Table: top 20 customers by risk_score

### Page 3 — Merchant Risk Analysis
- Bar chart: top merchants by merchant_risk_score
- Scatter: fraud_rate × dispute_rate per merchant (colored by risk tier)
- Map: merchant transaction volume by country (if merchant country data added)

### Page 4 — Transaction Health
- Line chart: weekly total_transactions + fraud_count (`mart_fraud_trends`)
- Area chart: risk tier breakdown over time
- KPI cards: WoW fraud_rate_wow_change, approval_rate_wow_change

### Page 5 — A/B Test Comparison
- Grouped bar: fraud_caught_pct, false_positive_rate, customer_friction_rate (Rule A vs B)
- KPI cards: expected_loss_if_applied per rule
- Table: full metric comparison side-by-side
