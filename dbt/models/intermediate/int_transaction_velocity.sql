{{ config(materialized='view') }}

-- Rolling transaction velocity per customer across 24h, 7-day, and 30-day windows.
-- Used downstream to detect burst-spending patterns associated with account takeover fraud.
with transactions as (
    select * from {{ ref('stg_transactions') }}
)

select
    transaction_id,
    customer_id,
    transaction_at,
    transaction_amount,

    count(transaction_id) over (
        partition by customer_id
        order by transaction_at
        range between interval '24 hours' preceding and current row
    ) as txn_count_24h,

    count(transaction_id) over (
        partition by customer_id
        order by transaction_at
        range between interval '7 days' preceding and current row
    ) as txn_count_7d,

    count(transaction_id) over (
        partition by customer_id
        order by transaction_at
        range between interval '30 days' preceding and current row
    ) as txn_count_30d,

    sum(transaction_amount) over (
        partition by customer_id
        order by transaction_at
        range between interval '24 hours' preceding and current row
    ) as spend_24h,

    sum(transaction_amount) over (
        partition by customer_id
        order by transaction_at
        range between interval '7 days' preceding and current row
    ) as spend_7d,

    sum(transaction_amount) over (
        partition by customer_id
        order by transaction_at
        range between interval '30 days' preceding and current row
    ) as spend_30d
from transactions
