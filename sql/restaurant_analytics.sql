-- RestaurantDB analytical SQL portfolio queries (MySQL 8.0+)
-- Run AFTER sql/restaurant_database.sql.
USE RestaurantDB;

-- 1) Daily revenue: COUNT(DISTINCT) avoids counting individual order lines as orders.
SELECT DATE(o.OrderDateTime) AS sales_date,
       COUNT(DISTINCT o.Order_ID) AS paid_orders,
       ROUND(SUM(ol.LineSubtotal), 2) AS revenue,
       ROUND(SUM(ol.LineSubtotal) / COUNT(DISTINCT o.Order_ID), 2) AS avg_order_value
FROM Orders o
JOIN Order_Line ol ON ol.Order_ID = o.Order_ID
WHERE o.Status = 'Paid'
GROUP BY DATE(o.OrderDateTime)
ORDER BY sales_date DESC;

-- 2) Best-selling menu items on paid orders only.
SELECT mi.Name AS menu_item,
       SUM(ol.Quantity) AS units_sold,
       ROUND(SUM(ol.LineSubtotal), 2) AS revenue
FROM Orders o
JOIN Order_Line ol ON ol.Order_ID = o.Order_ID
JOIN Menu_Item mi ON mi.Item_ID = ol.Item_ID
WHERE o.Status = 'Paid'
GROUP BY mi.Item_ID, mi.Name
ORDER BY units_sold DESC, revenue DESC;

-- 3) Ingredient stock compared against item-specific reorder levels.
-- The current demonstration data may have no low-stock items.
SELECT i.Name AS ingredient, i.Unit,
       i.CurrentStock, i.ReorderLevel,
       CASE WHEN i.CurrentStock <= i.ReorderLevel
            THEN 'REORDER' ELSE 'OK' END AS stock_status,
       s.Name AS supplier
FROM Ingredient i
JOIN Supplier s ON s.Supplier_ID = i.Supplier_ID
ORDER BY (i.CurrentStock <= i.ReorderLevel) DESC, i.Name;

-- 4) Purchase expenditure grouped by supplier.
SELECT s.Name AS supplier,
       COUNT(DISTINCT po.PO_ID) AS purchase_orders,
       ROUND(SUM(pol.Quantity_Ordered * pol.Unit_Cost), 2) AS ordered_value
FROM Purchase_Order po
JOIN Supplier s ON s.Supplier_ID = po.Supplier_ID
JOIN PO_Line pol ON pol.PO_ID = po.PO_ID
GROUP BY s.Supplier_ID, s.Name
ORDER BY ordered_value DESC;

-- 5) Customer spend and order counts: count orders rather than order lines.
SELECT p.FirstName, p.LastName,
       COUNT(DISTINCT o.Order_ID) AS paid_orders,
       ROUND(SUM(ol.LineSubtotal), 2) AS lifetime_paid_spend
FROM Customer c
JOIN Person p ON p.Person_ID = c.Person_ID
JOIN Orders o ON o.Customer_ID = c.Person_ID AND o.Status = 'Paid'
JOIN Order_Line ol ON ol.Order_ID = o.Order_ID
GROUP BY c.Person_ID, p.FirstName, p.LastName
ORDER BY lifetime_paid_spend DESC;

-- 6) Average preparation time based on recorded timestamps.
SELECT ROUND(AVG(TIMESTAMPDIFF(MINUTE, time_received, time_ready)), 2)
           AS avg_minutes_to_ready
FROM Orders
WHERE time_received IS NOT NULL AND time_ready IS NOT NULL;

-- 7) Examples of the implemented SQL views.
SELECT * FROM v_daily_revenue ORDER BY sales_date DESC;
SELECT * FROM v_kitchen_order_queue ORDER BY OrderDateTime, Order_ID;
SELECT * FROM v_customer_order_history ORDER BY OrderDateTime DESC;
SELECT * FROM v_low_stock_alert ORDER BY ingredient;

-- ======================================================================
-- MAIN REPORT: consolidated operational and financial indicators
-- ======================================================================

-- Uses CTEs + window functions + JSON_ARRAYAGG (MySQL 8.0)
WITH
-- Top items aggregated (paid orders only)
top_items AS (
    SELECT 
        mi.Item_ID,
        mi.Name AS item_name,
        mi.Category AS category,
        SUM(ol.Quantity) AS qty_sold,
        SUM(ol.LineSubtotal) AS revenue
    FROM Menu_Item mi
    JOIN Order_Line ol ON mi.Item_ID = ol.Item_ID
    JOIN Orders o ON ol.Order_ID = o.Order_ID
    WHERE o.Status = 'Paid'
    GROUP BY mi.Item_ID, mi.Name, mi.Category
),
-- Rank the items
top_items_ranked AS (
    SELECT ti.*,
        ROW_NUMBER() OVER (ORDER BY ti.qty_sold DESC, ti.revenue DESC) AS rn
    FROM top_items ti
),
top10 AS (
    SELECT * FROM top_items_ranked WHERE rn <= 10
),
top1 AS (
    SELECT * FROM top_items_ranked WHERE rn = 1
),
-- Best customer by paid spend
customer_spend AS (
    SELECT 
        c.Person_ID,
        CONCAT(p.FirstName, ' ', p.LastName) AS customer_name,
        SUM(ol.LineSubtotal) AS total_spent
    FROM Customer c
    JOIN Person p ON p.Person_ID = c.Person_ID
    JOIN Orders o ON o.Customer_ID = c.Person_ID AND o.Status = 'Paid'
    JOIN Order_Line ol ON ol.Order_ID = o.Order_ID
    GROUP BY c.Person_ID
    ORDER BY total_spent DESC
    LIMIT 1
),
-- Most active chef (by number of orders prepared)
chef_activity AS (
    SELECT 
        ch.Person_ID,
        CONCAT(p.FirstName, ' ', p.LastName) AS chef_name,
        COUNT(o.Order_ID) AS orders_prepared
    FROM Chef ch
    JOIN Person p ON p.Person_ID = ch.Person_ID
    LEFT JOIN Orders o ON o.Chef_ID = ch.Person_ID
    GROUP BY ch.Person_ID
    ORDER BY orders_prepared DESC
    LIMIT 1
),
-- Most used table
table_usage AS (
    SELECT 
        rt.Table_ID,
        rt.TableNumber,
        COUNT(o.Order_ID) AS orders_count
    FROM Restaurant_Table rt
    LEFT JOIN Orders o ON o.Table_ID = rt.Table_ID
    GROUP BY rt.Table_ID
    ORDER BY orders_count DESC
    LIMIT 1
),
-- Top10 as JSON array (JSON_ARRAYAGG element order is not guaranteed)
top10_json AS (
    SELECT 
        JSON_ARRAYAGG(
            JSON_OBJECT(
                'rank', rn,
                'item_name', item_name,
                'category', category,
                'qty_sold', qty_sold,
                'revenue', FORMAT(revenue, 2)
            )
        ) AS top10_list
    FROM top10 AS sorted_top10
)
SELECT 
    'RESTAURANT FULL SYSTEM REPORT' AS dashboard_title,
    -- ===== REVENUE =====
    (SELECT COUNT(*) FROM Orders WHERE Status = 'Paid') AS total_paid_orders,
    (SELECT IFNULL(SUM(ol.LineSubtotal), 0) 
     FROM Order_Line ol 
     JOIN Orders o ON o.Order_ID = ol.Order_ID 
     WHERE o.Status = 'Paid') AS total_revenue,
    (SELECT IFNULL(AVG(order_total), 0) 
     FROM (
        SELECT o.Order_ID, SUM(ol.LineSubtotal) AS order_total
        FROM Orders o
        JOIN Order_Line ol ON ol.Order_ID = o.Order_ID
        WHERE o.Status = 'Paid'
        GROUP BY o.Order_ID
    ) AS t ) AS avg_order_value,
    -- ===== ORDER TYPE BREAKDOWN =====
    (SELECT COUNT(*) FROM Orders WHERE Type = 'Dine-in' AND Status = 'Paid') AS dinein_count,
    (SELECT COUNT(*) FROM Orders WHERE Type = 'Online' AND Status = 'Paid') AS online_count,
    (SELECT COUNT(*) FROM Orders WHERE Type = 'Takeaway' AND Status = 'Paid') AS takeaway_count,
    -- ===== TOP SELLING ITEM (single) =====
    (SELECT item_name FROM top1) AS top_selling_item,
    (SELECT qty_sold FROM top1) AS top_selling_quantity,
    (SELECT FORMAT(revenue, 2) FROM top1) AS top_selling_revenue,
    -- ===== TOP 10 ITEMS AS JSON =====
    (SELECT top10_list FROM top10_json) AS top_10_items_json,
    -- ===== CATEGORY BEST (by revenue) =====
    (SELECT category FROM (
        SELECT 
            mi.Category AS category,
            SUM(ol.LineSubtotal) AS cat_rev
        FROM Menu_Item mi
        JOIN Order_Line ol ON mi.Item_ID = ol.Item_ID
        JOIN Orders o ON ol.Order_ID = o.Order_ID
        WHERE o.Status = 'Paid'
        GROUP BY mi.Category
        ORDER BY cat_rev DESC
        LIMIT 1
    ) AS cat_best ) AS top_category,
    -- ===== ORDER FULFILLMENT =====
    (SELECT IFNULL(AVG(TIMESTAMPDIFF(MINUTE, o.time_received, o.time_ready)), 0)
     FROM Orders o 
     WHERE o.Status IN ('Ready','Paid') 
        AND o.time_received IS NOT NULL 
        AND o.time_ready IS NOT NULL ) AS avg_prep_time_min,
    -- ===== DELIVERY METRICS =====
    (SELECT COUNT(*) FROM Delivery WHERE Status = 'Delivered') AS successful_deliveries,
    (SELECT IFNULL(AVG(TIMESTAMPDIFF(MINUTE, d.time_picked_up, d.time_delivered)), 0)
     FROM Delivery d 
     WHERE d.time_picked_up IS NOT NULL AND d.time_delivered IS NOT NULL ) AS avg_delivery_time_min,
    -- ===== CUSTOMER =====
    (SELECT COUNT(*) FROM Customer) AS total_customers,
    (SELECT customer_name FROM customer_spend) AS best_customer,
    (SELECT FORMAT(total_spent, 2) FROM customer_spend) AS best_customer_total_spent,
    -- ===== INVENTORY =====
    (SELECT COUNT(*) FROM Ingredient WHERE CurrentStock <= ReorderLevel) AS low_stock_ingredient_count,
    (SELECT GROUP_CONCAT(Name ORDER BY Name SEPARATOR ', ') FROM Ingredient WHERE CurrentStock <= ReorderLevel) AS low_stock_ingredients,
    -- ===== TABLE USAGE =====
    (SELECT TableNumber FROM table_usage) AS most_used_table,
    (SELECT COUNT(*) FROM Restaurant_Table WHERE Status IN ('Occupied','Reserved')) AS current_occupied_tables,
    -- ===== STAFF =====
    (SELECT chef_name FROM chef_activity) AS most_active_chef,
    (SELECT orders_prepared FROM chef_activity) AS most_active_chef_orders,
    -- ===== SUPPLIER & PURCHASE COSTS =====
    (SELECT Name FROM Supplier ORDER BY Supplier_ID LIMIT 1) AS first_supplier,
    (SELECT IFNULL(SUM(pol.Quantity_Ordered * pol.Unit_Cost), 0) FROM PO_Line pol) AS total_purchasing_cost;

