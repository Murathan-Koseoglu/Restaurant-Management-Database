# Restaurant Management Database System

**MySQL 8 · Relational Database Design · SQL Analytics · Restaurant Operations**

An academic database engineering project developed for the **Databases** course in Industrial Engineering at **Hochschule Bielefeld (HSBI)** during the winter semester 2025–2026.

The project designs a unified relational data model for restaurant operations and demonstrates how structured SQL queries can support operational monitoring and business decisions across sales, procurement, inventory, reservations, and delivery services.

## Project Objective

Restaurant processes generate related data across different functions: customer orders depend on menu items, recipes consume ingredients, replenishment requires suppliers, and deliveries and reservations involve customers and staff. Separating these records makes consistent reporting difficult.

The objective was to model these relationships in a centralized **MySQL database**, populate it with realistic **fictional sample records**, and develop queries that turn operational data into interpretable management indicators.

## Implemented Functionality

| Business area | Database capabilities |
| --- | --- |
| **Order management** | Dine-in, online and takeaway orders; order lines; preparation timestamps; order statuses |
| **Menu and recipes** | Menu item catalog; ingredient requirements per recipe |
| **Inventory** | Ingredient stock, reorder levels and suppliers |
| **Procurement** | Supplier purchase orders with ingredient line items and quantities |
| **Reservations** | Customer reservations, party sizes, restaurant tables and table status |
| **Delivery** | Delivery assignments, status tracking and event timestamps |
| **Customers and staff** | Customer records, loyalty points and specialized employee roles |
| **Business analytics** | Revenue, sales mix, best-selling products, customer spend, preparation time, stock and purchasing costs |

## Database Design

The implementation contains **19 relational tables** connected by primary and foreign keys. Its data model includes:

- A `Person` supertype linked to `Customer` and `Staff`, with specialized staff-role tables.
- `Orders` and `Order_Line` for transactions and their associated menu items.
- `Menu_Item`, `Recipe_Line` and `Ingredient` for product–ingredient relationships.
- `Supplier`, `Purchase_Order` and `PO_Line` for purchasing and replenishment.
- `Reservation`, `Restaurant_Table` and `Delivery` for customer-facing operations.

```mermaid
erDiagram
    Person ||--o| Customer : profile
    Person ||--o| Staff : employment
    Customer ||--o{ Orders : places
    Orders ||--o{ Order_Line : contains
    Menu_Item ||--o{ Order_Line : sold_as
    Menu_Item ||--o{ Recipe_Line : requires
    Ingredient ||--o{ Recipe_Line : used_in
    Supplier ||--o{ Ingredient : supplies
    Customer ||--o{ Reservation : makes
    Restaurant_Table ||--o{ Reservation : assigned_to
    Orders ||--o| Delivery : may_require
    Supplier ||--o{ Purchase_Order : receives
    Purchase_Order ||--o{ PO_Line : contains
    Ingredient ||--o{ PO_Line : purchased_as
```

The SQL implementation also defines **24 foreign-key relationships**, **19 `CHECK` constraints**, **14 explicit indexes**, and **four reusable reporting views**. The diagram shows selected relationships rather than every staff-role and operational link.

## Business Process Integration

The database design links operational data across two core restaurant processes:

- **Order-to-Delivery:** `Customer`, `Orders`, `Order_Line` and, where applicable, `Delivery` connect customer demand with order records, preparation timestamps and delivery status. These relationships enable reporting on order fulfillment, preparation times and delivery performance.
- **Procurement & Inventory:** `Supplier`, `Purchase_Order`, `PO_Line`, `Ingredient` and `Recipe_Line` connect supplier purchasing, ingredient stock levels and menu-item requirements. They provide a data foundation for monitoring replenishment needs and purchasing costs.

This cross-functional model demonstrates **business process-oriented database design**: operational events and related records can be analyzed together rather than in isolation. It is a data model for process visibility, **not** a BPMN workflow engine or an automated process execution system.

## SQL Engineering and Analytics

**Database implementation:** [`sql/restaurant_database.sql`](sql/restaurant_database.sql)

Defines the schema, relationships and constraints; inserts demonstration data; creates indexes; and exposes reporting views. The script targets **MySQL 8.0.16+** and uses InnoDB.

**Business analytics:** [`sql/analytics.sql`](sql/analytics.sql)

Demonstrates business-oriented queries for:

- Daily revenue and average order value from paid orders.
- Product sales ranked by quantities and sales value.
- Ingredient stock compared against replenishment thresholds.
- Supplier purchase-order expenditure.
- Customer spending and paid-order counts.
- Recorded order-preparation times.
- A consolidated restaurant report based on **CTEs**, **`ROW_NUMBER()`**, aggregate functions and **JSON aggregation**.

Four reporting views are available: `v_daily_revenue`, `v_kitchen_order_queue`, `v_customer_order_history` and `v_low_stock_alert`.

## Technology and Methods

| Area | Tools and techniques |
| --- | --- |
| Database engine | MySQL 8.0.16+, InnoDB |
| Data modeling | Relational modeling, subtype tables, junction tables |
| Data integrity | Primary keys, foreign keys, unique indexes, `CHECK` constraints |
| Querying | `JOIN`, grouping, aggregate functions, subqueries, CTEs, window functions |
| Analytical output | Revenue metrics, operational KPIs, JSON aggregation |
| Indexing | Single-column and composite indexes for common access patterns |

## Running the Database

**Requirements:** MySQL Server 8.0.16+ and a SQL client such as MySQL Workbench.

Run the scripts in this order from the repository root:

```bash
mysql -u root -p < sql/restaurant_database.sql
mysql -u root -p < sql/analytics.sql
```

Alternatively, open and execute each SQL file in **MySQL Workbench**, starting with `restaurant_database.sql`.

The first script creates the `RestaurantDB` database if needed, defines the database objects, and inserts fictional sample records. It is designed for a **new or empty** database: it does not drop existing tables, and running it again over an already populated schema can cause errors. The second script runs the analytical queries against the populated database.

## Demonstration Dataset

The supplied SQL script includes fictional sample records representing **9 people**, **10 menu items**, **12 ingredients**, **7 orders**, **4 reservations**, **3 purchase orders**, and **3 delivery records**. These demonstrate relational behavior and example reporting scenarios; they are **not actual restaurant business results**.

## Project Scope

This is a **database-level academic prototype**, not a deployed restaurant management application. It does not include an interactive application interface, payment processing, user authentication, automated business workflows, or per-user access enforcement. Reporting views provide reusable queries, not role-based permissions. The proposed indexes have not been benchmarked against production-scale data.

**Academic context:** Group project · Industrial Engineering · Hochschule Bielefeld (HSBI) · Winter semester 2025–2026.
