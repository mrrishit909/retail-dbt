-- One row per real invoice line: typed, the sheet overlap removed, exact repeats removed.
with source as (
    select * from {{ source('uci', 'online_retail_ii') }}
),

-- The 2009-2010 sheet also holds 1-9 Dec 2010, which the 2010-2011 sheet repeats line for line
-- (tests/assert_sheet_overlap_is_identical.sql). Keep the newer sheet's copy.
one_copy as (
    select * from source
    where not (sheet = 'Year 2009-2010' and invoice_date >= '2010-12-01')
),

typed as (
    select
        invoice,
        stock_code,
        nullif(trim(description), '')            as description,
        cast(quantity as integer)                as quantity,
        cast(invoice_date as timestamp)          as invoiced_at,
        cast(price as double)                    as unit_price,
        cast(customer_id as integer)             as customer_id,
        country
    from one_copy
)

select
    md5(concat_ws('|', invoice, stock_code, coalesce(description, ''), quantity, invoiced_at,
                  unit_price, coalesce(cast(customer_id as varchar), ''), country)) as line_id,
    *,
    quantity * unit_price as line_amount
from typed
-- The same item, quantity and price twice on one invoice at the same minute: treated as a double entry.
qualify row_number() over (
    partition by invoice, stock_code, description, quantity, invoiced_at, unit_price, customer_id, country
    order by invoice
) = 1
