{{ config(materialized='table') }}

-- Weekly fraud and volume trends for time-series dashboarding.
-- Powers the Transaction Health and trend charts.
with fraud_signals as (
    select * from {{ ref('int_fraud_signals') }}
),

weekly as (
    select
        date_trunc('week', transaction_at)                                  as week_start,

        count(transaction_id)                                               as total_transactions,
        sum(transaction_amount)                                             as total_volume,
        avg(transaction_amount)                                             as avg_transaction_amount,

        sum(is_fraud)                                                       as fraud_count,
        div0(sum(is_fraud), count(transaction_id))                          as fraud_rate,

        avg(anomaly_score)                                                  as avg_anomaly_score,
        sum(expected_loss)                                                  as weekly_expected_loss,

        sum(case when transaction_risk_tier = 'High Risk'   then 1 else 0 end) as high_risk_count,
        sum(case when transaction_risk_tier = 'Medium Risk' then 1 else 0 end) as medium_risk_count,
        sum(case when transaction_risk_tier = 'Low Risk'    then 1 else 0 end) as low_risk_count,

        sum(case when transaction_status = 'Approved'  then 1 else 0 end)  as approved_count,
        sum(case when transaction_status = 'Blocked'   then 1 else 0 end)  as blocked_count,
        div0(
            sum(case when transaction_status = 'Approved' then 1 else 0 end),
            count(transaction_id)
        )                                                                   as approval_rate,

        count(distinct customer_id)                                         as unique_customers,
        count(distinct merchant_id)                                         as unique_merchants
    from fraud_signals
    group by 1
),

with_trends as (
    select
        *,
        lag(fraud_rate)         over (order by week_start) as prev_week_fraud_rate,
        lag(total_transactions) over (order by week_start) as prev_week_transactions,
        lag(approval_rate)      over (order by week_start) as prev_week_approval_rate,

        fraud_rate - lag(fraud_rate) over (order by week_start)          as fraud_rate_wow_change,
        approval_rate - lag(approval_rate) over (order by week_start)    as approval_rate_wow_change
    from weekly
)

select * from with_trends
order by week_start
