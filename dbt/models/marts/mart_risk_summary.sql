{{ config(materialized='table') }}

-- Daily platform-wide risk KPIs.
-- Powers the Executive Risk Overview dashboard page.
with fraud_signals as (
    select * from {{ ref('int_fraud_signals') }}
),

daily as (
    select
        date_trunc('day', transaction_at)                               as report_date,

        -- volume
        count(transaction_id)                                           as total_transactions,
        sum(transaction_amount)                                         as total_volume,
        avg(transaction_amount)                                         as avg_transaction_amount,
        count(distinct customer_id)                                     as unique_customers,
        count(distinct merchant_id)                                     as unique_merchants,

        -- fraud
        sum(is_fraud)                                                   as confirmed_fraud_count,
        sum(is_suspicious)                                              as suspicious_count,
        sum(expected_loss)                                              as total_expected_loss,

        -- fraud rate = confirmed fraud / total transactions
        div0(sum(is_fraud), count(transaction_id))                      as fraud_rate,

        -- approval / blocking / decline breakdown
        sum(case when transaction_status = 'Approved'  then 1 else 0 end) as approved_count,
        sum(case when transaction_status = 'Blocked'   then 1 else 0 end) as blocked_count,
        sum(case when transaction_status = 'Declined'  then 1 else 0 end) as declined_count,

        div0(
            sum(case when transaction_status = 'Approved' then 1 else 0 end),
            count(transaction_id)
        )                                                               as approval_rate,

        div0(
            sum(case when transaction_status = 'Blocked' then 1 else 0 end),
            count(transaction_id)
        )                                                               as blocked_transaction_rate,

        -- false positive rate: flagged suspicious but not actually fraud
        div0(
            sum(case when is_suspicious = 1 and is_fraud = 0 then 1 else 0 end),
            nullif(sum(is_suspicious), 0)
        )                                                               as false_positive_rate,

        -- high-risk transaction share
        div0(
            sum(case when transaction_risk_tier = 'High Risk' then 1 else 0 end),
            count(transaction_id)
        )                                                               as high_risk_transaction_pct
    from fraud_signals
    group by 1
)

select * from daily
order by report_date
