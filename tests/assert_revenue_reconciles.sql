-- The monthly mart, the fact table and the classified lines must agree on total sales to the penny.
with totals as (
    select
        (select sum(revenue) from {{ ref('fct_sales') }})                                         as fact,
        (select sum(revenue) from {{ ref('mart_monthly_revenue') }})                               as monthly,
        (select sum(line_amount) from {{ ref('int_invoice_lines_classified') }} where line_type = 'sale') as lines,
        (select sum(revenue) from {{ ref('dim_customers') }})                                      as customers,
        (select sum(revenue) from {{ ref('fct_sales') }} where customer_id is not null)            as known
)
select * from totals
where abs(fact - monthly) > 0.005 or abs(fact - lines) > 0.005 or abs(customers - known) > 0.005
