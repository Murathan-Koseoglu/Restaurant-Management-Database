-- Each query returns a row only if something is wrong, so a clean run prints nothing.
USE RestaurantDB;

SELECT 'order line subtotal differs from price x quantity' AS failed_check, ol.Order_ID, ol.Item_ID
FROM Order_Line ol JOIN Menu_Item mi ON mi.Item_ID = ol.Item_ID
WHERE ol.LineSubtotal <> ol.Quantity * mi.Price;

SELECT 'order without lines' AS failed_check, o.Order_ID
FROM Orders o LEFT JOIN Order_Line ol ON ol.Order_ID = o.Order_ID
WHERE ol.Order_ID IS NULL;

SELECT 'timestamps out of order' AS failed_check, Order_ID
FROM Orders
WHERE time_kitchen_start < time_received OR time_ready < time_kitchen_start;

SELECT 'delivery for an order that was not placed online' AS failed_check, d.Delivery_ID
FROM Delivery d JOIN Orders o ON o.Order_ID = d.Order_ID
WHERE o.Type <> 'Online';

SELECT 'delivery address differs from the customer address' AS failed_check, d.Delivery_ID
FROM Delivery d
JOIN Orders o ON o.Order_ID = d.Order_ID
JOIN Customer c ON c.Person_ID = o.Customer_ID
WHERE d.DeliveryAddress <> c.DeliveryAddress;

SELECT 'food picked up before it was ready' AS failed_check, d.Delivery_ID
FROM Delivery d JOIN Orders o ON o.Order_ID = d.Order_ID
WHERE d.time_picked_up IS NOT NULL AND (o.time_ready IS NULL OR d.time_picked_up < o.time_ready);

SELECT 'party larger than its table' AS failed_check, r.Reservation_ID
FROM Reservation r JOIN Restaurant_Table t ON t.Table_ID = r.Table_ID
WHERE r.PartySize > t.Capacity;

SELECT 'purchase order line from another supplier' AS failed_check, pol.PO_ID, pol.Ingredient_ID
FROM PO_Line pol
JOIN Purchase_Order po ON po.PO_ID = pol.PO_ID
JOIN Ingredient i ON i.Ingredient_ID = pol.Ingredient_ID
WHERE i.Supplier_ID <> po.Supplier_ID;

SELECT 'person type does not match the subtype table' AS failed_check, p.Person_ID
FROM Person p
LEFT JOIN Customer c ON c.Person_ID = p.Person_ID
LEFT JOIN Staff s ON s.Person_ID = p.Person_ID
WHERE (p.PersonType = 'Customer') <> (c.Person_ID IS NOT NULL)
   OR (p.PersonType = 'Staff') <> (s.Person_ID IS NOT NULL);

SELECT 'v_daily_revenue differs from the paid orders' AS failed_check
WHERE (SELECT SUM(revenue) FROM v_daily_revenue)
   <> (SELECT SUM(ol.LineSubtotal) FROM Order_Line ol JOIN Orders o ON o.Order_ID = ol.Order_ID WHERE o.Status = 'Paid');

SELECT 'README figures are outdated' AS failed_check, counts.*
FROM (
    SELECT (SELECT COUNT(*) FROM information_schema.tables
            WHERE table_schema = 'RestaurantDB' AND table_type = 'BASE TABLE') AS tables_,
           (SELECT COUNT(*) FROM information_schema.table_constraints
            WHERE table_schema = 'RestaurantDB' AND constraint_type = 'FOREIGN KEY') AS foreign_keys,
           (SELECT COUNT(*) FROM information_schema.table_constraints
            WHERE table_schema = 'RestaurantDB' AND constraint_type = 'CHECK') AS checks,
           (SELECT COUNT(*) FROM information_schema.views WHERE table_schema = 'RestaurantDB') AS views_
) AS counts
WHERE (tables_, foreign_keys, checks, views_) <> (19, 24, 19, 4);
