-- Of the customers who first bought in a month, what share bought again N months later?
with activity as (
    select distinct customer_id, invoice_month
    from {{ ref('fct_sales') }}
    where customer_id is not null
),

cohorts as (
    select customer_id, cohort_month from {{ ref('dim_customers') }}
),

joined as (
    select
        cohorts.cohort_month,
        date_diff('month', cohorts.cohort_month, activity.invoice_month) as months_since_first,
        activity.customer_id
    from activity
    join cohorts using (customer_id)
),

sizes as (
    select cohort_month, count(*) as cohort_size from cohorts group by 1
)

select
    joined.cohort_month,
    joined.months_since_first,
    sizes.cohort_size,
    count(*)                                  as active_customers,
    count(*) / sizes.cohort_size              as retention_rate,
    -- The data starts in Dec 2009, so that "cohort" is everyone already buying then, not new customers.
    joined.cohort_month = (select min(cohort_month) from cohorts) as is_data_start_cohort
from joined
join sizes using (cohort_month)
group by joined.cohort_month, joined.months_since_first, sizes.cohort_size
order by 1, 2
