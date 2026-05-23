{{ config(materialized='view') }}

with customers as (
    select * from {{ ref('stg_customers') }}
),

transaction_history as (
    select
        customer_id,
        count(transaction_id)                               as lifetime_txn_count,
        sum(transaction_amount)                             as lifetime_spend,
        avg(transaction_amount)                             as avg_txn_amount,
        sum(is_fraud)                                       as confirmed_fraud_count,
        avg(anomaly_score)                                  as avg_anomaly_score,
        max(transaction_at)                                 as last_transaction_at,
        count(distinct merchant_id)                         as unique_merchants_used
    from {{ ref('stg_transactions') }}
    group by customer_id
),

scored as (
    select
        c.customer_id,
        c.age,
        c.gender,
        c.account_created_at,
        c.account_status,
        c.profile_completeness,
        c.previous_fraud_attempts,
        c.primary_location,

        coalesce(t.lifetime_txn_count, 0)                   as lifetime_txn_count,
        coalesce(t.lifetime_spend, 0)                       as lifetime_spend,
        coalesce(t.avg_txn_amount, 0)                       as avg_txn_amount,
        coalesce(t.confirmed_fraud_count, 0)                as confirmed_fraud_count,
        coalesce(t.avg_anomaly_score, 0)                    as avg_anomaly_score,
        t.last_transaction_at,
        coalesce(t.unique_merchants_used, 0)                as unique_merchants_used,

        {{ safe_divide(
            'coalesce(t.confirmed_fraud_count, 0)',
            'coalesce(t.lifetime_txn_count, 1)'
        ) }}                                                as customer_fraud_rate,

        -- composite risk score: weighted sum of risk signals, capped at 100
        least(100,
            (c.previous_fraud_attempts * 15)
            + (coalesce(t.confirmed_fraud_count, 0) * 20)
            + (coalesce(t.avg_anomaly_score, 0) * 30)
            + (case when c.account_status = 'Suspended' then 25 else 0 end)
            + (case when c.profile_completeness < 0.5 then 10 else 0 end)
        )                                                   as risk_score
    from customers c
    left join transaction_history t on c.customer_id = t.customer_id
),

banded as (
    select
        *,
        case
            when risk_score >= 60 then 'High'
            when risk_score >= 30 then 'Medium'
            else 'Low'
        end as risk_band
    from scored
)

select * from banded
