-- One row per known customer with at least one sale: when they started, how often and how much they buy, RFM segment.
-- Monetary value is net of the customer's own cancellations, so an order placed and cancelled scores nothing.
with sales as (
    select * from {{ ref('fct_sales') }} where customer_id is not null
),

cancelled as (
    select customer_id, -sum(line_amount) as cancelled_value
    from {{ ref('int_invoice_lines_classified') }}
    where line_type = 'cancellation' and customer_id is not null
    group by customer_id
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

with_net as (
    select
        per_customer.*,
        coalesce(cancelled.cancelled_value, 0)                as cancelled_value,
        revenue - coalesce(cancelled.cancelled_value, 0)      as net_revenue
    from per_customer
    left join cancelled using (customer_id)
),

scored as (
    select
        with_net.*,
        cast(date_trunc('month', first_purchase_at) as date)  as cohort_month,
        date_diff('day', last_purchase_at, last_day.as_of)    as days_since_last_purchase,
        ntile(5) over (order by last_purchase_at)             as r_score,   -- 5 = bought most recently
        ntile(5) over (order by orders, net_revenue)          as f_score,   -- 5 = most orders
        ntile(5) over (order by net_revenue)                  as m_score    -- 5 = spent most, after cancellations
    from with_net, last_day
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
