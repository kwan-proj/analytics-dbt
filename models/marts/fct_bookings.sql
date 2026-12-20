{{ config(
    materialized='table',
    partition_by={
      "field": "check_in_date",
      "data_type": "date",
      "granularity": "day"
    },
    cluster_by=["country_code", "booking_status"]
) }}

with lifecycle as (
    select * from {{ ref('int_booking_lifecycle') }}
),

final as (
    select
        cast(booking_id as string) as booking_id,
        cast(user_id as string) as user_id,
        cast(property_id as string) as property_id,
        cast(property_name as string) as property_name,
        cast(property_type as string) as property_type,
        cast(country_code as string) as country_code,
        cast(city as string) as city,
        cast(booking_status as string) as booking_status,
        cast(booking_created_at as timestamp) as booking_created_at,
        cast(booking_date as date) as booking_date,
        cast(check_in_date as date) as check_in_date,
        cast(check_out_date as date) as check_out_date,
        cast(num_guests as int64) as num_guests,
        cast(length_of_stay_days as int64) as length_of_stay_days,
        cast(lead_time_days as int64) as lead_time_days,
        cast(currency as string) as currency,
        cast(rate_to_usd as numeric) as rate_to_usd,
        cast(gross_amount_local as numeric) as gross_amount_local,
        cast(discount_amount_local as numeric) as discount_amount_local,
        cast(net_amount_local as numeric) as net_amount_local,
        cast(gross_amount_usd as numeric) as gross_amount_usd,
        cast(discount_amount_usd as numeric) as discount_amount_usd,
        cast(net_amount_usd as numeric) as net_amount_usd,
        cast(cancellation_timestamp as timestamp) as cancellation_timestamp,
        cast(is_cancelled as bool) as is_cancelled,
        cast(lifecycle_stage as string) as lifecycle_stage
    from lifecycle
)

select * from final
