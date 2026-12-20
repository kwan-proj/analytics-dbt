-- Net revenue in USD should always be less than or equal to gross revenue
select
    booking_date,
    country_code,
    gross_revenue_usd,
    net_revenue_usd
from {{ ref('mart_funnel_daily') }}
where net_revenue_usd > gross_revenue_usd
