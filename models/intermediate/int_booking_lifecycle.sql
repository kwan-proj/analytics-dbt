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
        coalesce(fx.rate_to_usd, 1.0) as rate_to_usd,
        b.gross_amount_local,
        b.discount_amount_local,
        b.net_amount_local,
        round(b.gross_amount_local * coalesce(fx.rate_to_usd, 1.0), 2) as gross_amount_usd,
        round(b.discount_amount_local * coalesce(fx.rate_to_usd, 1.0), 2) as discount_amount_usd,
        round(b.net_amount_local * coalesce(fx.rate_to_usd, 1.0), 2) as net_amount_usd,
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
)

select * from joined
