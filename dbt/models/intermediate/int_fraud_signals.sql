{{ config(materialized='view') }}

-- Central transaction-level model assembling all fraud signals.
-- Joins velocity, customer risk, and merchant risk onto each transaction.
-- This is the primary fact table consumed by all downstream marts.
with transactions as (
    select * from {{ ref('stg_transactions') }}
),

velocity as (
    select * from {{ ref('int_transaction_velocity') }}
),

customer_risk as (
    select * from {{ ref('int_customer_risk') }}
),

merchant_risk as (
    select * from {{ ref('int_merchant_risk') }}
),

assembled as (
    select
        -- transaction identifiers
        t.transaction_id,
        t.customer_id,
        t.merchant_id,
        t.device_id,
        t.transaction_at,

        -- transaction attributes
        t.transaction_amount,
        t.transaction_type,
        t.transaction_status,
        t.payment_method,
        t.currency,
        t.location,

        -- raw fraud labels
        t.is_fraud,
        t.is_suspicious,
        t.anomaly_score,
        t.review_status,

        -- velocity signals
        v.txn_count_24h,
        v.txn_count_7d,
        v.txn_count_30d,
        v.spend_24h,
        v.spend_7d,

        -- customer risk signals
        cr.risk_score                           as customer_risk_score,
        cr.risk_band                            as customer_risk_band,
        cr.previous_fraud_attempts,
        cr.confirmed_fraud_count                as customer_confirmed_frauds,
        cr.avg_anomaly_score                    as customer_avg_anomaly_score,

        -- merchant risk signals
        mr.merchant_risk_score,
        mr.merchant_risk_tier,
        mr.fraud_rate                           as merchant_fraud_rate,
        mr.dispute_rate                         as merchant_dispute_rate,

        -- composite transaction risk tier (driven by worst signal across dimensions)
        case
            when t.anomaly_score > 0.8
              or cr.risk_band = 'High'
              or mr.merchant_risk_tier = 'High Risk'   then 'High Risk'
            when t.anomaly_score > 0.5
              or cr.risk_band = 'Medium'
              or mr.merchant_risk_tier = 'Medium Risk' then 'Medium Risk'
            else 'Low Risk'
        end as transaction_risk_tier,

        -- expected loss: transaction amount scaled by fraud probability
        t.transaction_amount * t.anomaly_score  as expected_loss
    from transactions t
    left join velocity v       on t.transaction_id = v.transaction_id
    left join customer_risk cr on t.customer_id    = cr.customer_id
    left join merchant_risk mr on t.merchant_id    = mr.merchant_id
)

select * from assembled
