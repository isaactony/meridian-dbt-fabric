"""
Fill the raw.landing_* tables of a SQL Server from the CSV files in data/.

Fabric Warehouse does this with COPY INTO. A SQL Server container cannot read OneLake, so the CI run
uses this script for the copy and the same dbt macros for everything after it.

    python scripts/fill_landing.py raw
    python scripts/fill_landing.py --create-database
"""
import csv
import glob
import os
import sys

import mssql_python

ROOT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "data")
TABLES = ["customers", "products", "stores", "orders", "order_lines", "returns", "sales_targets"]


def connect(database):
    return mssql_python.connect(
        f"Server=localhost,1433;Database={database};UID=sa;PWD={os.environ['CI_SQL_PASSWORD']};"
        "Encrypt=yes;TrustServerCertificate=yes;", autocommit=True)


def create_database():
    # the same collation as a Fabric Warehouse, so upper and lower case are different here too
    connect("master").cursor().execute(
        "if db_id('meridian') is null create database meridian collate Latin1_General_100_BIN2_UTF8")


def fill(folder):
    cur = connect("meridian").cursor()
    for table in TABLES:
        rows = []
        for path in sorted(glob.glob(os.path.join(ROOT, folder, f"{table}*.csv"))):
            with open(path, newline="", encoding="utf-8") as f:
                rows += [tuple(v or None for v in r) for r in list(csv.reader(f))[1:]]
        cur.execute(f"truncate table raw.landing_{table}")
        if rows:
            cur.bulkcopy(f"raw.landing_{table}", rows)
        print(f"{folder}/{table}: {len(rows)}")


if __name__ == "__main__":
    create_database() if sys.argv[1] == "--create-database" else fill(sys.argv[1])
