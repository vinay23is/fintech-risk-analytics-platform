{{ config(materialized='table') }}

-- A/B test: comparing two fraud detection rule sets on the same transaction population.
--
-- Rule A — Simple high-value threshold:
--   Flag if transaction_amount > 5000
--
-- Rule B — Combined amount + velocity threshold:
--   Flag if transaction_amount > 3000 AND txn_count_24h > 3
--
-- Assumptions:
--   - "Flagged" means the rule would block or hold the transaction for review.
--   - "Fraud caught" = flagged AND is_fraud = 1.
--   - "False positive" = flagged AND is_fraud = 0.
--   - "Customer friction" = % of legitimate transactions blocked by the rule.
--   - "Expected loss if applied" = expected_loss sum from transactions the rule misses (unflagged).
--   - txn_count_24h is the rolling 24h count at transaction time (from int_fraud_signals).
--   - Results are simulation only; real-world results depend on rule enforcement latency.
with fraud_signals as (
    select * from {{ ref('int_fraud_signals') }}
),

rule_applied as (
    select
        transaction_id,
        customer_id,
        transaction_amount,
        txn_count_24h,
        is_fraud,
        is_suspicious,
        transaction_status,
        expected_loss,

        case when transaction_amount > 5000
            then 1 else 0
        end as rule_a_flag,

        case when transaction_amount > 3000 and txn_count_24h > 3
            then 1 else 0
        end as rule_b_flag
    from fraud_signals
),

rule_a as (
    select
        'Rule A: amount > 5000'                                         as rule_name,
        'A'                                                             as rule_id,
        count(transaction_id)                                           as total_transactions,
        sum(rule_a_flag)                                                as flagged_count,
        {{ safe_divide('sum(rule_a_flag)', 'count(transaction_id)') }}  as flag_rate,

        sum(case when rule_a_flag = 1 and is_fraud = 1 then 1 else 0 end)
                                                                        as fraud_caught,
        {{ safe_divide(
            'sum(case when rule_a_flag = 1 and is_fraud = 1 then 1 else 0 end)',
            'nullif(sum(is_fraud), 0)'
        ) }}                                                            as fraud_caught_pct,

        sum(case when rule_a_flag = 1 and is_fraud = 0 then 1 else 0 end)
                                                                        as false_positives,
        {{ safe_divide(
            'sum(case when rule_a_flag = 1 and is_fraud = 0 then 1 else 0 end)',
            'nullif(sum(rule_a_flag), 0)'
        ) }}                                                            as false_positive_rate,

        {{ safe_divide('sum(1 - rule_a_flag)', 'count(transaction_id)') }} as simulated_approval_rate,

        sum(case when rule_a_flag = 0 then expected_loss else 0 end)   as expected_loss_if_applied,

        {{ safe_divide(
            'sum(case when rule_a_flag = 1 and is_fraud = 0 then 1 else 0 end)',
            'nullif(sum(case when is_fraud = 0 then 1 else 0 end), 0)'
        ) }}                                                            as customer_friction_rate
    from rule_applied
),

rule_b as (
    select
        'Rule B: amount > 3000 AND velocity > 3 in 24h'                as rule_name,
        'B'                                                             as rule_id,
        count(transaction_id)                                           as total_transactions,
        sum(rule_b_flag)                                                as flagged_count,
        {{ safe_divide('sum(rule_b_flag)', 'count(transaction_id)') }}  as flag_rate,

        sum(case when rule_b_flag = 1 and is_fraud = 1 then 1 else 0 end)
                                                                        as fraud_caught,
        {{ safe_divide(
            'sum(case when rule_b_flag = 1 and is_fraud = 1 then 1 else 0 end)',
            'nullif(sum(is_fraud), 0)'
        ) }}                                                            as fraud_caught_pct,

        sum(case when rule_b_flag = 1 and is_fraud = 0 then 1 else 0 end)
                                                                        as false_positives,
        {{ safe_divide(
            'sum(case when rule_b_flag = 1 and is_fraud = 0 then 1 else 0 end)',
            'nullif(sum(rule_b_flag), 0)'
        ) }}                                                            as false_positive_rate,

        {{ safe_divide('sum(1 - rule_b_flag)', 'count(transaction_id)') }} as simulated_approval_rate,

        sum(case when rule_b_flag = 0 then expected_loss else 0 end)   as expected_loss_if_applied,

        {{ safe_divide(
            'sum(case when rule_b_flag = 1 and is_fraud = 0 then 1 else 0 end)',
            'nullif(sum(case when is_fraud = 0 then 1 else 0 end), 0)'
        ) }}                                                            as customer_friction_rate
    from rule_applied
)

select * from rule_a
union all
select * from rule_b
