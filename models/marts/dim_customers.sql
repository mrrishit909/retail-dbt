-- One row per known customer with at least one sale: when they started, how often and how much they buy, RFM segment.
with sales as (
    select * from {{ ref('fct_sales') }} where customer_id is not null
),

last_day as (
    select max(invoiced_at) as as_of from {{ ref('fct_sales') }}
),

per_customer as (
    select
        customer_id,
        min(invoiced_at)                                      as first_purchase_at,
        max(invoiced_at)                                      as last_purchase_at,
        count(distinct invoice)                               as orders,
        sum(revenue)                                          as revenue,
        mode(country)                                         as country
    from sales
    group by customer_id
),

scored as (
    select
        per_customer.*,
        cast(date_trunc('month', first_purchase_at) as date)  as cohort_month,
        date_diff('day', last_purchase_at, last_day.as_of)    as days_since_last_purchase,
        ntile(5) over (order by last_purchase_at)             as r_score,   -- 5 = bought most recently
        ntile(5) over (order by orders, revenue)              as f_score,   -- 5 = most orders
        ntile(5) over (order by revenue)                      as m_score    -- 5 = spent most
    from per_customer, last_day
)

select
    *,
    case
        when r_score >= 4 and f_score >= 4                    then 'Champions'
        when r_score >= 3 and f_score >= 3                    then 'Loyal'
        when r_score >= 4                                     then 'New or returning'
        when r_score = 3                                      then 'Needs attention'
        when f_score >= 3                                     then 'At risk'
        else 'Lost'
    end as segment
from scored
