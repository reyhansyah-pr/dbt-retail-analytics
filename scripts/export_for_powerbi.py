"""Export the dbt marts to Parquet so Power BI can read them.

Power BI has no built-in DuckDB connector, so after `dbt build` this script
writes each mart to powerbi/data/<table>.parquet. On Snowflake or BigQuery
you'd skip this and connect Power BI to the warehouse directly.

Usage:  python scripts/export_for_powerbi.py
"""

from pathlib import Path

import duckdb

ROOT = Path(__file__).resolve().parent.parent
DB = ROOT / "retail_analytics.duckdb"
OUT = ROOT / "powerbi" / "data"

TABLES = [
    "fct_sales_monthly_by_region",
    "fct_orders",
    "fct_order_lines",
    "dim_customers",
    "dim_products",
    "dim_date",
]


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    con = duckdb.connect(str(DB), read_only=True)
    schema = con.sql(
        "select table_schema from information_schema.tables "
        "where table_name = 'fct_orders' and table_schema like '%marts'"
    ).fetchone()[0]
    for table in TABLES:
        target = OUT / f"{table}.parquet"
        # Power BI handles doubles more reliably than high-precision decimals.
        columns = ", ".join(
            f"cast({name} as double) as {name}" if dtype.startswith("DECIMAL") else name
            for name, dtype, *_ in con.sql(f"describe {schema}.{table}").fetchall()
        )
        con.sql(
            f"copy (select {columns} from {schema}.{table}) "
            f"to '{target.as_posix()}' (format parquet, compression zstd)"
        )
        rows = con.sql(f"select count(*) from {schema}.{table}").fetchone()[0]
        print(f"  {table}: {rows:,} rows -> {target.relative_to(ROOT)}")


if __name__ == "__main__":
    main()
