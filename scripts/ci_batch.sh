#!/usr/bin/env bash
# One day in CI: fill the landing tables, register the batch, build and test everything.
set -euo pipefail
dbt run-operation prepare_raw
python scripts/fill_landing.py "$1"
dbt run-operation load_batch --args "{folder: $1, copy: false}"
dbt build
