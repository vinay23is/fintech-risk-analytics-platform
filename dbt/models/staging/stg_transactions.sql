{{ config(materialized='view') }}

-- Default: reads from dbt seed (DuckDB, free local setup).
-- Snowflake: run with --vars '{"use_snowflake_source": true}'
with source as (
    {% if var('use_snowflake_source', false) %}
        select * from {{ source('fintech_risk', 'transactions_staging') }}
    {% else %}
        select * from {{ ref('transactions_staging') }}
    {% endif %}
),

renamed as (
    select
        TransactionID::varchar          as transaction_id,
        UserID::varchar                 as customer_id,
        MerchantID::varchar             as merchant_id,
        DeviceID::varchar               as device_id,
        TransactionDate::timestamp      as transaction_at,
        TransactionAmount::double       as transaction_amount,
        TransactionType::varchar        as transaction_type,
        TransactionStatus::varchar      as transaction_status,
        Currency::varchar               as currency,
        PaymentMethod::varchar          as payment_method,
        IP_Address::varchar             as ip_address,
        LocationCoordinates::varchar    as location_coordinates,
        Location::varchar               as location,
        DeviceType::varchar             as device_type,
        cast(SuspiciousFlag as int)     as is_suspicious,
        cast(IsFraud as int)            as is_fraud,
        ReviewStatus::varchar           as review_status,
        AnomalyScore::double            as anomaly_score,
        AccountStatus::varchar          as account_status
    from source
)

select * from renamed
