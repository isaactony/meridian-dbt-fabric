#!/usr/bin/env bash
# Sends a file whose orders point at customers that do not exist. The build has to fail on the orphan
# test and skip the snapshots and the facts, and the table has to stay as it was.
set -uo pipefail
dir=data/incoming/2026-01-04
mkdir -p "$dir"
printf 'order_id,order_date,customer_id,store_id,channel,payment_method,order_status,shipping_fee\n' > "$dir/orders.csv"
printf 'order_id,line_number,product_id,quantity,unit_price,discount_pct\n' > "$dir/order_lines.csv"
for i in $(seq 20); do
  echo "SX$i,2026-01-04,NOBODY$i,ST001,Store,Card,Completed,0.00" >> "$dir/orders.csv"
  echo "SX$i,1,P0001,1,10.00,0.00" >> "$dir/order_lines.csv"
done
if scripts/ci_batch.sh incoming/2026-01-04 | tee bad.log; then echo "the bad batch was accepted"; exit 1; fi
grep -q "FAIL 1 orphan_orders_below_limit" bad.log || { echo "it failed for another reason"; exit 1; }
grep -q "SKIP relation .*fact_sales" bad.log || { echo "fact_sales was not skipped"; exit 1; }
rm -r "$dir"
set -e
dbt run-operation remove_batch --args '{folder: incoming/2026-01-04}'
dbt build
echo "stopped, removed and healthy again"
