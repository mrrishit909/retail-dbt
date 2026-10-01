-- By definition every customer is active in their first month.
select * from {{ ref('mart_cohort_retention') }}
where months_since_first = 0 and (active_customers <> cohort_size or retention_rate <> 1)
