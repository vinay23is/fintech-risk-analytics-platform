{{ config(materialized='view') }}

-- Merchant dimension derived from distinct MerchantIDs in the transaction source.
with source as (
    {% if var('use_snowflake_source', false) %}
        select * from {{ source('fintech_risk', 'transactions_staging') }}
    {% else %}
        select * from {{ ref('transactions_staging') }}
    {% endif %}
),

merchants as (
    select distinct
        MerchantID::varchar as merchant_id
    from source
    where MerchantID is not null
)

select * from merchants
