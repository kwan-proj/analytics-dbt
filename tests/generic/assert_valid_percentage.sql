{% test assert_valid_percentage(model, column_name) %}
select
    {{ column_name }} as invalid_value
from {{ model }}
where {{ column_name }} < 0.0 or {{ column_name }} > 1.0
{% endtest %}
