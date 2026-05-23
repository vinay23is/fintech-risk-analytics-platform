{{ config(materialized='view') }}

with transactions as (
    select * from {{ ref('stg_transactions') }}
),

disputes as (
    select
        merchant_id,
        count(dispute_id) as dispute_count
    from {{ ref('stg_disputes') }}
    group by merchant_id
),

merchant_stats as (
    select
        t.merchant_id,
        count(t.transaction_id)                                             as total_transactions,
        sum(t.transaction_amount)                                           as total_volume,
        avg(t.transaction_amount)                                           as avg_transaction_amount,
        sum(t.is_fraud)                                                     as confirmed_fraud_count,
        sum(t.is_suspicious)                                                as suspicious_count,
        avg(t.anomaly_score)                                                as avg_anomaly_score,
        count(distinct t.customer_id)                                       as unique_customers,
        coalesce(d.dispute_count, 0)                                        as dispute_count,
        {{ safe_divide('sum(t.is_fraud)', 'count(t.transaction_id)') }}     as fraud_rate,
        {{ safe_divide(
            'coalesce(d.dispute_count, 0)',
            'count(t.transaction_id)'
        ) }}                                                                as dispute_rate
    from transactions t
    left join disputes d on t.merchant_id = d.merchant_id
    group by t.merchant_id, d.dispute_count
),

scored as (
    select
        *,
        -- merchant risk score: weighted blend of fraud rate, anomaly, and dispute rate
        least(100,
            (fraud_rate * 50)
            + (avg_anomaly_score * 30)
            + (dispute_rate * 20)
        ) as merchant_risk_score
    from merchant_stats
),

banded as (
    select
        *,
        case
            when merchant_risk_score >= 60 then 'High Risk'
            when merchant_risk_score >= 30 then 'Medium Risk'
            else 'Low Risk'
        end as merchant_risk_tier
    from scored
)

select * from banded
