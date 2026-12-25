#!/usr/bin/env bash
# Loads the database into an EMPTY MySQL server and checks it.
# Connection options are passed on to mysql, e.g.: tests/run.sh -h 127.0.0.1 -u root
set -euo pipefail
cd "$(dirname "$0")/.."
db() { "${MYSQL:-mysql}" "$@"; }

db "$@" < sql/restaurant_database.sql
echo "ok    schema and sample data load"

problems=$(db "$@" --table < tests/checks.sql)
if [[ -n "$problems" ]]; then echo "$problems"; echo "FAIL  sample data"; exit 1; fi
echo "ok    sample data is consistent"

must_fail() {
  if db "$@" 2>/dev/null; then echo "FAIL  accepted: $what"; exit 1; fi
  echo "ok    rejects $what"
}
what="a negative price";          must_fail "$@" RestaurantDB -e "UPDATE Menu_Item SET Price = -1 WHERE Item_ID = 1"
what="an unknown order status";   must_fail "$@" RestaurantDB -e "UPDATE Orders SET Status = 'Lost' WHERE Order_ID = 1"
what="an order for no customer";  must_fail "$@" RestaurantDB -e "INSERT INTO Orders (OrderDateTime, Type, Customer_ID) VALUES (NOW(), 'Online', 999)"
what="a duplicate e-mail";        must_fail "$@" RestaurantDB -e "UPDATE Person SET Email = 'emily.d@email.com' WHERE Person_ID = 1"
what="deleting a supplier in use"; must_fail "$@" RestaurantDB -e "DELETE FROM Supplier WHERE Supplier_ID = 1"

db "$@" --table < sql/analytics.sql > /dev/null
echo "ok    every analytics query runs"
