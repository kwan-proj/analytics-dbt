{{ config(
    materialized='table',
    partition_by={
      "field": "booking_date",
      "data_type": "date",
      "granularity": "day"
    },
    cluster_by=["country_code"]
) }}

with bookings as (
    select * from {{ ref('fct_bookings') }}
),

aggregated as (
    select
        booking_date,
        country_code,
        count(booking_id) as total_bookings,
        countif(booking_status = 'confirmed') as confirmed_bookings,
        countif(booking_status = 'completed') as completed_bookings,
        countif(is_cancelled) as cancelled_bookings,
        countif(booking_status = 'pending') as pending_bookings,
        round(safe_divide(countif(is_cancelled), count(booking_id)), 4) as cancellation_rate,
        sum(num_guests) as total_guests,
        round(avg(lead_time_days), 2) as avg_lead_time_days,
        round(avg(length_of_stay_days), 2) as avg_length_of_stay_days,
        coalesce(sum(gross_amount_usd), 0) as gross_revenue_usd,
        coalesce(sum(net_amount_usd), 0) as net_revenue_usd,
        coalesce(sum(discount_amount_usd), 0) as total_discount_usd
    from bookings
    group by
        booking_date,
        country_code
),

final as (
    select
        cast(booking_date as date) as booking_date,
        cast(country_code as string) as country_code,
        cast(total_bookings as int64) as total_bookings,
        cast(confirmed_bookings as int64) as confirmed_bookings,
        cast(completed_bookings as int64) as completed_bookings,
        cast(cancelled_bookings as int64) as cancelled_bookings,
        cast(pending_bookings as int64) as pending_bookings,
        cast(cancellation_rate as float64) as cancellation_rate,
        cast(total_guests as int64) as total_guests,
        cast(avg_lead_time_days as float64) as avg_lead_time_days,
        cast(avg_length_of_stay_days as float64) as avg_length_of_stay_days,
        cast(gross_revenue_usd as numeric) as gross_revenue_usd,
        cast(net_revenue_usd as numeric) as net_revenue_usd,
        cast(total_discount_usd as numeric) as total_discount_usd
    from aggregated
)

select * from final
