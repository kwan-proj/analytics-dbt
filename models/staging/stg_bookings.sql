with source as (
    select * from {{ ref('bookings_raw') }}
),

renamed as (
    select
        cast(booking_id as string) as booking_id,
        cast(user_id as string) as user_id,
        cast(property_id as string) as property_id,
        lower(trim(cast(booking_status as string))) as booking_status,
        cast(booking_created_at as timestamp) as booking_created_at,
        cast(booking_created_at as date) as booking_date,
        cast(check_in_date as date) as check_in_date,
        cast(check_out_date as date) as check_out_date,
        cast(num_guests as int64) as num_guests,
        upper(trim(cast(currency as string))) as currency,
        cast(gross_amount_local as numeric) as gross_amount_local,
        coalesce(cast(discount_amount_local as numeric), 0) as discount_amount_local,
        cast(gross_amount_local as numeric) - coalesce(cast(discount_amount_local as numeric), 0) as net_amount_local,
        cast(cancellation_timestamp as timestamp) as cancellation_timestamp
    from source
)

select * from renamed
