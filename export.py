"""Step 5: export the marts the write-up quotes (results/*.csv) and a shareable copy of the dbt docs site.

    DBT_PROFILES_DIR=. ./venv/bin/dbt build && DBT_PROFILES_DIR=. ./venv/bin/dbt docs generate --static
    ./venv/bin/python export.py

docs/index.html is dbt's single-file docs site (lineage graph, every model, column and test), with the local
project path removed.
"""
from pathlib import Path

import duckdb

HERE = Path(__file__).parent
QUERIES = {
    "monthly_revenue": "select * from main.mart_monthly_revenue order by month",
    "cohort_retention": "select * from main.mart_cohort_retention order by cohort_month, months_since_first",
    "segments": """select segment, count(*) as customers, sum(net_revenue) as net_revenue,
                          count(*) / sum(count(*)) over () as customer_share, sum(net_revenue) / sum(sum(net_revenue)) over () as revenue_share
                   from main.dim_customers group by 1 order by net_revenue desc""",
    "line_types": """select line_type, count(*) as lines, sum(line_amount) as amount
                     from main.int_invoice_lines_classified group by 1 order by lines desc""",
    "top_products": "select * from main.dim_products order by net_revenue desc limit 20",
}


def main():
    con = duckdb.connect(str(HERE / "retail.duckdb"), read_only=True)
    (HERE / "results").mkdir(exist_ok=True)
    for name, sql in QUERIES.items():
        con.execute(f"copy ({sql}) to '{HERE / 'results' / (name + '.csv')}' (header)")
    html = (HERE / "target" / "static_index.html").read_text()
    (HERE / "docs").mkdir(exist_ok=True)
    (HERE / "docs" / "index.html").write_text(html.replace(str(HERE), "retail-dbt"))
    print(f"results/: {', '.join(QUERIES)}; docs/index.html ({len(html) / 1e6:.1f} MB)")


if __name__ == "__main__":
    main()
