-- Only non-sensitive attributes; raw payload also holds passwords, SSNs and card data.
select
    id                                          as user_id,
    payload:firstName::string                   as first_name,
    payload:lastName::string                    as last_name,
    payload:email::string                       as email,
    payload:gender::string                      as gender,
    payload:age::number                         as age,
    payload:address:city::string                as city,
    payload:address:state::string               as state,
    payload:address:country::string             as country,
    ingested_at
from {{ source('retailstore', 'raw_users') }}
