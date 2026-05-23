{{ config(materialized='view') }}

-- Customer dimension extracted from the denormalized transaction source.
-- FIRST_VALUE per UserID captures the earliest-known attribute value.
with source as (
    select * from {{ source('fintech_risk', 'transactions_staging') }}
),

ranked as (
    select
        UserID::string as customer_id,

        first_value(Age::int) over (
            partition by UserID order by TransactionDate::timestamp
        ) as age,

        first_value(Gender::string) over (
            partition by UserID order by TransactionDate::timestamp
        ) as gender,

        first_value(AccountCreationDate::timestamp) over (
            partition by UserID order by TransactionDate::timestamp
        ) as account_created_at,

        first_value(AccountStatus::string) over (
            partition by UserID order by TransactionDate::timestamp
        ) as account_status,

        first_value(UserProfileCompleteness::float) over (
            partition by UserID order by TransactionDate::timestamp
        ) as profile_completeness,

        first_value(PreviousFraudAttempts::int) over (
            partition by UserID order by TransactionDate::timestamp
        ) as previous_fraud_attempts,

        first_value(Location::string) over (
            partition by UserID order by TransactionDate::timestamp
        ) as primary_location
    from source
)

select distinct * from ranked
