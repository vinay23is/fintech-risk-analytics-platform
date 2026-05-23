-- risk_band macro: returns Low / Medium / High label from a numeric risk score.
-- Usage: {{ risk_band('risk_score') }}
{% macro risk_band(score_col) %}
    case
        when {{ score_col }} >= 60 then 'High'
        when {{ score_col }} >= 30 then 'Medium'
        else 'Low'
    end
{% endmacro %}


-- merchant_risk_tier macro: returns tier label from a merchant risk score.
-- Usage: {{ merchant_risk_tier('merchant_risk_score') }}
{% macro merchant_risk_tier(score_col) %}
    case
        when {{ score_col }} >= 60 then 'High Risk'
        when {{ score_col }} >= 30 then 'Medium Risk'
        else 'Low Risk'
    end
{% endmacro %}
