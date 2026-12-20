with source as (
    select * from {{ ref('properties') }}
),

renamed as (
    select
        cast(property_id as string) as property_id,
        trim(cast(property_name as string)) as property_name,
        trim(cast(property_type as string)) as property_type,
        upper(trim(cast(country_code as string))) as country_code,
        trim(cast(city as string)) as city,
        cast(star_rating as float64) as star_rating,
        cast(is_active as bool) as is_active,
        cast(created_at as timestamp) as created_at
    from source
)

select * from renamed
