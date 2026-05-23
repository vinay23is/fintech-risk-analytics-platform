{{ config(materialized='view') }}

with source as (
    select * from {{ source('fintech_risk', 'transactions_staging') }}
),

renamed as (
    select
        TransactionID::string           as transaction_id,
        UserID::string                  as customer_id,
        MerchantID::string              as merchant_id,
        DeviceID::string                as device_id,
        TransactionDate::timestamp      as transaction_at,
        TransactionAmount::float        as transaction_amount,
        TransactionType::string         as transaction_type,
        TransactionStatus::string       as transaction_status,
        Currency::string                as currency,
        PaymentMethod::string           as payment_method,
        IP_Address::string              as ip_address,
        LocationCoordinates::string     as location_coordinates,
        Location::string                as location,
        DeviceType::string              as device_type,
        cast(SuspiciousFlag as int)     as is_suspicious,
        cast(IsFraud as int)            as is_fraud,
        ReviewStatus::string            as review_status,
        AnomalyScore::float             as anomaly_score,
        AccountStatus::string           as account_status
    from source
)

select * from renamed
