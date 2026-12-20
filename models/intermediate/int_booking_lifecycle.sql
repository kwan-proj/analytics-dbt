with bookings as (
    select * from {{ ref('stg_bookings') }}
),

properties as (
    select * from {{ ref('stg_properties') }}
),

fx_rates as (
    select * from {{ ref('stg_fx_rates') }}
),

joined as (
    select
        b.booking_id,
        b.user_id,
        b.property_id,
        p.property_name,
        p.property_type,
        p.country_code,
        p.city,
        p.star_rating,
        b.booking_status,
        b.booking_created_at,
        b.booking_date,
        b.check_in_date,
        b.check_out_date,
        b.num_guests,
        date_diff(b.check_out_date, b.check_in_date, day) as length_of_stay_days,
        date_diff(b.check_in_date, b.booking_date, day) as lead_time_days,
        b.currency,
        case
            when b.currency = 'USD' then 1.0
            else fx.rate_to_usd
        end as rate_to_usd,
        b.gross_amount_local,
        b.discount_amount_local,
        b.net_amount_local,
        b.cancellation_timestamp,
        case
            when b.booking_status = 'cancelled' or b.cancellation_timestamp is not null then true
            else false
        end as is_cancelled,
        case
            when b.booking_status = 'cancelled' or b.cancellation_timestamp is not null then 'cancelled'
            when b.booking_status = 'completed' then 'completed'
            when b.booking_status = 'confirmed' then 'confirmed'
            else 'pending'
        end as lifecycle_stage
    from bookings as b
    left join properties as p
        on b.property_id = p.property_id
    left join fx_rates as fx
        on b.currency = fx.currency
        and b.booking_date = fx.rate_date
),

final as (
    select
        booking_id,
        user_id,
        property_id,
        property_name,
        property_type,
        country_code,
        city,
        star_rating,
        booking_status,
        booking_created_at,
        booking_date,
        check_in_date,
        check_out_date,
        num_guests,
        length_of_stay_days,
        lead_time_days,
        currency,
        rate_to_usd,
        gross_amount_local,
        discount_amount_local,
        net_amount_local,
        round(gross_amount_local * rate_to_usd, 2) as gross_amount_usd,
        round(discount_amount_local * rate_to_usd, 2) as discount_amount_usd,
        round(net_amount_local * rate_to_usd, 2) as net_amount_usd,
        cancellation_timestamp,
        is_cancelled,
        lifecycle_stage
    from joined
)

select * from final
