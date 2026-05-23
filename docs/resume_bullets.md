# Resume Bullets — Fintech Risk Analytics Platform

Use these bullets when applying to analytics engineering, risk analytics, BI, data analyst, or fintech data roles. Adjust numbers and specifics to match your actual project experience.

---

## Core Bullets

**1. End-to-end analytics engineering**
Built an end-to-end fintech risk analytics platform on Snowflake and dbt, modeling 50,000+ synthetic transactions across a staging → intermediate → marts architecture; delivered five mart-layer tables powering executive, risk, merchant, and trend dashboards in Power BI with clearly defined, reusable business metrics.

**2. Business metrics and SQL**
Engineered a centralized business metrics layer in dbt (fraud rate, approval rate, chargeback rate, false positive rate, expected loss, blocked transaction rate, high-risk customer %) computed from first principles in SQL, eliminating ad-hoc metric inconsistency across reporting surfaces.

**3. A/B testing framework**
Designed and implemented a fraud detection A/B test in SQL comparing two rule sets — a simple amount threshold vs. a combined amount-and-velocity rule — quantifying trade-offs in fraud caught %, false positive rate, expected residual loss, and customer friction; directly applicable to rule governance and model evaluation workflows.

**4. Data quality and infrastructure**
Implemented a comprehensive data quality test suite using dbt generic and custom tests (unique, not_null, accepted_values, relationship integrity, accepted_range) covering all primary keys, foreign keys, and enum columns across the full analytics lifecycle, enabling downstream consumers to trust mart-layer outputs.

**5. Developer workflows and CI/CD**
Built a developer-first CI/CD pipeline with GitHub Actions that runs dbt compile, dbt test, and SQL linting on every pull request, and promotes validated dbt models to a separate production Snowflake database on merge to main — demonstrating analytics engineering workflow maturity with Snowflake, dbt, Python, and Git.

---

## Shorter One-Line Variants

- Modeled fintech transaction risk in dbt on Snowflake using a staging → intermediate → marts architecture with 13 models, automated tests, and GitHub Actions CI/CD
- Built fraud detection A/B testing in SQL comparing rule performance on fraud caught %, false positives, and customer friction across 50k+ transactions
- Defined platform-wide business metrics (fraud rate, approval rate, chargeback rate, expected loss) as reusable dbt models consumed by Power BI dashboards
- Engineered rolling 24h/7d/30d transaction velocity features in SQL using window functions to detect burst-spending fraud patterns
- Implemented Snowflake + dbt data pipeline with end-to-end CI/CD: dbt compile + test on PR, dbt run to production on merge

---

## Keywords to Include

`Snowflake` · `dbt` · `SQL` · `Python` · `Git` · `GitHub Actions` · `Power BI`  
`A/B testing` · `fraud analytics` · `risk scoring` · `data quality` · `business metrics`  
`analytics engineering` · `data modeling` · `ETL/ELT` · `window functions` · `CI/CD`  
`cross-functional reporting` · `end-to-end analytics` · `data infrastructure`
