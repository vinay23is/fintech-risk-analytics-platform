{{ config(materialized='view') }}

-- Merchant dimension derived from distinct MerchantIDs in the transaction source.
with source as (
    select * from {{ source('fintech_risk', 'transactions_staging') }}
),

merchants as (
    select distinct
        MerchantID::string as merchant_id
    from source
    where MerchantID is not null
)

select * from merchants
