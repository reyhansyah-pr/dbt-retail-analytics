"""Open the DuckDB browser UI on the project database (read-only).

Run from the project root:  python scripts/duckdb_ui.py
Stop it with Ctrl+C before running dbt, which needs write access to the file.
"""

import time

import duckdb

con = duckdb.connect()  # in-memory, so the UI can store its own state
con.sql("ATTACH 'retail_analytics.duckdb' AS retail_analytics (READ_ONLY)")
con.sql("USE retail_analytics")
con.sql("CALL start_ui()")
print("DuckDB UI running at http://localhost:4213  (Ctrl+C to stop)", flush=True)

try:
    while True:
        time.sleep(3600)
except KeyboardInterrupt:
    pass
