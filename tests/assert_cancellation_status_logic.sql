-- Bookings marked as cancelled must have is_cancelled = true and a non-null cancellation_timestamp
select
    booking_id,
    booking_status,
    is_cancelled,
    cancellation_timestamp
from {{ ref('fct_bookings') }}
where booking_status = 'cancelled' and (not is_cancelled or cancellation_timestamp is null)
