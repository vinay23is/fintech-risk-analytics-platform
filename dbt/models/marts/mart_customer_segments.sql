{{ config(materialized='table') }}

-- Customer segmentation by risk band and behavioral profile.
-- Powers the Customer Risk Segments dashboard page.
with customer_risk as (
    select * from {{ ref('int_customer_risk') }}
)

select
    customer_id,
    age,
    gender,
    account_status,
    primary_location,
    account_created_at,

    lifetime_txn_count,
    lifetime_spend,
    avg_txn_amount,
    confirmed_fraud_count,
    avg_anomaly_score,
    customer_fraud_rate,
    risk_score,
    risk_band,
    last_transaction_at,
    unique_merchants_used,

    -- segment label derived from risk band + behavioral signals
    case
        when risk_band = 'High'                                         then 'High Risk'
        when risk_band = 'Medium' and lifetime_txn_count > 10           then 'Active Medium Risk'
        when risk_band = 'Low'   and lifetime_spend > 10000             then 'High Value'
        when risk_band = 'Low'   and lifetime_txn_count > 20            then 'Active Low Risk'
        else 'Standard'
    end as customer_segment,

    -- expected lifetime loss: avg spend * fraud rate * total transactions
    avg_txn_amount * customer_fraud_rate * lifetime_txn_count           as expected_lifetime_loss,

    -- convenience flags for dashboard filtering
    case when risk_band = 'High'   then 1 else 0 end                    as is_high_risk,
    case when risk_band = 'Medium' then 1 else 0 end                    as is_medium_risk,
    case when risk_band = 'Low'    then 1 else 0 end                    as is_low_risk
from customer_risk
