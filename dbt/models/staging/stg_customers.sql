{{ config(materialized='view') }}

-- Customer dimension extracted from the denormalized transaction source.
-- FIRST_VALUE per UserID captures the earliest-known attribute value.
with source as (
    {% if var('use_snowflake_source', false) %}
        select * from {{ source('fintech_risk', 'transactions_staging') }}
    {% else %}
        select * from {{ ref('transactions_staging') }}
    {% endif %}
),

ranked as (
    select
        UserID::varchar as customer_id,

        first_value(Age::int) over (
            partition by UserID order by TransactionDate::timestamp
        ) as age,

        first_value(Gender::varchar) over (
            partition by UserID order by TransactionDate::timestamp
        ) as gender,

        first_value(AccountCreationDate::timestamp) over (
            partition by UserID order by TransactionDate::timestamp
        ) as account_created_at,

        first_value(AccountStatus::varchar) over (
            partition by UserID order by TransactionDate::timestamp
        ) as account_status,

        first_value(UserProfileCompleteness::double) over (
            partition by UserID order by TransactionDate::timestamp
        ) as profile_completeness,

        first_value(PreviousFraudAttempts::int) over (
            partition by UserID order by TransactionDate::timestamp
        ) as previous_fraud_attempts,

        first_value(Location::varchar) over (
            partition by UserID order by TransactionDate::timestamp
        ) as primary_location
    from source
)

select distinct * from ranked
