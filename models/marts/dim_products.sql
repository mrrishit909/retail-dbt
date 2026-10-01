-- One row per product sold, with its most common description. Ranked on net revenue: gross sales minus
-- cancellations of the same product (one 80,995-unit order on 9 Dec 2011 was cancelled 12 minutes later).
with sales as (
    select
        stock_code,
        mode(description)                     as description,
        min(invoiced_at)                      as first_sold_at,
        sum(quantity)                         as units,
        sum(revenue)                          as revenue,
        count(distinct invoice)               as orders
    from {{ ref('fct_sales') }}
    group by stock_code
),

cancelled as (
    select stock_code, -sum(line_amount) as cancelled_value, -sum(quantity) as cancelled_units
    from {{ ref('int_invoice_lines_classified') }}
    where line_type = 'cancellation' and stock_kind = 'product'
    group by stock_code
)

select
    sales.*,
    coalesce(cancelled.cancelled_units, 0)                    as cancelled_units,
    coalesce(cancelled.cancelled_value, 0)                    as cancelled_value,
    sales.revenue - coalesce(cancelled.cancelled_value, 0)    as net_revenue
from sales
left join cancelled using (stock_code)
