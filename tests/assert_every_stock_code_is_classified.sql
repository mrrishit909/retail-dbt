-- A stock code that is neither a 5-digit product, a DCGS product, nor listed in seeds/stock_code_kinds.csv
-- would silently be counted as a sale. Fails until someone classifies it.
select distinct stock_code
from {{ ref('int_invoice_lines_classified') }}
where stock_kind is null
