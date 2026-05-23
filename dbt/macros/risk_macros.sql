-- safe_divide: portable null-safe division that returns 0 on divide-by-zero.
-- Works in DuckDB and Snowflake. Replaces Snowflake-only DIV0().
-- Usage: {{ safe_divide('numerator_expr', 'denominator_expr') }}
{% macro safe_divide(numerator, denominator) %}
    case
        when ({{ denominator }}) = 0 or ({{ denominator }}) is null then 0
        else ({{ numerator }}) / ({{ denominator }})
    end
{% endmacro %}


-- risk_band: Low / Medium / High label from a numeric risk score (0–100).
{% macro risk_band(score_col) %}
    case
        when {{ score_col }} >= 60 then 'High'
        when {{ score_col }} >= 30 then 'Medium'
        else 'Low'
    end
{% endmacro %}


-- merchant_risk_tier: risk tier label from a merchant risk score (0–100).
{% macro merchant_risk_tier(score_col) %}
    case
        when {{ score_col }} >= 60 then 'High Risk'
        when {{ score_col }} >= 30 then 'Medium Risk'
        else 'Low Risk'
    end
{% endmacro %}
