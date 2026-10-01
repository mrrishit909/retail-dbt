-- One row per product sold, with its most common description.
select
    stock_code,
    mode(description)                     as description,
    min(invoiced_at)                      as first_sold_at,
    sum(quantity)                         as units,
    sum(revenue)                          as revenue,
    count(distinct invoice)               as orders
from {{ ref('fct_sales') }}
group by stock_code
