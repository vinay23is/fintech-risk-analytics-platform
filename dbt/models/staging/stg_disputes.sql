{{ config(materialized='view') }}

-- Disputes are derived from transactions that were flagged, reviewed, or confirmed as fraud.
-- In the absence of a separate disputes source, this model surfaces all contestable events.
with transactions as (
    select * from {{ ref('stg_transactions') }}
)

select
    transaction_id                          as dispute_id,
    transaction_id,
    customer_id,
    merchant_id,
    transaction_at                          as dispute_initiated_at,
    transaction_amount                      as disputed_amount,
    review_status,
    is_fraud,
    is_suspicious,

    case
        when is_fraud = 1                       then 'Confirmed Fraud'
        when review_status = 'Disputed'         then 'Customer Dispute'
        when is_suspicious = 1                  then 'Suspicious Activity'
        else 'Under Review'
    end as dispute_type
from transactions
where review_status in ('Disputed', 'Under Review')
   or is_fraud = 1
