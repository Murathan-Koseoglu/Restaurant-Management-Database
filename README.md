# Restaurant Management Database

[![tests](https://github.com/Murathan-Koseoglu/Restaurant-Management-Database/actions/workflows/tests.yml/badge.svg)](https://github.com/Murathan-Koseoglu/Restaurant-Management-Database/actions/workflows/tests.yml)
![MySQL](https://img.shields.io/badge/MySQL-8.0.16%2B-blue)
[![License: MIT](https://img.shields.io/badge/license-MIT-green)](LICENSE)

A MySQL database that connects everything a restaurant records: orders, menu, recipes, stock,
purchasing, reservations, deliveries and staff. Because the data is linked, one query can answer
questions that cross departments, such as which items earn the most or what has to be reordered today.

**19 tables · 24 foreign keys · 19 `CHECK` constraints · 9 additional indexes · 4 reporting views**

## Data model

```mermaid
erDiagram
    Person ||--o| Customer : "is a"
    Person ||--o| Staff : "is a"
    Staff ||--o| Manager : "is a"
    Staff ||--o| Chef : "is a"
    Staff ||--o| Waiter : "is a"
    Staff ||--o| DeliveryStaff : "is a"
    Staff ||--o| InventoryClerk : "is a"
    Customer ||--o{ Orders : places
    Waiter |o--o{ Orders : serves
    Chef |o--o{ Orders : prepares
    Restaurant_Table |o--o{ Orders : "ordered at"
    Orders ||--|{ Order_Line : contains
    Menu_Item ||--o{ Order_Line : "sold as"
    Menu_Item ||--o{ Recipe_Line : needs
    Ingredient ||--o{ Recipe_Line : "used in"
    Customer ||--o{ Reservation : makes
    Restaurant_Table ||--o{ Reservation : "reserved by"
    Orders ||--o| Delivery : "shipped as"
    DeliveryStaff ||--o{ Delivery : drives
    Supplier ||--o{ Ingredient : supplies
    Supplier ||--o{ Purchase_Order : receives
    InventoryClerk ||--o{ Purchase_Order : issues
    Purchase_Order ||--o{ PO_Line : contains
    Ingredient ||--o{ PO_Line : "ordered as"
```

Design decisions:

- **Supertype and subtypes.** `Person` holds the shared contact data, and `Customer`, `Staff` and the
  staff roles add their own attributes. Only a chef can be entered as the chef of an order, because the
  foreign key points to `Chef` and not to `Staff`.
- **Rules live in the database.** Status values, positive prices and quantities, table capacity and
  non-negative stock are enforced by constraints, whichever application writes the data.
- **Deliberate delete behavior.** Order lines disappear with their order (`CASCADE`), a supplier in use
  cannot be deleted (`RESTRICT`), and an order survives when its waiter leaves (`SET NULL`).
- **Price at the time of sale.** `Order_Line.LineSubtotal` is stored, so later price changes do not
  alter past revenue.

## Questions it answers

[`sql/analytics.sql`](sql/analytics.sql) contains the queries, from simple aggregation to a management
report built with CTEs, window functions and JSON aggregation. Two results from the sample data:

**What sells best?**

| menu_item | units_sold | revenue |
| --- | ---: | ---: |
| Margherita Pizza | 3 | 38.97 |
| Grilled Salmon | 2 | 37.98 |
| Caesar Salad | 2 | 17.98 |

**What has to be reordered?**

| ingredient | unit | stock | reorder level | status | supplier |
| --- | --- | ---: | ---: | --- | --- |
| Eggs | piece | 40 | 50 | REORDER | Dairy Distributors |
| Chicken Breast | kg | 18.5 | 6 | OK | Quality Meats Ltd. |

The other queries cover daily revenue, purchasing cost per supplier, customer spending and kitchen
preparation time. The views `v_daily_revenue`, `v_kitchen_order_queue`, `v_customer_order_history` and
`v_low_stock_alert` keep the most common ones ready to use.

## Run it

Requires MySQL 8.0.16 or newer. From the repository root:

```bash
mysql -u root -p < sql/restaurant_database.sql
mysql -u root -p --table < sql/analytics.sql
```

In MySQL Workbench, open and execute the two files in the same order. The first script creates the
database `RestaurantDB` and never drops anything, so it needs a server without an existing `RestaurantDB`.

## Tests

[`tests/run.sh`](tests/run.sh) loads the database into an empty server and checks that

- the sample data is consistent, for example that subtotals match prices and no meal is picked up before
  it is ready ([`tests/checks.sql`](tests/checks.sql)),
- the database rejects invalid changes, such as a negative price or an order without a customer,
- every analytics query runs.

GitHub Actions repeats this on MySQL 8.0 for every push.

## Scope and context

This is the database layer only, without a user interface, login or payment processing. All records are
fictional, and the indexes have not been benchmarked on large data.

Academic project for the course *Databases* in Industrial Engineering at Hochschule Bielefeld (HSBI),
winter semester 2025–2026. Released under the [MIT License](LICENSE).
