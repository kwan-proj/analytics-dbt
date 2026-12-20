with source as (
    select * from {{ ref('fx_rates') }}
),

renamed as (
    select
        cast(rate_date as date) as rate_date,
        upper(trim(cast(currency as string))) as currency,
        cast(rate_to_usd as numeric) as rate_to_usd
    from source
)

select * from renamed
