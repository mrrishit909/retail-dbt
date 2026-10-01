-- The two Excel sheets both hold 1-9 Dec 2010. Staging keeps one copy; that is only safe if the copies match.
-- Returns any line (with its count) that is not the same in both sheets.
with src as (
    select * from {{ source('uci', 'online_retail_ii') }}
    where invoice_date >= '2010-12-01' and invoice_date < '2010-12-10'
),
old_sheet as (
    select invoice, stock_code, description, quantity, invoice_date, price, customer_id, country, count(*) as n
    from src where sheet = 'Year 2009-2010' group by all
),
new_sheet as (
    select invoice, stock_code, description, quantity, invoice_date, price, customer_id, country, count(*) as n
    from src where sheet = 'Year 2010-2011' group by all
)
(select * from old_sheet except select * from new_sheet)
union all
(select * from new_sheet except select * from old_sheet)
