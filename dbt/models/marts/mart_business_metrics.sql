{{ config(materialized='table') }}

-- All platform business metrics aggregated to a single summary row.
-- Intended for executive dashboards and quick-look reporting.
-- Metrics: fraud rate, approval rate, chargeback rate, false positive rate,
--          blocked transaction rate, high-risk customer %, expected loss,
--          avg transaction value, merchant risk score, dispute rate.
with fraud_signals as (
    select * from {{ ref('int_fraud_signals') }}
),

customer_segments as (
    select * from {{ ref('mart_customer_segments') }}
),

merchant_risk as (
    select * from {{ ref('int_merchant_risk') }}
),

transaction_summary as (
    select
        count(transaction_id)                                                   as total_transactions,
        count(distinct customer_id)                                             as total_customers,
        count(distinct merchant_id)                                             as total_merchants,
        sum(transaction_amount)                                                 as total_volume,
        avg(transaction_amount)                                                 as avg_transaction_value,

        -- fraud
        sum(is_fraud)                                                           as confirmed_fraud_count,
        div0(sum(is_fraud), count(transaction_id))                              as fraud_rate,
        sum(expected_loss)                                                      as total_expected_loss,

        -- approval
        div0(
            sum(case when transaction_status = 'Approved' then 1 else 0 end),
            count(transaction_id)
        )                                                                       as approval_rate,

        -- blocked transactions
        div0(
            sum(case when transaction_status = 'Blocked' then 1 else 0 end),
            count(transaction_id)
        )                                                                       as blocked_transaction_rate,

        -- false positive rate
        div0(
            sum(case when is_suspicious = 1 and is_fraud = 0 then 1 else 0 end),
            nullif(sum(is_suspicious), 0)
        )                                                                       as false_positive_rate,

        -- high-risk transaction share
        div0(
            sum(case when transaction_risk_tier = 'High Risk' then 1 else 0 end),
            count(transaction_id)
        )                                                                       as high_risk_transaction_pct
    from fraud_signals
),

customer_summary as (
    select
        div0(sum(is_high_risk), count(customer_id))                             as high_risk_customer_pct,
        avg(risk_score)                                                         as avg_customer_risk_score,
        sum(expected_lifetime_loss)                                             as total_expected_lifetime_loss
    from customer_segments
),

merchant_summary as (
    select
        avg(merchant_risk_score)                                                as avg_merchant_risk_score,
        avg(dispute_rate)                                                       as avg_dispute_rate,
        avg(fraud_rate)                                                         as avg_merchant_fraud_rate,
        sum(dispute_count)                                                      as total_disputes,
        div0(sum(dispute_count), sum(total_transactions))                       as platform_chargeback_rate
    from merchant_risk
)

select
    ts.*,
    cs.high_risk_customer_pct,
    cs.avg_customer_risk_score,
    cs.total_expected_lifetime_loss,
    ms.avg_merchant_risk_score,
    ms.avg_dispute_rate,
    ms.avg_merchant_fraud_rate,
    ms.total_disputes,
    ms.platform_chargeback_rate
from transaction_summary ts
cross join customer_summary cs
cross join merchant_summary ms
