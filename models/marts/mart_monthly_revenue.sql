-- The month-by-month view a manager asks for first.
with sales as (
    select * from {{ ref('fct_sales') }}
),

cancelled as (
    select cast(date_trunc('month', invoiced_at) as date) as month, -sum(line_amount) as cancelled_value
    from {{ ref('int_invoice_lines_classified') }}
    where line_type = 'cancellation'      -- every C-invoice line: some reversals use a manual line (stock code M)
    group by 1
),

firsts as (
    select cohort_month as month, count(*) as new_customers from {{ ref('dim_customers') }} group by 1
),

monthly as (
    select
        invoice_month                                         as month,
        sum(revenue)                                          as revenue,
        count(distinct invoice)                               as orders,
        count(distinct customer_id)                           as known_customers,
        sum(case when customer_id is null then revenue else 0 end) / sum(revenue) as guest_revenue_share
    from sales
    group by 1
)

select
    monthly.*,
    revenue / orders                                          as avg_order_value,
    coalesce(firsts.new_customers, 0)                         as new_customers,
    coalesce(cancelled.cancelled_value, 0)                    as cancelled_value,
    coalesce(cancelled.cancelled_value, 0) / revenue          as cancelled_share,
    revenue - coalesce(cancelled.cancelled_value, 0)          as net_revenue,       -- revenue itself is gross sales
    month = (select max(invoice_month) from sales)            as is_partial_month   -- data ends 9 Dec 2011
from monthly
left join firsts using (month)
left join cancelled using (month)
order by month
